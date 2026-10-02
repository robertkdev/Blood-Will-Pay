extends "res://tests/visual/natural_axiom_chapter_four_main_flow_smoke.gd"

const AXIOM_CAMPAIGN_SMOKE_NAME: String = "NaturalAxiomCampaignMainFlowSmoke"
const AXIOM_CAMPAIGN_TARGET_CHAPTER: int = 6
const AXIOM_CAMPAIGN_TARGET_ROUND: int = 1
const AXIOM_CAMPAIGN_MAX_BATTLES: int = 44
const AXIOM_CAMPAIGN_ROUND_TIMEOUT: float = 240.0

func _flow_smoke_name() -> String:
	return AXIOM_CAMPAIGN_SMOKE_NAME

func _flow_target_chapter() -> int:
	return AXIOM_CAMPAIGN_TARGET_CHAPTER

func _flow_target_round() -> int:
	return AXIOM_CAMPAIGN_TARGET_ROUND

func _flow_max_battles() -> int:
	return AXIOM_CAMPAIGN_MAX_BATTLES

func _flow_round_timeout() -> float:
	return AXIOM_CAMPAIGN_ROUND_TIMEOUT

# The inherited fight_result records the destination screen. Observe the actual
# terminal signal separately so a nonterminal loss is not described as a win.
func _play_two_stage_round() -> Dictionary:
	var combat: Control = _main.get_node_or_null("CombatView") as Control if _main != null else null
	var controller: Variant = combat.get("controller") if combat != null else null
	var manager: CombatManager = controller.get("manager") as CombatManager if controller != null else null
	var observation: Dictionary[String, Variant] = {"outcome": "not_observed", "stage": -1, "event_count": 0}
	var observers: Dictionary[StringName, Callable] = {
		&"victory": Callable(self, "_record_campaign_battle_outcome").bind("victory", observation),
		&"defeat": Callable(self, "_record_campaign_battle_outcome").bind("defeat", observation),
		&"tie": Callable(self, "_record_campaign_battle_outcome").bind("tie", observation),
	}
	if manager != null:
		for signal_name: StringName in observers:
			manager.connect(signal_name, observers[signal_name])
	var result: Dictionary = await super._play_two_stage_round()
	if is_instance_valid(manager):
		for signal_name: StringName in observers:
			if manager.is_connected(signal_name, observers[signal_name]):
				manager.disconnect(signal_name, observers[signal_name])
	result["battle_outcome"] = String(observation["outcome"])
	result["battle_outcome_stage"] = int(observation["stage"])
	result["battle_outcome_event_count"] = int(observation["event_count"])
	if bool(result.get("resolved", false)):
		_expect(int(observation["event_count"]) == 1, "campaign resolved fight should report exactly one victory/defeat/tie signal, got %s" % JSON.stringify(observation))
	print("%s: battle_outcome %s" % [AXIOM_CAMPAIGN_SMOKE_NAME, JSON.stringify({
		"chapter": result.get("chapter_before", -1),
		"round": result.get("round_before", -1),
		"outcome": observation["outcome"],
		"outcome_stage": observation["stage"],
		"event_count": observation["event_count"],
		"destination": result.get("fight_result", ""),
		"advanced": result.get("advanced", false),
		"reserve_after": result.get("gold_after", -1),
	})])
	return result

func _record_campaign_battle_outcome(stage: int, outcome: String, observation: Dictionary[String, Variant]) -> void:
	observation["outcome"] = outcome
	observation["stage"] = stage
	observation["event_count"] = int(observation["event_count"]) + 1
