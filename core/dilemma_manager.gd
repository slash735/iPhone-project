class_name DilemmaManager
extends RefCounted
## Evalua condiciones de dilemas de la mision activa y aplica las consecuencias
## de la decision del jugador sobre GameState.

var _pool: Array[DilemmaData] = []
var _triggered_ids: Dictionary = {}
var _last_dilemma_day: int = -10
var _cooldown_days: int = 2


func setup(dilemmas: Array[DilemmaData]) -> void:
	_pool = dilemmas.duplicate()
	_triggered_ids.clear()
	_last_dilemma_day = -10


func evaluate_tick(state: GameState) -> DilemmaData:
	# Prioridad 1: Dilema de inspeccion si la presion llego a 100%
	if state.inspection_heat >= 100.0:
		for d in _pool:
			if d.min_inspection_heat >= 0.0 and state.inspection_heat >= d.min_inspection_heat:
				if not (d.once and _triggered_ids.has(d.id)):
					return _mark_triggered(d, state.day)

	# Prioridad 2: Dilemas programados para un dia exacto
	for d in _pool:
		if d.trigger_day == state.day and not (d.once and _triggered_ids.has(d.id)):
			return _mark_triggered(d, state.day)

	# Prioridad 3: Dilemas dinamicos (respetando cooldown para no saturar)
	if state.day - _last_dilemma_day < _cooldown_days:
		return null

	for d in _pool:
		if d.trigger_day >= 0 or d.min_inspection_heat >= 0.0:
			continue
		if d.once and _triggered_ids.has(d.id):
			continue
		if state.day < d.min_day:
			continue

		var risk_ok: bool = (d.min_sanitary_risk < 0.0) or (state.sanitary_risk >= d.min_sanitary_risk)
		var soil_ok: bool = (d.max_soil_health < 0.0) or (state.soil_health <= d.max_soil_health)
		var has_dynamic_rule: bool = (d.min_sanitary_risk >= 0.0) or (d.max_soil_health >= 0.0)
		if has_dynamic_rule and risk_ok and soil_ok:
			return _mark_triggered(d, state.day)

	return null


func apply_choice(dilemma: DilemmaData, choice_index: int, state: GameState) -> String:
	if dilemma == null or choice_index < 0 or choice_index >= dilemma.choices.size():
		return ""

	var choice: Dictionary = dilemma.choices[choice_index]
	var effects: Dictionary = choice.get("effects", {})

	state.money += float(effects.get("money", 0.0))
	state.reputation = clampf(state.reputation + float(effects.get("reputation", 0.0)), 0.0, 100.0)
	state.sanitary_risk = clampf(
		state.sanitary_risk + float(effects.get("sanitary_risk", 0.0)),
		0.0,
		SimConfig.MAX_SANITARY_RISK
	)
	state.soil_health = clampf(state.soil_health + float(effects.get("soil_health", 0.0)), 5.0, 100.0)
	state.feed_stock = maxf(0.0, state.feed_stock + float(effects.get("feed_stock", 0.0)))
	state.inspection_heat = clampf(
		state.inspection_heat + float(effects.get("inspection_heat", 0.0)),
		0.0,
		100.0
	)
	state.dilemmas_resolved += 1

	var label: String = str(choice.get("label", "Opcion"))
	return "Decision (%s): %s." % [dilemma.advisor_name, label]


func _mark_triggered(dilemma: DilemmaData, day: int) -> DilemmaData:
	_triggered_ids[dilemma.id] = true
	_last_dilemma_day = day
	return dilemma
