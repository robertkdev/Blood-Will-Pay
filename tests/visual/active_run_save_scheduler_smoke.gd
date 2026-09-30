extends Control

const SMOKE_NAME: String = "ActiveRunSaveSchedulerSmoke"

class SaveSchedulerProbe extends CombatController:
	var save_calls: int = 0

	func save_active_run_now() -> Dictionary:
		save_calls += 1
		_active_run_save_pending = false
		return {"ok": true}

var _failures: Array[String] = []

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var probe: SaveSchedulerProbe = SaveSchedulerProbe.new()
	probe.parent = self
	probe.manager = CombatManager.new()
	probe.manager.player_team = [Unit.new()]
	var previous_phase: GameState.GamePhase = GameState.phase as GameState.GamePhase
	GameState.set_phase(GameState.GamePhase.PREVIEW)
	for cycle: int in range(3):
		probe.call("_queue_active_run_save")
		probe.call("_queue_active_run_save")
		_expect(_timer_count() == 1, "repeated requests must coalesce into one owned timer")
		_expect(probe.save_calls == cycle, "queueing must not save synchronously")
		await get_tree().process_frame
		_expect(probe.save_calls == cycle, "active-run save must not preempt the first reroll result frame")
		_expect(probe._active_run_save_pending, "save must remain coalesced during the first frame")
		var deadline: int = Time.get_ticks_msec() + 1500
		while probe.save_calls == cycle and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
		_expect(probe.save_calls == cycle + 1, "queued save must complete once within its bounded delay")
		_expect(not probe._active_run_save_pending, "completed save must clear its pending flag")
		await get_tree().process_frame
		await get_tree().process_frame
		_expect(_timer_count() == 0, "completed save must release its timer instead of accumulating scene children")
	GameState.set_phase(previous_phase)
	probe.manager.free()
	_finish()

func _timer_count() -> int:
	var count: int = 0
	for child: Node in get_children():
		if child is Timer:
			count += 1
	return count

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)

func _finish() -> void:
	if _failures.is_empty():
		print(SMOKE_NAME + ": OK")
		get_tree().quit(0)
		return
	for failure: String in _failures:
		push_error(SMOKE_NAME + ": " + failure)
	get_tree().quit(1)
