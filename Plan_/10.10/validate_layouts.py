"""Validate design graphs and render review diagrams; does not run Godot."""
from collections import deque
from html import escape
from pathlib import Path
import json

ROOT = Path(__file__).resolve().parent
DATA = json.loads((ROOT / "sky-city-layouts.json").read_text())

def adjacency(floor, opened=False, excluded=()):
    graph = {n["id"]: [] for n in floor["nodes"] if n["id"] not in excluded}
    for edge in floor["edges"]:
        a, b = edge["a"], edge["b"]
        if a not in graph or b not in graph or (edge.get("gate") and not opened):
            continue
        graph[a].append(b)
        graph[b].append(a)
    return graph

def distances(graph, start):
    if start not in graph:
        return {}
    found, pending = {start: 0}, deque([start])
    while pending:
        node = pending.popleft()
        for neighbor in graph[node]:
            if neighbor not in found:
                found[neighbor] = found[node] + 1
                pending.append(neighbor)
    return found

def shortest_cover_route(floor):
    """Exact small-graph BFS: visit all nodes, then exit; gates open at their opener."""
    ids = [n["id"] for n in floor["nodes"]]
    bits = {n: 1 << i for i, n in enumerate(ids)}
    gates = {g["id"]: g["opener"] for g in floor.get("gates", [])}
    edges = {n: [] for n in ids}
    for e in floor["edges"]:
        edges[e["a"]].append((e["b"], e.get("gate")))
        edges[e["b"]].append((e["a"], e.get("gate")))
    initial = (floor["start"], bits[floor["start"]])
    pending, seen = deque([(initial, [floor["start"]])]), {initial}
    while pending:
        (node, mask), path = pending.popleft()
        if node == floor["exit"]:
            if mask == (1 << len(ids)) - 1:
                return path
            continue
        for other, gate in edges[node]:
            if gate and not mask & bits[gates[gate]]:
                continue
            state = (other, mask | bits[other])
            if state not in seen:
                seen.add(state)
                pending.append((state, path + [other]))
    raise AssertionError("No complete exploration route")

def check_floor(floor):
    ids = [n["id"] for n in floor["nodes"]]
    assert len(ids) == len(set(ids)), "Duplicate node"
    edges = set()
    for e in floor["edges"]:
        assert e["a"] in ids and e["b"] in ids and e["a"] != e["b"]
        key = tuple(sorted([e["a"], e["b"]]))
        assert key not in edges, "Duplicate edge"
        edges.add(key)
    for n in floor["nodes"]:
        assert 50 <= n["x"] <= 950 and 70 <= n["y"] <= 540
        if n["kind"] in ("exit", "winch", "rest", "boss"):
            assert n["y"] - 76 >= 53, "Key badge overlaps map header"
    closed, opened = adjacency(floor), adjacency(floor, True)
    assert len(distances(closed, floor["start"])) == len(ids), "Disconnected without shortcut"
    expected = floor["expected"]
    count = sum(map(len, closed.values())) // 2
    assert len(ids) == expected["nodes"]
    assert count == expected["edges_closed"]
    assert count - len(ids) + 1 == expected["cycles_closed"]
    assert len(edges) - len(ids) + 1 == expected["cycles_open"]
    assert max(map(len, opened.values())) <= 4
    assert floor["exit"] in distances(adjacency(floor, excluded=floor["risk_nodes"]), floor["start"])
    for leaf in floor.get("reward_leaves", []):
        assert len(closed[leaf]) == 1
        assert next(n for n in floor["nodes"] if n["id"] == leaf).get("reward")
    for example in floor["examples"]:
        graph = opened if example.get("requires") else closed
        visited = {example["path"][0]}
        for a, b in zip(example["path"], example["path"][1:]):
            if example.get("opens_during_route"):
                graph = adjacency(floor, all(g["opener"] in visited for g in floor.get("gates", [])))
            assert b in graph[a], (floor["id"], example["name"], a, b)
            visited.add(b)
    if floor.get("wind_example"):
        path = floor["wind_example"]
        assert 2 <= len(path) - 1 <= 3
        for a, b in zip(path, path[1:]):
            assert b in closed[a], "Wind example crosses a missing or locked edge"
        by_id = {n["id"]: n for n in floor["nodes"]}
        assert all(by_id[n]["kind"] == "empty" for n in path[1:-1])
    cover_path = shortest_cover_route(floor)
    cover_steps = len(cover_path) - 1
    assert cover_steps == expected["cover_all_steps"]
    main_steps = distances(closed, floor["start"])[floor["exit"]]
    assert main_steps == expected["shortest_exit_steps"]
    assert isinstance(floor["ap_budget"], int) and floor["ap_budget"] >= main_steps + 2
    assert floor["ap_budget"] < cover_steps, "Limited exploration must require choices"
    recommended = floor["recommended_path"]
    assert recommended[0] == floor["start"] and recommended[-1] == floor["exit"]
    assert len(recommended) - 1 <= floor["ap_budget"]
    visited = {recommended[0]}
    for a, b in zip(recommended, recommended[1:]):
        graph = adjacency(floor, all(g["opener"] in visited for g in floor.get("gates", [])))
        assert b in graph[a], "Recommended route requires an unopened gate"
        visited.add(b)
    assert any(n.get("reward") and n["id"] in visited and n["id"] not in floor["main"] for n in floor["nodes"])
    report = {
        "floor": floor["id"], "nodes": len(ids), "edges_closed": count,
        "cycles_closed": count - len(ids) + 1,
        "cycles_open": len(edges) - len(ids) + 1,
        "shortest_exit_steps_closed": distances(closed, floor["start"])[floor["exit"]],
        "shortest_exit_steps_open": distances(opened, floor["start"])[floor["exit"]],
        "max_choices": max(map(len, opened.values())),
        "action_points": {"initial": floor["ap_budget"], "complete_exploration_steps": cover_steps,
                          "spare_after_shortest_exit": floor["ap_budget"] - main_steps,
                          "complete_exploration_deficit": cover_steps - floor["ap_budget"],
                          "recommended_steps": len(recommended) - 1,
                          "route": cover_path, "assumption": "walk only; free opener on arrival; win every encounter"},
        "checks": ["ids/edges valid", "all nodes reachable without gate",
                   "loop counts", "optional risk avoidable", "sample paths legal"],
    }
    for gate in floor.get("gates", []):
        assert gate["opener"] in distances(closed, floor["start"])
        a, b = gate["edge"]
        before, after = distances(closed, a)[b], distances(opened, a)[b]
        assert after < before
        report["shortcut"] = {"from": a, "to": b, "before": before, "after": after,
                              "opener_reachable_without_gate": True}
    if floor.get("boss"):
        boss, rest = floor["boss"], floor["rest_before_boss"]
        assert boss not in distances(adjacency(floor, excluded=[rest]), floor["start"])
        assert floor["exit"] not in distances(adjacency(floor, excluded=[boss]), floor["start"])
        for n in floor["nodes"]:
            if n.get("requires_cleared"):
                assert n["requires_cleared"] in floor["risk_nodes"]
        report["checks"] += ["rest precedes every boss route", "boss cannot be bypassed",
                             "optional reward declares clearance condition"]
    return report

def asset_cell(file, column, row, columns, rows, x, y, width, height):
    cw, ch = 1536 / columns, 1024 / rows
    return (f'<svg x="{x}" y="{y}" width="{width}" height="{height}" '
            f'viewBox="{column*cw} {row*ch} {cw} {ch}" overflow="hidden">'
            f'<image href="../assets/{file}" width="1536" height="1024"/></svg>')

def render(floor):
    nodes = {n["id"]: n for n in floor["nodes"]}
    pieces = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 600" '
              'role="group" aria-label="流云遗城四层结构预览">',
              f'<image href="../assets/{floor["background"]}" width="1000" height="600" preserveAspectRatio="xMidYMid slice"/>',
              '<rect width="1000" height="600" fill="#eaf2f5" opacity=".12"/>',
              '<style>.node .selection{opacity:0}.node:hover .selection,.node:focus .selection,.node.selected .selection{opacity:1}.node .place-name{opacity:0}.node:hover .place-name,.node:focus .place-name,.node.selected .place-name,.node .always{opacity:1}.node{outline:none}</style>']
    for e in floor["edges"]:
        a, b = nodes[e["a"]], nodes[e["b"]]
        gate = bool(e.get("gate"))
        attr = ' class="gate"' if gate else ""
        d = f'M {a["x"]} {a["y"]} L {b["x"]} {b["y"]}'
        color = "#ab8552" if gate else "#f4ebd7"
        dash = 'stroke-dasharray="8 8"' if gate else ""
        pieces += [f'<g{attr}><path d="{d}" fill="none" stroke="#334e63" stroke-width="5" opacity=".65"/>',
                   f'<path d="{d}" fill="none" stroke="{color}" stroke-width="2.4" {dash}/></g>']
        if gate:
            x, y = (a["x"]+b["x"])/2, (a["y"]+b["y"])/2
            pieces.append(f'<text class="gate-label" x="{x+10}" y="{y}" font-size="12" fill="#263b4a">断桥 · 绞盘开启</text>')
    for n in floor["nodes"]:
        x, y, kind = n["x"], n["y"], n["kind"]
        important = kind in ("exit","winch","rest","boss")
        pieces.append(f'<g class="node" data-id="{n["id"]}" tabindex="0" role="button" aria-label="{escape(n["label"])}" style="cursor:pointer">')
        title = n["id"]+" · "+n["label"]+" · "+n.get("reward","连接点；可原路返回")
        pieces.append(f'<title>{escape(title)}</title>')
        pieces.append(f'<rect x="{x-42}" y="{y-53}" width="84" height="94" fill="transparent"/>')
        index = {"event":0,"battle":1,"supply":2,"exit":3,"winch":5,"rest":6,"elite":7,"boss":7,"merchant":2}.get(kind)
        if index is not None:
            pieces.append(asset_cell("sky-props-source.png", 0, 0, 2, 2, x-43, y-5, 86, 57))
            w, h = (66,88) if important else (48,64)
            pieces.append(asset_cell("node-item-source.png", index%4, index//4, 4, 2, x-w/2, y-h+12, w, h))
        else:
            variant = 3 if kind == "start" else (0 if "桥头" in n["label"] else list(nodes).index(n["id"]) % 3)
            pieces.append(asset_cell("junction-props-source.png", variant%2, variant//2, 2, 2, x-44, y-39, 88, 59))
        pieces.append(f'<path class="selection" d="M{x-35} {y-23}v-9h9 M{x+26} {y-32}h9v9 M{x-35} {y+20}v9h9 M{x+26} {y+29}h9v-9" fill="none" stroke="#ae782d" stroke-width="2"/>')
        show = " always" if kind in ("start","exit","boss") else ""
        label = "当前位置" if kind == "start" else n["label"]
        pieces.append(f'<text class="place-name{show}" x="{x}" y="{y+43}" text-anchor="middle" font-family="sans-serif" font-size="12" fill="#203c4e" stroke="#f0f4ee" stroke-width="4" paint-order="stroke">{escape(label)}</text></g>')
    pieces += ['<g id="route-preview" pointer-events="none"></g>',
               '<rect width="1000" height="53" fill="#1c3445" opacity=".94"/>',
               f'<text x="26" y="33" fill="#f4e8cd" font-family="serif" font-size="23">流云遗城 / {floor["id"]:02d} · {floor["name"]}</text>',
               f'<text x="976" y="32" text-anchor="end" fill="#f4e8cd" font-size="18">入层行动点 {floor["ap_budget"]} / {floor["ap_budget"]}</text>',
               '<rect y="567" width="1000" height="33" fill="#1c3445" opacity=".94"/>',
               f'<text x="22" y="589" fill="#e0e8e9" font-size="12">{floor["lesson"]} · 步行每条边消耗1行动点 · 设计预览，尚未开始移动</text>',
               "</svg>"]
    return "\n".join(pieces)

def main():
    report = {"scope":"proposal graph validation only; no Godot runtime or player tests",
              "floors":[check_floor(f) for f in DATA["floors"]]}
    (ROOT/"validation.json").write_text(json.dumps(report,ensure_ascii=False,indent=2)+"\n")
    for floor in DATA["floors"]:
        (ROOT/"graphs"/f'floor-{floor["id"]:02d}.svg').write_text(render(floor)+"\n")
    print(json.dumps(report,ensure_ascii=False,indent=2))

if __name__ == "__main__":
    main()
