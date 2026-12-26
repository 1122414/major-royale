#!/usr/bin/env python3
"""将已审核的 Image2 / imagegen 源图转换为模因远征运行时资产。

源图只读，所有输出都写入 assets/sprites 下。脚本只依赖项目 .venv
中已有的 Pillow，方便在美术源图更新后重复执行并获得相同尺寸与文件名。
"""

from __future__ import annotations

import argparse
from collections import deque
from pathlib import Path

from PIL import Image, ImageFilter, ImageOps


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "docs" / "7.27版本docs" / "image2生成素材"
GENERATED = SOURCE / "generated_phase7"
CURRENT_SOURCE = ROOT / "assets" / "source"

BACKGROUND_SOURCES = {
    "map_extraction_base_v1.png": "meme_extraction_map.png",
    "battle_bg_data_corridor_v1.png": "meme_extraction_battle_corridor.png",
    "battle_bg_treasure_vault_v1.png": "meme_extraction_battle_treasure.png",
    "battle_bg_extraction_platform_v1.png": "meme_extraction_battle_extraction.png",
}

CURRENT_BACKGROUND_SOURCES = {
    "meme_extraction_map_source_v1.png": "meme_extraction_map.png",
    "meme_extraction_battle_corridor_source_v1.png": "meme_extraction_battle_corridor.png",
    "meme_extraction_battle_version_garden_source_v1.png": "meme_extraction_battle_version_garden.png",
    "meme_extraction_battle_treasure_source_v1.png": "meme_extraction_battle_treasure.png",
    "meme_extraction_battle_extraction_source_v1.png": "meme_extraction_battle_extraction.png",
    "meme_extraction_battle_nest_courtyard_source_v1.png": "meme_extraction_battle_nest_courtyard.png",
    "meme_extraction_battle_zero_maintenance_source_v1.png": "meme_extraction_battle_zero_maintenance.png",
    "meme_extraction_archive_hall_source_v1.png": "meme_extraction_archive_hall.png",
}

CARD_SOURCES = {
    "card_emergency_ration_v1.png": "mx_emergency_ration.png",
    "card_version_adaptation_v1.png": "mx_version_adaptation.png",
    "card_compensation_mail_v1.png": "mx_compensation_mail.png",
    "card_ten_pull_v1.png": "mx_ten_pull.png",
    "card_reverse_track_v1.png": "mx_reverse_track.png",
    "card_soul_hit_v1.png": "mx_soul_hit.png",
    "card_record_v1.png": "mx_record.png",
    "card_storm_rollback_v1.png": "mx_storm_rollback.png",
    "card_one_click_clear_v1.png": "mx_one_click_clear.png",
    "card_en_ne_v1.png": "mx_en_ne.png",
    "card_flame_marketing_v1.png": "mx_flame_marketing.png",
    "card_global_comeback_v1.png": "mx_global_comeback.png",
}

CURRENT_CARD_IDS = [
    "mx_barrage",
    "mx_defense",
    "mx_memo",
    "mx_emergency_ration",
    "mx_clear_cache",
    "mx_temporary_overtime",
    "mx_coffee_lifeline",
    "mx_version_adaptation",
    "mx_compensation_mail",
    "mx_record",
    "mx_storm_rollback",
]

ITEM_IDS = [
    "mx_acceleration_ticket",
    "mx_phase_key",
    "mx_teleport_beacon",
    "mx_route_scanner",
    "mx_coffee_cell",
    "mx_emergency_beacon",
]

EQUIPMENT_IDS = [
    "mx_calibration_lens",
    "mx_recording_core",
    "mx_topic_amplifier",
    "mx_translation_bus",
    "mx_buffer_vest",
    "mx_emergency_shell",
    "mx_trace_dampener",
    "mx_contest_plating",
    "mx_scanner_array",
    "mx_route_compressor",
    "mx_cargo_harness",
    "mx_deployment_scrambler",
]

PET_IDS = [
    "mx_pet_path_moth",
    "mx_pet_cache_fox",
    "mx_pet_echo_jelly",
]

EVENT_IDS = [
    "mx_event_broken_index",
    "mx_event_gray_site",
    "mx_event_trend_sink",
    "mx_event_bug_bounty",
    "mx_event_abandoned_cache",
    "mx_event_false_extraction",
    "mx_event_protocol_fork",
    "mx_event_ownerless_vault",
    "mx_event_maintenance_broadcast",
    "mx_event_core_echo",
]

CONTRACT_IDS = [
    "mx_contract_samples",
    "mx_contract_elite_core",
    "mx_contract_reveal",
    "mx_contract_treasure",
    "mx_contract_core_event",
    "mx_contract_boss",
]

EXPRESSION_IDS = ["neutral", "alert", "determined", "relieved"]
POSE_IDS = ["ready", "walk", "cast", "defend", "recover", "extract"]
ENEMY_IDS = [
    "mx_vault_guardian",
    "mx_cache_hound",
    "mx_jump_hunter",
    "mx_patrol_orbit",
    "mx_ambush_barrage",
    "mx_resource_scavenger",
    "mx_nest_master",
    "mx_red_executor",
    "mx_zero_maintainer",
]
DIRECTION_BOXES = {
    "south": (0.00, 0.00, 0.26, 1.00),
    "west": (0.24, 0.00, 0.45, 1.00),
    "north": (0.43, 0.00, 0.68, 1.00),
    "east": (0.65, 0.00, 0.85, 1.00),
}


def _open(path: Path) -> Image.Image:
    if not path.exists():
        raise FileNotFoundError(path)
    return Image.open(path).convert("RGBA")


def _save(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, optimize=True)


def _cover(image: Image.Image, size: tuple[int, int]) -> Image.Image:
    return ImageOps.fit(image.convert("RGB"), size, method=Image.Resampling.LANCZOS)


def _grid_cell(image: Image.Image, columns: int, rows: int, index: int) -> Image.Image:
    column = index % columns
    row = index // columns
    left = round(column * image.width / columns)
    top = round(row * image.height / rows)
    right = round((column + 1) * image.width / columns)
    bottom = round((row + 1) * image.height / rows)
    return image.crop((left, top, right, bottom))


def _remove_green(image: Image.Image) -> Image.Image:
    """去除 #00ff00，并对边缘绿色溢色做温和抑制。"""
    result = image.convert("RGBA")
    source = result.get_flattened_data()
    converted = []
    for red, green, blue, _alpha in source:
        greenness = green - max(red, blue)
        if green >= 50 and greenness > 12:
            alpha = max(0, min(255, 255 - (greenness - 12) * 4))
            green = min(green, max(red, blue) + 8)
            converted.append((red, green, blue, alpha))
        else:
            converted.append((red, green, blue, 255))
    result.putdata(converted)
    result.putalpha(result.getchannel("A").filter(ImageFilter.GaussianBlur(0.45)))
    return result


def _remove_neutral_background(image: Image.Image) -> Image.Image:
    """去除旧源图的暖灰背景，不触碰深色装甲和高饱和角色色。"""
    result = image.convert("RGBA")
    converted = []
    for red, green, blue, _alpha in result.get_flattened_data():
        spread = max(red, green, blue) - min(red, green, blue)
        floor = min(red, green, blue)
        if floor >= 128 and spread <= 24:
            alpha = 0
        elif floor >= 138 and spread <= 38:
            alpha = max(0, min(255, (spread - 24) * 18))
        else:
            alpha = 255
        converted.append((red, green, blue, alpha))
    result.putdata(converted)
    result.putalpha(result.getchannel("A").filter(ImageFilter.GaussianBlur(0.55)))
    return result


def _retain_largest_component(image: Image.Image) -> Image.Image:
    """方向切片中只保留人物主体，剔除周围协议装置与散落小图。"""
    alpha = image.getchannel("A")
    width, height = image.size
    pixels = alpha.load()
    visited = bytearray(width * height)
    best: list[tuple[int, int]] = []
    for y in range(height):
        for x in range(width):
            flat = y * width + x
            if visited[flat] or pixels[x, y] < 48:
                continue
            queue = deque([(x, y)])
            visited[flat] = 1
            component: list[tuple[int, int]] = []
            while queue:
                cx, cy = queue.popleft()
                component.append((cx, cy))
                for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                    if nx < 0 or nx >= width or ny < 0 or ny >= height:
                        continue
                    nflat = ny * width + nx
                    if visited[nflat] or pixels[nx, ny] < 48:
                        continue
                    visited[nflat] = 1
                    queue.append((nx, ny))
            if len(component) > len(best):
                best = component
    keep = Image.new("L", image.size, 0)
    keep_pixels = keep.load()
    for x, y in best:
        keep_pixels[x, y] = pixels[x, y]
    result = image.copy()
    result.putalpha(keep.filter(ImageFilter.GaussianBlur(0.35)))
    return result


def _fit_transparent(
    image: Image.Image,
    size: tuple[int, int],
    margin: int,
    pixelated: bool = False,
) -> Image.Image:
    bbox = image.getbbox()
    if bbox is None:
        return Image.new("RGBA", size, (0, 0, 0, 0))
    subject = image.crop(bbox)
    target = (max(1, size[0] - margin * 2), max(1, size[1] - margin * 2))
    subject.thumbnail(
        target,
        Image.Resampling.NEAREST if pixelated else Image.Resampling.LANCZOS,
    )
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    x = (size[0] - subject.width) // 2
    y = (size[1] - subject.height) // 2
    canvas.alpha_composite(subject, (x, y))
    return canvas


def standardize_backgrounds() -> None:
    for source_name, target_name in BACKGROUND_SOURCES.items():
        _save(_cover(_open(SOURCE / source_name), (2560, 1440)), ROOT / "assets/sprites/bg" / target_name)


def standardize_cards() -> None:
    for source_name, target_name in CARD_SOURCES.items():
        card = _cover(_open(SOURCE / "cards" / source_name), (512, 512))
        _save(card, ROOT / "assets/sprites/cards" / target_name)


def standardize_mimo() -> None:
    expressions = _open(GENERATED / "mimo_expressions_source_v1.png")
    for index, expression_id in enumerate(EXPRESSION_IDS):
        cell = _remove_green(_grid_cell(expressions, 2, 2, index))
        _save(
            _fit_transparent(cell, (512, 512), 18),
            ROOT / "assets/sprites/chars/mimo" / f"portrait_{expression_id}.png",
        )

    poses = _open(GENERATED / "mimo_key_poses_source_v1.png")
    pose_images: dict[str, Image.Image] = {}
    for index, pose_id in enumerate(POSE_IDS):
        cell = _remove_green(_grid_cell(poses, 3, 2, index))
        runtime = _fit_transparent(cell, (640, 720), 24)
        pose_images[pose_id] = runtime
        _save(runtime, ROOT / "assets/sprites/chars/mimo" / f"pose_{pose_id}.png")
    _save(pose_images["ready"], ROOT / "assets/sprites/chars/player_mimo_extraction.png")

    bible = _open(SOURCE / "mimo_character_bible_v1.png")
    for direction, ratios in DIRECTION_BOXES.items():
        left, top, right, bottom = ratios
        crop = bible.crop((
            round(left * bible.width),
            round(top * bible.height),
            round(right * bible.width),
            round(bottom * bible.height),
        ))
        crop = _retain_largest_component(_remove_neutral_background(crop))
        _save(
            _fit_transparent(crop, (256, 256), 14, pixelated=True),
            ROOT / "assets/sprites/map/mimo" / f"mimo_{direction}.png",
        )


def standardize_enemies() -> None:
    atlas = _open(GENERATED / "enemy_battle_atlas_source_v1.png")
    for index, enemy_id in enumerate(ENEMY_IDS):
        cell = _remove_green(_grid_cell(atlas, 3, 3, index))
        battle = _fit_transparent(cell, (640, 640), 24)
        _save(battle, ROOT / "assets/sprites/chars/enemies" / f"{enemy_id}.png")
        _save(
            _fit_transparent(cell, (128, 128), 8, pixelated=True),
            ROOT / "assets/sprites/map/enemies" / f"{enemy_id}.png",
        )


def standardize_current_catalog() -> list[Path]:
    """导出当前已审核源图，不对复杂玻璃与金属做破坏性自动去背。"""
    outputs: list[Path] = []

    for source_name, target_name in CURRENT_BACKGROUND_SOURCES.items():
        target = ROOT / "assets/sprites/bg" / target_name
        _save(
            _cover(_open(CURRENT_SOURCE / "backgrounds" / source_name), (1600, 900)),
            target,
        )
        outputs.append(target)

    for card_id in CURRENT_CARD_IDS:
        target = ROOT / "assets/sprites/cards" / f"{card_id}.png"
        _save(
            _cover(
                _open(CURRENT_SOURCE / "cards" / f"{card_id}_source_v1.png"),
                (512, 512),
            ),
            target,
        )
        outputs.append(target)

    for item_id in ITEM_IDS:
        target = ROOT / "assets/sprites/items" / f"{item_id}.png"
        _save(
            _cover(
                _open(CURRENT_SOURCE / "props" / f"{item_id}_source_v1.png"),
                (512, 512),
            ),
            target,
        )
        outputs.append(target)

    for equipment_id in EQUIPMENT_IDS:
        target = ROOT / "assets/sprites/equipment" / f"{equipment_id}.png"
        _save(
            _cover(
                _open(CURRENT_SOURCE / "props" / f"{equipment_id}_source_v1.png"),
                (512, 512),
            ),
            target,
        )
        outputs.append(target)

    for pet_id in PET_IDS:
        main_target = ROOT / "assets/sprites/pets" / f"{pet_id}_main.png"
        map_target = ROOT / "assets/sprites/pets" / f"{pet_id}_map.png"
        _save(
            _cover(
                _open(CURRENT_SOURCE / "pets" / f"{pet_id}_main_source_v1.png"),
                (512, 512),
            ),
            main_target,
        )
        _save(
            _cover(
                _open(CURRENT_SOURCE / "pets" / f"{pet_id}_icon_source_v1.png"),
                (128, 128),
            ),
            map_target,
        )
        outputs.extend([main_target, map_target])

    for event_id in EVENT_IDS:
        target = ROOT / "assets/sprites/events" / f"{event_id}.png"
        _save(
            _cover(
                _open(CURRENT_SOURCE / "events" / f"{event_id}_source_v1.png"),
                (1280, 720),
            ),
            target,
        )
        outputs.append(target)

    for contract_id in CONTRACT_IDS:
        target = ROOT / "assets/sprites/contracts" / f"{contract_id}.png"
        _save(
            _cover(
                _open(
                    CURRENT_SOURCE / "contracts" / f"{contract_id}_source_v1.png"
                ),
                (256, 256),
            ),
            target,
        )
        outputs.append(target)

    for output in outputs:
        if not output.exists() or output.stat().st_size == 0:
            raise RuntimeError(f"运行时素材导出失败：{output}")
    return outputs


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--current-catalog",
        action="store_true",
        help="仅导出 assets/source 下当前已审核素材",
    )
    args = parser.parse_args()

    if args.current_catalog:
        outputs = standardize_current_catalog()
        print(f"当前美术目录标准化完成：{len(outputs)} 个运行时文件。")
        return

    standardize_backgrounds()
    standardize_cards()
    standardize_mimo()
    standardize_enemies()
    print("模因远征旧版运行时素材标准化完成。")


if __name__ == "__main__":
    main()
