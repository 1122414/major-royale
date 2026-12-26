#!/usr/bin/env python3
"""用机器上已有的 Godot 与匹配模板构建《驮夜行》。网页导入始终在临时副本中完成。"""
import argparse
import gzip
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parent.parent
PROJECT = ROOT / "tuoye"
OUTPUT = ROOT / "build" / "tuoye"
LOCAL_ENGINE = ROOT / "tools/Godot.app/Contents/MacOS/Godot"


def run_engine(engine: str, source: Path, *args: str) -> str:
    result = subprocess.run(
        [engine, "--headless", "--audio-driver", "Dummy", "--path", str(source), *args],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
    )
    if result.returncode or "ERROR:" in result.stdout or "ERROR\x1b" in result.stdout:
        print(result.stdout)
        raise SystemExit(result.returncode or 1)
    return result.stdout


def desktop() -> None:
    engine = os.getenv("GODOT_BIN", str(LOCAL_ENGINE) if LOCAL_ENGINE.is_file() else "godot")
    bundle = OUTPUT / "驮夜行.app"
    run_engine(engine, PROJECT, "--import", "--quit")
    run_engine(engine, PROJECT, "--export-release", "macOS", str(bundle))
    subprocess.run(["codesign", "--verify", "--deep", "--strict", str(bundle)], check=True)
    log = run_engine(str(bundle / "Contents/MacOS/驮夜行"), PROJECT,
                     "--quit-after", "300", "--", "--test", "--tuoye-smoke")
    if "TUOYE_SMOKE_OK" not in log:
        raise SystemExit("未进入第一场战斗")
    subprocess.run(["ditto", "-c", "-k", "--keepParent", str(bundle),
                    str(OUTPUT / "驮夜行-macOS.zip")], check=True)
    print("macOS 试玩包通过签名与首战检查", bundle)


def web_asset(path: Path, data: bytes) -> str:
    """相同内容保留地址和修改时间，便于按时间校验缓存的静态站复用。"""
    if not path.exists() or path.read_bytes() != data:
        path.write_bytes(data)
    return path.name + "?v=" + hashlib.sha256(data).hexdigest()[:16]


def web() -> None:
    engine = os.getenv("GODOT_WEB_BIN", "godot")
    target = OUTPUT / "web"
    target.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="tuoye-web-") as temporary:
        source = Path(temporary) / "tuoye"
        shutil.copytree(PROJECT, source, ignore=shutil.ignore_patterns(
            ".godot", "*.uid", "*.import", ".DS_Store", "tests", "music"))
        # 浏览器先加载两张初始地图的曲目，后四首随旅程从同一站点取得。
        (source / "music").mkdir()
        music = {}
        for track in (PROJECT / "music").glob("*.ogg"):
            if track.stem in ("chinatown", "ohayashi2"):
                shutil.copyfile(track, source / "music" / track.name)
            else:
                data = track.read_bytes()
                url = web_asset(target / ("music_" + track.name), data)
                music[track.stem] = {"url": url, "size": len(data)}
        # 只改变浏览器副本的导入质量。保留原图、桌面版的完整字体和项目缓存。
        settings = source / "project.godot"
        settings.write_text(settings.read_text().replace(
            '"mipmaps/generate": true',
            '"mipmaps/generate": true,\n"compress/mode": 1,\n"compress/lossy_quality": 0.82'))
        subset = shutil.which("pyftsubset")
        if subset:
            alphabet = Path(temporary) / "text.txt"
            alphabet.write_text("\n".join(f.read_text() for f in source.rglob("*.gd")))
            font = Path("fonts/LXGWWenKai-Regular.ttf")
            subprocess.run([subset, str(PROJECT / font), "--text-file=" + str(alphabet),
                            "--unicodes=U+0020-007E,U+2000-206F", "--layout-features=*",
                            "--output-file=" + str(source / font)], check=True)
        run_engine(engine, source, "--import", "--quit")
        run_engine(engine, source, "--export-release", "Web", str(target / "index.html"))
        for name, out in [("title", "title"), ("map_deer", "night")]:
            shutil.copyfile(PROJECT / "art" / (name + ".webp"), target / (out + ".webp"))
        for name in ["index.js", "index.html", "index.wasm", "index.pck"]:
            if not (target / name).stat().st_size:
                raise SystemExit("缺少 Web 产物 " + name)
        if "$GODOT_" in (target / "index.html").read_text():
            raise SystemExit("网页模板存在未替换的变量")
        # 4.7.1 模板即便关闭了 PWA 也会主动查询注册信息。
        # 预览页的隔离框架不允许读取 serviceWorker，跳过这次可选查询。
        loader = target / "index.js"
        check = 'if("serviceWorker"in navigator)'
        loader.write_text(loader.read_text().replace(
            check, 'if(self.origin!=="null"&&"serviceWorker"in navigator)', 1))
        split_resources(target, music)
    print("Web 试玩包", target)


def split_resources(target: Path, music: dict) -> None:
    """让浏览器逐片复用压缩资源，同时保留原始包供标准托管回退。"""
    names = {}
    chunk_size = 4 * 1024 * 1024
    for name in ["index.wasm", "index.pck"]:
        data = (target / name).read_bytes()
        compressed = gzip.compress(data, compresslevel=6, mtime=0)
        parts = []
        urls = []
        for start in range(0, len(compressed), chunk_size):
            part = name + "." + str(start // chunk_size) + ".bin"
            chunk = compressed[start:start+chunk_size]
            parts.append(part)
            urls.append(web_asset(target / part, chunk))
        combined = b"".join((target / item).read_bytes() for item in parts)
        if gzip.decompress(combined) != data:
            raise SystemExit("分片还原失败 " + name)
        for old in target.glob(name + ".*.bin"):
            if old.name not in parts and re.fullmatch(re.escape(name) + r"\.\d+\.bin", old.name):
                old.unlink()
        names[name] = {"parts": urls, "size": len(compressed), "chunkSize": chunk_size}
    page = target / "index.html"
    marker = "{} /* TUOYE_PARTS */"
    music_marker = "{} /* TUOYE_MUSIC */"
    html = page.read_text()
    if marker not in html or music_marker not in html:
        raise SystemExit("网页缺少资源分片或音乐标记")
    version = re.search(r'^config/version="([0-9.]+)"$', (PROJECT / "project.godot").read_text(), re.M)
    if not version or "TUOYE_VERSION" not in html:
        raise SystemExit("网页缺少游戏版本号")
    html = html.replace(marker, json.dumps(names)).replace(music_marker, json.dumps(music, sort_keys=True))
    page.write_text(html.replace("TUOYE_VERSION", version[1]))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("platform", choices=["mac", "web", "both"], default="mac", nargs="?")
    platform = parser.parse_args().platform
    OUTPUT.mkdir(parents=True, exist_ok=True)
    if platform in ("mac", "both"):
        desktop()
    if platform in ("web", "both"):
        web()
