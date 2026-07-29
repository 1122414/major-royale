class_name MimoCrossProtocol
extends RefCounted
## 协议转译：每回合前两次跨流派手动出牌获得2格挡。

var state: Dictionary = {}


func bind(protocol_state: Dictionary) -> void:
	state = protocol_state


func on_turn_started() -> void:
	state["translation_triggers"] = 0
	state["last_archetype"] = ""


func on_card_played(battle, card: Resource) -> void:
	if card == null or bool(card.generated):
		return
	var archetype := str(card.archetype)
	if archetype not in ["fate", "script", "trending"]:
		return
	var previous := str(state.get("last_archetype", ""))
	var trigger_limit := 2 + maxi(0, int(state.get("cross_archetype_limit_bonus", 0)))
	if (
		not previous.is_empty()
		and previous != archetype
		and int(state.get("translation_triggers", 0)) < trigger_limit
	):
		state["translation_triggers"] = int(state.get("translation_triggers", 0)) + 1
		var first_bonus := (
			maxi(0, int(state.get("first_cross_block_bonus", 0)))
			if int(state.translation_triggers) == 1
			else 0
		)
		battle.player.gain_shield(
			battle.modify_shield_amount(battle.player, battle.player, 2 + first_bonus)
		)
		battle.notify_world_rule_feedback(
			"协议转译 %d/%d：跨流派获得%d格挡"
			% [int(state.translation_triggers), trigger_limit, 2 + first_bonus]
		)
	state["last_archetype"] = archetype
	battle.notify_character_resource_updated()
