#!/usr/bin/env python3
"""用附近不透明像素的颜色清理半透明抠图边缘，不改变 Alpha。

色键去背关闭全图 despill 时，抗锯齿像素可能保留键底颜色。这个工具只替换
半透明像素的 RGB，完全不触碰主体内部的不透明颜色，适合主体本身包含键底近似色的情况。
"""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image


def _arguments() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", required=True, type=Path)
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument(
        "--opaque-threshold",
        type=int,
        default=240,
        help="可作为边缘颜色来源的最小 Alpha，默认 240",
    )
    parser.add_argument(
        "--radius",
        type=int,
        default=6,
        help="寻找最近不透明像素的最大半径，默认 6",
    )
    parser.add_argument("--force", action="store_true")
    return parser.parse_args()


def _ring_coordinates(
    x: int,
    y: int,
    radius: int,
    width: int,
    height: int,
):
    left = max(0, x - radius)
    right = min(width - 1, x + radius)
    top = max(0, y - radius)
    bottom = min(height - 1, y + radius)
    for sample_x in range(left, right + 1):
        yield sample_x, top
        if bottom != top:
            yield sample_x, bottom
    for sample_y in range(top + 1, bottom):
        yield left, sample_y
        if right != left:
            yield right, sample_y


def clean_fringe(
    source: Image.Image,
    opaque_threshold: int,
    radius: int,
) -> Image.Image:
    result = source.convert("RGBA")
    source_pixels = result.copy().load()
    output_pixels = result.load()
    width, height = result.size

    for y in range(height):
        for x in range(width):
            red, green, blue, alpha = source_pixels[x, y]
            if alpha == 0:
                output_pixels[x, y] = (0, 0, 0, 0)
                continue
            if alpha >= opaque_threshold:
                continue

            replacement = None
            for search_radius in range(1, radius + 1):
                candidates = []
                for sample_x, sample_y in _ring_coordinates(
                    x,
                    y,
                    search_radius,
                    width,
                    height,
                ):
                    sample = source_pixels[sample_x, sample_y]
                    if sample[3] >= opaque_threshold:
                        distance = (sample_x - x) ** 2 + (sample_y - y) ** 2
                        candidates.append((distance, sample))
                if candidates:
                    replacement = min(candidates, key=lambda entry: entry[0])[1]
                    break
            if replacement is not None:
                output_pixels[x, y] = (
                    replacement[0],
                    replacement[1],
                    replacement[2],
                    alpha,
                )
            else:
                output_pixels[x, y] = (red, green, blue, alpha)
    return result


def main() -> None:
    args = _arguments()
    if not args.input.is_file():
        raise SystemExit(f"输入不存在: {args.input}")
    if args.out.exists() and not args.force:
        raise SystemExit(f"输出已存在: {args.out}（需要覆盖时使用 --force）")
    if not 1 <= args.opaque_threshold <= 255:
        raise SystemExit("--opaque-threshold 必须在 1..255")
    if args.radius < 1:
        raise SystemExit("--radius 必须大于 0")

    cleaned = clean_fringe(
        Image.open(args.input),
        args.opaque_threshold,
        args.radius,
    )
    args.out.parent.mkdir(parents=True, exist_ok=True)
    cleaned.save(args.out, optimize=True)
    print(f"已写入: {args.out}")


if __name__ == "__main__":
    main()
