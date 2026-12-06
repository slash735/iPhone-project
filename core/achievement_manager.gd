extends Node
## Autoload ligero para rastreo de logros estilo consola.
## Escucha senales de SimulationEngine sin acoplarse a la UI ni a las estaciones.
## Preparado para sincronizar con Apple Game Center en fases futuras de iOS.

signal achievement_unlocked(achievement: Dictionary)

var _achievements: Dictionary = {}


func _ready() -> void:
	_register_default_achievements()
	_connect_simulation_signals()


func _register_default_achievements() -> void:
	var defs: Array[Dictionary] = [
		{
			"id": "ach_first_day",
			"game_center_id": "com.burgercorp.ach.first_day",
			"title": "Primer Corte de Caja",
			"description": "Completa tu primer dia de operacion en BurgerCorp.",
		},
		{
			"id": "ach_ultra_additives",
			"game_center_id": "com.burgercorp.ach.ultra_additives",
			"title": "Sabor Quimico",
			"description": "Activa el engorde Ultra-Aditivos en la granja.",
		},
		{
			"id": "ach_first_dilemma",
			"game_center_id": "com.burgercorp.ach.first_dilemma",
			"title": "Decision Ejecutiva",
			"description": "Resuelve tu primer dilema de un asesor corporativo.",
		},
		{
			"id": "ach_clean_audit",
			"game_center_id": "com.burgercorp.ach.clean_audit",
			"title": "Manos Limpias",
			"description": "Ejecuta una auditoria sanitaria de emergencia.",
		},
		{
			"id": "ach_margin_4k",
			"game_center_id": "com.burgercorp.ach.margin_4k",
			"title": "Margen Corporativo",
			"description": "Acumula $4,000 o mas en caja.",
		},
		{
			"id": "ach_mission_1_clear",
			"game_center_id": "com.burgercorp.ach.mission_1_clear",
			"title": "Gerente del Mes",
			"description": "Completa con exito la Mision 1.",
		},
	]

	for def in defs:
		var entry: Dictionary = def.duplicate()
		entry["unlocked"] = false
		entry["unlocked_day"] = -1
		_achievements[entry["id"]] = entry


func _connect_simulation_signals() -> void:
	if not is_instance_valid(SimulationEngine):
		return
	SimulationEngine.tick_completed.connect(_on_tick_completed)
	SimulationEngine.player_action.connect(_on_player_action)
	SimulationEngine.dilemma_resolved.connect(_on_dilemma_resolved)
	SimulationEngine.game_ended.connect(_on_game_ended)


func get_unlocked_count() -> int:
	var count: int = 0
	for entry in _achievements.values():
		if entry["unlocked"]:
			count += 1
	return count


func get_total_count() -> int:
	return _achievements.size()


func get_all_achievements() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in _achievements.values():
		result.append(entry.duplicate())
	return result


func unlock(achievement_id: String, current_day: int = -1) -> bool:
	if not _achievements.has(achievement_id):
		return false
	var entry: Dictionary = _achievements[achievement_id]
	if entry["unlocked"]:
		return false

	entry["unlocked"] = true
	entry["unlocked_day"] = current_day
	_sync_to_game_center(str(entry["game_center_id"]))
	print("[AchievementManager] Desbloqueado: %s (%s)" % [entry["title"], entry["id"]])
	achievement_unlocked.emit(entry.duplicate())
	return true


func _sync_to_game_center(_game_center_id: String) -> void:
	# Punto de integracion para plugin nativo de Apple Game Center en iOS.
	pass


# ==============================================================================
# LISTENERS DE EVENTOS DE SIMULACION
# ==============================================================================

func _on_tick_completed(day: int, state: GameState) -> void:
	if day >= 2:
		unlock("ach_first_day", day)
	if state.money >= 4000.0:
		unlock("ach_margin_4k", day)


func _on_player_action(action_id: String, payload: Dictionary) -> void:
	var day: int = SimulationEngine.state.day
	if action_id == "set_growth_intensity" and int(payload.get("level", 1)) == 3:
		unlock("ach_ultra_additives", day)
	elif action_id == "run_sanitary_audit":
		unlock("ach_clean_audit", day)


func _on_dilemma_resolved(_dilemma_id: String, _choice_index: int) -> void:
	unlock("ach_first_dilemma", SimulationEngine.state.day)


func _on_game_ended(victory: bool, _reason: String) -> void:
	if victory and SimulationEngine.state.mission_id == "m01_primer_bocado":
		unlock("ach_mission_1_clear", SimulationEngine.state.day)
