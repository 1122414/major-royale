"""数据文件校验测试。"""

import json
import struct
from pathlib import Path

DATA_DIR = Path(__file__).parent.parent / "data"
CARD_ART_DIR = Path(__file__).parent.parent / "assets" / "sprites" / "cards"
ROOT = Path(__file__).parent.parent


def _json_files(folder: str):
    path = DATA_DIR / folder
    if not path.exists():
        return []
    return list(path.glob("*.json"))


def _load_all_cards() -> dict:
    cards = {}
    for file in _json_files("cards"):
        data = json.loads(file.read_text(encoding="utf-8"))
        for card in data.get("cards", []):
            cards[card["id"]] = card
    return cards


def _load_all_enemies() -> dict:
    enemies = {}
    for file in _json_files("enemies"):
        data = json.loads(file.read_text(encoding="utf-8"))
        for enemy in data.get("enemies", []):
            enemies[enemy["id"]] = enemy
    return enemies


def _all_records(folder: str, collection_key: str):
    for file in _json_files(folder):
        data = json.loads(file.read_text(encoding="utf-8"))
        for record in data.get(collection_key, []):
            yield file, record


def _catalog_records(folder: str, collection_key: str) -> list[dict]:
    return [record for _file, record in _all_records(folder, collection_key)]


def test_content_baseline():
    assert len(_json_files("worlds")) == 3
    assert len(_json_files("majors")) == 10
    assert len(_load_all_cards()) == 387
    assert len(_load_all_enemies()) == 43
    assert sum(1 for _ in _all_records("events", "events")) == 29


def test_world_packages_reference_existing_content():
    cards = _load_all_cards()
    character_ids = {
        json.loads(file.read_text(encoding="utf-8"))["id"]
        for file in _json_files("majors")
    }
    seen = set()
    for file in _json_files("worlds"):
        world = json.loads(file.read_text(encoding="utf-8"))
        world_id = world.get("id", "")
        assert world_id and world_id not in seen, f"无效或重复的世界 ID: {world_id}"
        seen.add(world_id)
        assert world.get("name"), f"{file} 缺少世界名称"
        availability = world.get("availability", "available")
        assert availability in {"available", "foundation"}, f"{world_id} 具有未知可用状态"
        if availability == "available":
            assert world.get("selection_scene_path", "").startswith("res://")
            assert world.get("exploration_scene_path", "").startswith("res://")
            assert world.get("character_ids"), f"{world_id} 没有可用角色"
        else:
            assert world.get("exploration_scene_path", "").startswith("res://")
        assert set(world["character_ids"]) <= character_ids, f"{world_id} 引用了未知角色"
        assert set(world.get("shared_card_ids", [])) <= cards.keys(), f"{world_id} 引用了未知共享卡牌"
        assert isinstance(world.get("run_state_schema", {}), dict)


def test_meme_extraction_is_primary_playable_world():
    world = json.loads((DATA_DIR / "worlds" / "meme_extraction.json").read_text(encoding="utf-8"))
    assert world["availability"] == "available"
    assert world["character_ids"] == ["mimo_extraction"]
    assert world["selection_scene_path"] == "res://src/ui/screens/major_select.tscn"
    assert world["exploration_scene_path"] == "res://src/ui/screens/extraction_map.tscn"


def test_majors_have_required_fields():
    for file in _json_files("majors"):
        data = json.loads(file.read_text(encoding="utf-8"))
        assert "id" in data, f"{file} 缺少 id"
        assert "name" in data, f"{file} 缺少 name"
        assert "stats" in data, f"{file} 缺少 stats"
        assert "starter_deck" in data, f"{file} 缺少 starter_deck"
        assert len(data["starter_deck"]) > 0


def test_cards_loadable():
    for file in _json_files("cards"):
        data = json.loads(file.read_text(encoding="utf-8"))
        assert "cards" in data
        for card in data["cards"]:
            assert "id" in card
            assert "name" in card
            assert "cost" in card
            assert "type" in card
            assert card["type"] in {"attack", "defense", "skill", "control", "heal", "finisher"}


def test_enemies_loadable():
    for file in _json_files("enemies"):
        data = json.loads(file.read_text(encoding="utf-8"))
        for enemy in data.get("enemies", []):
            assert "id" in enemy
            assert "name" in enemy
            assert "hp" in enemy
            assert enemy["type"] in {"normal", "elite", "boss", "ai_native"}


def test_meme_extraction_enemy_contract():
    enemies = {
        enemy_id: enemy
        for enemy_id, enemy in _load_all_enemies().items()
        if enemy_id.startswith("mx_")
    }
    assert len(enemies) == 9
    assert sum(enemy["type"] == "normal" for enemy in enemies.values()) == 6
    assert sum(enemy["type"] == "elite" for enemy in enemies.values()) == 2
    assert sum(enemy["type"] == "boss" for enemy in enemies.values()) == 1
    movement_ids = {
        record["id"] for record in _catalog_records("movement", "movement_patterns")
    }
    loot_ids = {record["id"] for record in _catalog_records("loot", "loot_tables")}
    for enemy in enemies.values():
        assert enemy["map_behavior"] in {"guard", "chase", "patrol", "loot"}
        assert enemy["movement_pattern_id"] in movement_ids
        assert enemy["loot_table_id"] in loot_ids
        assert enemy["move_interval"] >= 1
        assert enemy["vision_range"] >= 0
        assert enemy["spawn_cost"] >= 0
        assert enemy["run_xp"] > 0


def test_events_loadable():
    for file in _json_files("events"):
        data = json.loads(file.read_text(encoding="utf-8"))
        for event in data.get("events", []):
            assert "id" in event
            assert "name" in event
            assert "description" in event


def test_meme_extraction_event_contract():
    events = [
        event
        for _file, event in _all_records("events", "events")
        if event.get("area") == "meme_extraction"
    ]
    expected_ids = {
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
    }
    assert {event["id"] for event in events} == expected_ids
    for event in events:
        assert len(event["choices"]) == 2
        assert {choice["id"] for choice in event["choices"]} == {"safe", "risk"}
        for choice in event["choices"]:
            assert choice["label"]
            assert choice["description"]
            assert isinstance(choice["effects"], list) and choice["effects"]


def test_meme_extraction_runtime_art_manifest():
    global_manifest = json.loads(
        (ROOT / "assets" / "art_manifest.json").read_text(encoding="utf-8")
    )
    assert (
        global_manifest["meme_extraction"]["manifest"]
        == "meme_extraction_art_manifest.json"
    )

    manifest_path = ROOT / "assets" / "meme_extraction_art_manifest.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    assert manifest["world_id"] == "meme_extraction"
    assert set(manifest["backgrounds"]) == {
        "map",
        "battle_corridor",
        "battle_version_garden",
        "battle_treasure",
        "battle_extraction",
        "battle_nest_courtyard",
        "battle_zero_maintenance",
        "archive_hall",
    }
    extraction_card_ids = {
        card_id
        for card_id, card in _load_all_cards().items()
        if card.get("world_id") == "meme_extraction"
    }
    assert set(manifest["card_art"]) == extraction_card_ids
    assert len(manifest["mimo"]["directions"]) == 4
    assert len(manifest["mimo"]["expressions"]) == 4
    assert len(manifest["mimo"]["poses"]) == 6
    assert len(manifest["mimo"]["protocol_beacons"]) == 3
    assert len(manifest["enemies"]) == 9
    assert len(manifest["items"]) == 6
    assert len(manifest["equipment"]) == 12
    assert len(manifest["pets"]) == 3
    assert len(manifest["events"]) == 10
    assert len(manifest["contracts"]) == 6

    def resolve(resource_path: str) -> Path:
        assert resource_path.startswith("res://")
        return ROOT / resource_path.removeprefix("res://")

    runtime_paths = list(manifest["backgrounds"].values())
    runtime_paths += list(manifest["card_art"].values())
    runtime_paths += [manifest["mimo"]["battle"], manifest["mimo"]["portrait"]]
    runtime_paths += list(manifest["mimo"]["directions"].values())
    runtime_paths += list(manifest["mimo"]["expressions"].values())
    runtime_paths += list(manifest["mimo"]["poses"].values())
    runtime_paths += list(manifest["mimo"]["protocol_beacons"].values())
    for enemy in manifest["enemies"].values():
        runtime_paths += [enemy["battle"], enemy["map"], enemy["hit_mask"]]
        runtime_paths += list(enemy.get("phase_layers", {}).values())
    runtime_paths += list(manifest["items"].values())
    runtime_paths += list(manifest["equipment"].values())
    runtime_paths += list(manifest["events"].values())
    runtime_paths += list(manifest["contracts"].values())
    for pet in manifest["pets"].values():
        runtime_paths += list(pet.values())
    for resource_path in runtime_paths:
        image_path = resolve(resource_path)
        assert image_path.exists(), f"运行时美术缺失: {resource_path}"
        data = image_path.read_bytes()
        assert data[:8] == b"\x89PNG\r\n\x1a\n"

    for resource_path in manifest["backgrounds"].values():
        data = resolve(resource_path).read_bytes()
        assert struct.unpack(">II", data[16:24]) == (2560, 1440)
    for resource_path in manifest["card_art"].values():
        data = resolve(resource_path).read_bytes()
        assert struct.unpack(">II", data[16:24]) == (512, 512)
    for source_path in manifest["generated_sources"].values():
        assert resolve(source_path).exists()


def test_major_starter_deck_cards_exist():
    cards = _load_all_cards()
    for file in _json_files("majors"):
        data = json.loads(file.read_text(encoding="utf-8"))
        for card_id in data["starter_deck"]:
            assert card_id in cards, f"专业 {data['id']} 的初始卡组包含未知卡牌 {card_id}"


def test_no_duplicate_card_ids():
    seen = set()

    for _file, card in _all_records("cards", "cards"):
        card_id = card["id"]
        assert card_id not in seen, f"重复的卡牌 ID: {card_id}"
        seen.add(card_id)


def test_no_duplicate_enemy_ids():
    seen = set()
    for _file, enemy in _all_records("enemies", "enemies"):
        enemy_id = enemy["id"]
        assert enemy_id not in seen, f"重复的敌人 ID: {enemy_id}"
        seen.add(enemy_id)


def test_every_card_has_standardized_art():
    cards = _load_all_cards()
    runtime_cards = {
        card_id: card
        for card_id, card in cards.items()
        if card.get("world_id") != "meme_extraction"
    }
    missing = sorted(card_id for card_id in runtime_cards if not (CARD_ART_DIR / f"{card_id}.png").exists())
    assert not missing, f"以下卡牌缺少独立插画: {missing}"
    for card_id in runtime_cards:
        image_path = CARD_ART_DIR / f"{card_id}.png"
        data = image_path.read_bytes()
        assert data[:8] == b"\x89PNG\r\n\x1a\n", f"{image_path} 不是有效 PNG"
        width, height = struct.unpack(">II", data[16:24])
        assert (width, height) == (256, 256), f"{image_path} 尺寸应为 256×256"


def test_meme_extraction_card_contract():
    cards = [
        card
        for card in _load_all_cards().values()
        if card.get("world_id") == "meme_extraction"
    ]
    assert len(cards) == 45
    expected = {"common": 9, "fate": 12, "script": 12, "trending": 12}
    assert {
        archetype: sum(card.get("archetype") == archetype for card in cards)
        for archetype in expected
    } == expected
    for card in cards:
        assert card["rarity"] in {"common", "advanced", "epic", "legendary"}
        assert card["acquisition_channel"] in {
            "starter", "regular", "merchant", "event", "boss", "quest", "generated"
        }
        assert card["unlock_stage"] in {"early", "mid", "late", "all"}
        assert isinstance(card.get("upgrade"), dict) and card["upgrade"].get("description")


def test_extraction_catalog_counts_and_references():
    maps = _catalog_records("maps", "templates")
    movement = _catalog_records("movement", "movement_patterns")
    items = _catalog_records("items", "items")
    equipment = _catalog_records("equipment", "equipment")
    pets = _catalog_records("pets", "pets")
    contracts = _catalog_records("contracts", "contracts")
    loot = _catalog_records("loot", "loot_tables")
    assert [len(records) for records in (maps, movement, items, equipment, pets, contracts, loot)] == [
        3, 6, 6, 12, 3, 6, 3
    ]
    catalogs = {
        "items": {record["id"] for record in items},
        "equipment": {record["id"] for record in equipment},
        "pets": {record["id"] for record in pets},
    }
    movement_ids = {record["id"] for record in movement}
    for item in items:
        pattern_id = item.get("movement_pattern_id", "")
        assert not pattern_id or pattern_id in movement_ids
    for table in loot:
        for entry in table["entries"]:
            assert entry["catalog"] in catalogs
            assert entry["id"] in catalogs[entry["catalog"]]
