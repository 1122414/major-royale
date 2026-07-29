#!/usr/bin/env python3
"""汇总模因远征本地外测日志并判定阶段 7 KPI 门禁。"""

from __future__ import annotations

import argparse
import json
import statistics
from collections import Counter
from pathlib import Path
from typing import Any, Iterable


def load_summaries(paths: Iterable[Path]) -> list[dict[str, Any]]:
    by_run_id: dict[str, dict[str, Any]] = {}
    candidates: list[Path] = []
    for path in paths:
        if path.is_dir():
            candidates.extend(path.rglob("*.json"))
            candidates.extend(path.rglob("*.jsonl"))
        elif path.exists():
            candidates.append(path)
    for path in sorted(set(candidates)):
        try:
            if path.suffix == ".jsonl":
                for line in path.read_text(encoding="utf-8").splitlines():
                    if not line.strip():
                        continue
                    record = json.loads(line)
                    if record.get("event_type") == "run_summary":
                        _add_summary(by_run_id, record.get("payload", {}))
            else:
                _add_summary(by_run_id, json.loads(path.read_text(encoding="utf-8")))
        except (OSError, UnicodeDecodeError, json.JSONDecodeError):
            continue
    return sorted(by_run_id.values(), key=lambda item: (item.get("started_at_unix", 0), item["run_id"]))


def _add_summary(store: dict[str, dict[str, Any]], value: Any) -> None:
    if not isinstance(value, dict):
        return
    run_id = str(value.get("run_id", "")).strip()
    if not run_id or value.get("outcome") not in {"extracted", "failed"}:
        return
    store[run_id] = value


def analyze_summaries(summaries: list[dict[str, Any]]) -> dict[str, Any]:
    tester_runs: dict[str, list[dict[str, Any]]] = {}
    for summary in summaries:
        tester_id = str(summary.get("tester_id", "")).strip()
        if tester_id:
            tester_runs.setdefault(tester_id, []).append(summary)
    for runs in tester_runs.values():
        runs.sort(key=lambda item: (int(item.get("started_at_unix", 0)), str(item.get("run_id", ""))))

    external_summaries = [summary for runs in tester_runs.values() for summary in runs]
    first_runs = [runs[0] for runs in tester_runs.values() if runs]
    standard_runs = [
        summary
        for summary in external_summaries
        if int(summary.get("difficulty", -1)) == 0
    ]
    revealed_runs = [
        summary for summary in standard_runs if bool(summary.get("extraction_revealed", False))
    ]
    standard_durations = [
        int(summary.get("duration_seconds", 0))
        for summary in standard_runs
        if int(summary.get("duration_seconds", 0)) > 0
    ]

    tutorial_rate = _ratio(first_runs, lambda item: bool(item.get("tutorial_completed", False)))
    first_attempt_rate = _ratio(first_runs, lambda item: bool(item.get("attempted_extraction", False)))
    first_success_rate = _ratio(first_runs, lambda item: item.get("outcome") == "extracted")
    continued_rate = _ratio(
        revealed_runs,
        lambda item: bool(item.get("moved_after_extraction_reveal", False)),
    )
    median_seconds = float(statistics.median(standard_durations)) if standard_durations else 0.0
    runs_per_tester = {tester: len(runs) for tester, runs in sorted(tester_runs.items())}

    gates = {
        "external_players": len(tester_runs) >= 10,
        "runs_per_player": bool(tester_runs)
        and all(3 <= count <= 5 for count in runs_per_tester.values()),
        "total_runs": len(external_summaries) >= 50,
        "tutorial_completion": tutorial_rate >= 0.70,
        "first_run_extraction_attempt": first_attempt_rate >= 0.60,
        "first_run_success_band": 0.35 <= first_success_rate <= 0.50,
        "continued_after_reveal": continued_rate >= 0.40,
        "standard_median_duration": 28 * 60 <= median_seconds <= 40 * 60,
    }
    return {
        "summary_count": len(external_summaries),
        "unlabeled_summary_count": len(summaries) - len(external_summaries),
        "tester_count": len(tester_runs),
        "runs_per_tester": runs_per_tester,
        "outcomes": dict(Counter(str(item.get("outcome", "")) for item in external_summaries)),
        "metrics": {
            "tutorial_completion_rate": tutorial_rate,
            "first_run_extraction_attempt_rate": first_attempt_rate,
            "first_run_success_rate": first_success_rate,
            "continued_after_reveal_rate": continued_rate,
            "standard_median_duration_seconds": median_seconds,
            "standard_run_count": len(standard_runs),
            "revealed_run_count": len(revealed_runs),
        },
        "gates": gates,
        "all_gates_passed": all(gates.values()),
    }


def _ratio(values: list[dict[str, Any]], predicate: Any) -> float:
    if not values:
        return 0.0
    return sum(1 for value in values if predicate(value)) / len(values)


def format_report(result: dict[str, Any]) -> str:
    metrics = result["metrics"]
    lines = [
        "# 模因远征外测门禁",
        "",
        f"- 有效局数：{result['summary_count']} / 50",
        f"- 未填写外测编号的内部局：{result['unlabeled_summary_count']}（不计门禁）",
        f"- 匿名外测编号：{result['tester_count']} / 10",
        f"- 教学完成率：{metrics['tutorial_completion_rate']:.1%}（目标 ≥70%）",
        f"- 首局尝试撤离率：{metrics['first_run_extraction_attempt_rate']:.1%}（目标 ≥60%）",
        f"- 首局成功撤离率：{metrics['first_run_success_rate']:.1%}（目标 35%–50%）",
        f"- 撤离出现后仍深入：{metrics['continued_after_reveal_rate']:.1%}（目标 ≥40%）",
        (
            "- 标准局中位时长："
            f"{metrics['standard_median_duration_seconds'] / 60:.1f} 分钟（目标 28–40）"
        ),
        "",
        "## 门禁",
        "",
    ]
    labels = {
        "external_players": "至少10名外部玩家",
        "runs_per_player": "每名玩家3–5局",
        "total_runs": "总计不少于50局",
        "tutorial_completion": "教学完成率",
        "first_run_extraction_attempt": "首局尝试撤离率",
        "first_run_success_band": "首局成功撤离率区间",
        "continued_after_reveal": "撤离后仍深入",
        "standard_median_duration": "标准局中位时长",
    }
    for gate_id, passed in result["gates"].items():
        lines.append(f"- {'通过' if passed else '未通过'}：{labels[gate_id]}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("paths", nargs="+", type=Path, help="结算 JSON / JSONL 文件或目录")
    parser.add_argument("--output", type=Path, help="另存完整 JSON 结果")
    parser.add_argument("--strict", action="store_true", help="任一门禁未通过时返回非零")
    args = parser.parse_args()

    result = analyze_summaries(load_summaries(args.paths))
    print(format_report(result))
    if args.output:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    return 2 if args.strict and not result["all_gates_passed"] else 0


if __name__ == "__main__":
    raise SystemExit(main())
