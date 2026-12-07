extends Node
## Autoload principal de simulacion de BurgerCorp (v1.5).
## Conecta las 4 estaciones interactivas (Granja -> Planta -> Local -> Oficina)
## con misiones, dilemas de asesores y AchievementManager.

signal mission_loaded(mission: MissionConfig)
signal state_changed(state: GameState)
signal tick_completed(day: int, state: GameState)
signal speed_changed(speed_multiplier: int)
signal player_action(action_id: String, payload: Dictionary)
signal dilemma_triggered(dilemma: DilemmaData)
signal dilemma_resolved(dilemma_id: String, choice_index: int)
signal game_ended(victory: bool, reason: String)

var state: GameState = GameState.new()
var current_mission: MissionConfig = null
var active_dilemma: DilemmaData = null
var speed_multiplier: int = 1 # 0 = Pausa, 1 = 1x, 2 = 2x

var _tick_timer: Timer
var _dilemma_manager: DilemmaManager = DilemmaManager.new()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _current_mission_path: String = SimConfig.DEFAULT_MISSION_PATH
var _speed_before_dilemma: int = 1


func _ready() -> void:
	_rng.randomize()
	_tick_timer = Timer.new()
	_tick_timer.one_shot = false
	_tick_timer.wait_time = SimConfig.BASE_TICK_SECONDS
	_tick_timer.timeout.connect(_on_tick_timeout)
	add_child(_tick_timer)

	load_mission(SimConfig.DEFAULT_MISSION_PATH)


func load_mission(mission_path: String) -> void:
	_current_mission_path = mission_path
	var mission: MissionConfig = MissionConfig.from_json(mission_path)
	start_mission(mission)


func start_mission(mission: MissionConfig) -> void:
	current_mission = mission
	active_dilemma = null
	state.apply_mission(mission)
	_dilemma_manager.setup(mission.dilemmas if mission != null else [])
	set_speed(1)
	mission_loaded.emit(current_mission)
	state_changed.emit(state)


func restart_current_mission() -> void:
	if current_mission != null:
		start_mission(current_mission)
	else:
		load_mission(_current_mission_path)


func set_speed(multiplier: int) -> void:
	speed_multiplier = clampi(multiplier, 0, 2)
	if speed_multiplier == 0 or state.is_game_over or active_dilemma != null:
		_tick_timer.stop()
	else:
		_tick_timer.wait_time = SimConfig.BASE_TICK_SECONDS / float(speed_multiplier)
		if _tick_timer.is_stopped():
			_tick_timer.start()
	speed_changed.emit(speed_multiplier)


func step_one_day() -> void:
	if state.is_game_over or active_dilemma != null:
		return
	_process_tick()


func resolve_dilemma(choice_index: int) -> void:
	if active_dilemma == null:
		return

	var resolved: DilemmaData = active_dilemma
	var prev_soil: float = state.soil_health
	var log_msg: String = _dilemma_manager.apply_choice(resolved, choice_index, state)
	active_dilemma = null

	# Si el dilema modifico soil_health, propagarlo a las parcelas activas
	var soil_diff: float = state.soil_health - prev_soil
	if absf(soil_diff) > 0.1:
		for p in state.farm_plots:
			p["fertility"] = clampf(float(p["fertility"]) + soil_diff, 5.0, 100.0)
			if str(p["type"]) == "dead" and float(p["fertility"]) >= 30.0:
				p["type"] = "empty"
		state.recompute_soil_health()

	if not log_msg.is_empty():
		state.last_log = log_msg

	dilemma_resolved.emit(resolved.id, choice_index)

	if _check_end_conditions():
		set_speed(0)
		state_changed.emit(state)
		game_ended.emit(state.is_victory, state.end_reason)
		return

	state_changed.emit(state)
	set_speed(_speed_before_dilemma)


func _can_act() -> bool:
	return (not state.is_game_over) and (active_dilemma == null)


# ==============================================================================
# 1. ACCIONES TACTILES DE GRANJA
# ==============================================================================

func farm_clear_forest(plot_idx: int) -> bool:
	if not _can_act() or plot_idx < 0 or plot_idx >= state.farm_plots.size():
		return false
	var plot: Dictionary = state.farm_plots[plot_idx]
	if str(plot["type"]) != "forest" or state.money < SimConfig.PLOT_CLEAR_FOREST_COST:
		return false
	state.money -= SimConfig.PLOT_CLEAR_FOREST_COST
	state.reputation = maxf(0.0, state.reputation - SimConfig.PLOT_CLEAR_FOREST_REP_HIT)
	plot["type"] = "empty"
	plot["fertility"] = 95.0
	state.recompute_soil_health()
	state.last_log = "Granja: Bosque talado (-$%d, -%.0f Rep)." % [
		int(SimConfig.PLOT_CLEAR_FOREST_COST), SimConfig.PLOT_CLEAR_FOREST_REP_HIT
	]
	player_action.emit("farm_clear_forest", {"plot": plot_idx})
	state_changed.emit(state)
	return true


func farm_set_plot(plot_idx: int, new_type: String) -> bool:
	if not _can_act() or plot_idx < 0 or plot_idx >= state.farm_plots.size():
		return false
	var plot: Dictionary = state.farm_plots[plot_idx]
	var cur_type: String = str(plot["type"])

	if new_type == "crop" and cur_type == "empty":
		if state.money < SimConfig.PLOT_PLANT_CROP_COST:
			return false
		state.money -= SimConfig.PLOT_PLANT_CROP_COST
		plot["type"] = "crop"
		state.last_log = "Granja: Cereal sembrado en parcela %d (-$%d)." % [
			plot_idx + 1, int(SimConfig.PLOT_PLANT_CROP_COST)
		]
	elif new_type == "pasture" and cur_type == "empty":
		if state.money < SimConfig.PLOT_BUILD_PASTURE_COST:
			return false
		state.money -= SimConfig.PLOT_BUILD_PASTURE_COST
		plot["type"] = "pasture"
		state.last_log = "Granja: Corral instalado en parcela %d (-$%d)." % [
			plot_idx + 1, int(SimConfig.PLOT_BUILD_PASTURE_COST)
		]
	elif new_type == "empty" and (cur_type == "crop" or cur_type == "pasture"):
		plot["type"] = "empty"
		state.last_log = "Granja: Parcela %d en descanso (recupera suelo)." % (plot_idx + 1)
	elif new_type == "empty" and cur_type == "dead":
		if state.money < SimConfig.PLOT_RECOVER_DEAD_COST:
			return false
		state.money -= SimConfig.PLOT_RECOVER_DEAD_COST
		plot["type"] = "empty"
		plot["fertility"] = 45.0
		state.recompute_soil_health()
		state.last_log = "Granja: Suelo arido rehabilitado (-$%d)." % int(SimConfig.PLOT_RECOVER_DEAD_COST)
	else:
		return false

	player_action.emit("farm_set_plot", {"plot": plot_idx, "type": new_type})
	state_changed.emit(state)
	return true


func buy_feed() -> bool:
	if not _can_act() or state.money < SimConfig.FEED_PACK_COST:
		return false
	state.money -= SimConfig.FEED_PACK_COST
	state.feed_stock += SimConfig.FEED_PACK_AMOUNT
	state.last_log = "Granja: +%d alimento comprado (-$%d)." % [
		int(SimConfig.FEED_PACK_AMOUNT), int(SimConfig.FEED_PACK_COST)
	]
	player_action.emit("buy_feed", {})
	state_changed.emit(state)
	return true


func toggle_additives() -> void:
	if not _can_act():
		return
	state.use_additives = not state.use_additives
	state.last_log = "Granja: Alimento acelerado %s." % ("ACTIVADO" if state.use_additives else "DESACTIVADO")
	player_action.emit("toggle_additives", {"enabled": state.use_additives})
	state_changed.emit(state)


func farm_send_to_plant() -> bool:
	if not _can_act() or state.money < SimConfig.FARM_SEND_PLANT_COST:
		return false
	var has_pasture: bool = false
	for p in state.farm_plots:
		if str(p["type"]) == "pasture":
			has_pasture = true
			break
	if not has_pasture:
		return false
	for slot in state.plant_slots:
		if str(slot["state"]) == "empty":
			state.money -= SimConfig.FARM_SEND_PLANT_COST
			var sick_chance: float = 0.22 if state.use_additives else 0.06
			slot["state"] = "sick" if _rng.randf() < sick_chance else "healthy"
			state.last_log = "Granja: Lote enviado directo a Planta (-$%d)." % int(SimConfig.FARM_SEND_PLANT_COST)
			player_action.emit("farm_send_to_plant", {})
			state_changed.emit(state)
			return true
	return false


# ==============================================================================
# 2. ACCIONES TACTILES DE PLANTA
# ==============================================================================

func plant_process_healthy(slot_idx: int) -> bool:
	if not _can_act() or slot_idx < 0 or slot_idx >= state.plant_slots.size():
		return false
	var slot: Dictionary = state.plant_slots[slot_idx]
	if str(slot["state"]) != "healthy":
		return false
	slot["state"] = "empty"
	state.processed_units += SimConfig.HEALTHY_BATCH_BURGERS
	state.last_log = "Planta: Lote sano procesado (+%d combos listos)." % int(SimConfig.HEALTHY_BATCH_BURGERS)
	player_action.emit("plant_process_healthy", {"slot": slot_idx})
	state_changed.emit(state)
	return true


func plant_discard_sick(slot_idx: int) -> bool:
	if not _can_act() or slot_idx < 0 or slot_idx >= state.plant_slots.size():
		return false
	var slot: Dictionary = state.plant_slots[slot_idx]
	if str(slot["state"]) != "sick" or state.money < SimConfig.DISCARD_SICK_COST:
		return false
	state.money -= SimConfig.DISCARD_SICK_COST
	slot["state"] = "empty"
	state.sanitary_risk = maxf(0.0, state.sanitary_risk - SimConfig.DISCARD_SICK_RISK_RELIEF)
	state.last_log = "Planta: Lote enfermo descartado (-$%d, -%.0f Riesgo)." % [
		int(SimConfig.DISCARD_SICK_COST), SimConfig.DISCARD_SICK_RISK_RELIEF
	]
	player_action.emit("plant_discard_sick", {"slot": slot_idx})
	state_changed.emit(state)
	return true


func plant_mix_sick(slot_idx: int) -> bool:
	if not _can_act() or slot_idx < 0 or slot_idx >= state.plant_slots.size():
		return false
	var slot: Dictionary = state.plant_slots[slot_idx]
	if str(slot["state"]) != "sick":
		return false
	slot["state"] = "empty"
	state.processed_units += SimConfig.MIXED_SICK_BURGERS
	state.sanitary_risk = minf(SimConfig.MAX_SANITARY_RISK, state.sanitary_risk + SimConfig.MIX_SICK_RISK_PENALTY)
	state.last_log = "Planta: Lote enfermo mezclado (+%d combos, +%.0f Riesgo!)." % [
		int(SimConfig.MIXED_SICK_BURGERS), SimConfig.MIX_SICK_RISK_PENALTY
	]
	player_action.emit("plant_mix_sick", {"slot": slot_idx})
	state_changed.emit(state)
	return true


func toggle_plant_turbo() -> void:
	if not _can_act():
		return
	state.plant_turbo = not state.plant_turbo
	state.last_log = "Planta: Banda en modo %s." % ("TURBO" if state.plant_turbo else "NORMAL")
	player_action.emit("toggle_plant_turbo", {"turbo": state.plant_turbo})
	state_changed.emit(state)


func plant_run_qc_clean() -> bool:
	if not _can_act() or state.money < SimConfig.PLANT_QC_CLEAN_COST:
		return false
	state.money -= SimConfig.PLANT_QC_CLEAN_COST
	state.sanitary_risk = maxf(0.0, state.sanitary_risk - SimConfig.PLANT_QC_RISK_RELIEF)
	state.inspection_heat = maxf(0.0, state.inspection_heat - 15.0)
	state.last_log = "Planta: Limpieza y control de calidad (-$%d, -%.0f Riesgo)." % [
		int(SimConfig.PLANT_QC_CLEAN_COST), SimConfig.PLANT_QC_RISK_RELIEF
	]
	player_action.emit("plant_run_qc_clean", {})
	state_changed.emit(state)
	return true


# ==============================================================================
# 3. ACCIONES TACTILES DE RESTAURANTE
# ==============================================================================

func restaurant_hire_worker(worker_idx: int) -> bool:
	if not _can_act() or worker_idx < 0 or worker_idx >= state.workers.size():
		return false
	var w: Dictionary = state.workers[worker_idx]
	if bool(w["hired"]) or state.money < SimConfig.WORKER_HIRE_COST:
		return false
	state.money -= SimConfig.WORKER_HIRE_COST
	w["hired"] = true
	w["energy"] = 95.0
	w["slacking"] = false
	state.last_log = "Local: Nuevo empleado contratado (-$%d)." % int(SimConfig.WORKER_HIRE_COST)
	player_action.emit("restaurant_hire_worker", {"worker": worker_idx})
	state_changed.emit(state)
	return true


func restaurant_scold_worker(worker_idx: int) -> bool:
	if not _can_act() or worker_idx < 0 or worker_idx >= state.workers.size():
		return false
	var w: Dictionary = state.workers[worker_idx]
	if not bool(w["hired"]):
		return false
	w["energy"] = clampf(float(w["energy"]) + 45.0, 0.0, 100.0)
	w["slacking"] = false
	state.reputation = maxf(0.0, state.reputation - 1.5)
	state.last_log = "Local: Empleado reactivado a gritos (+Energia, -1.5 Rep)."
	player_action.emit("restaurant_scold_worker", {"worker": worker_idx})
	state_changed.emit(state)
	return true


func restaurant_bonus_worker(worker_idx: int) -> bool:
	if not _can_act() or worker_idx < 0 or worker_idx >= state.workers.size():
		return false
	var w: Dictionary = state.workers[worker_idx]
	if not bool(w["hired"]) or state.money < SimConfig.WORKER_BONUS_COST:
		return false
	state.money -= SimConfig.WORKER_BONUS_COST
	w["energy"] = 100.0
	w["slacking"] = false
	state.satisfaction = minf(100.0, state.satisfaction + 4.0)
	state.last_log = "Local: Bono entregado (-$%d, energia 100%%)." % int(SimConfig.WORKER_BONUS_COST)
	player_action.emit("restaurant_bonus_worker", {"worker": worker_idx})
	state_changed.emit(state)
	return true


func restaurant_motivate_team() -> bool:
	if not _can_act() or state.money < SimConfig.RESTAURANT_MOTIVATE_COST:
		return false
	state.money -= SimConfig.RESTAURANT_MOTIVATE_COST
	for w in state.workers:
		if bool(w["hired"]):
			w["energy"] = 100.0
			w["slacking"] = false
	state.satisfaction = minf(100.0, state.satisfaction + 8.0)
	state.last_log = "Local: Equipo motivado (-$%d, energia 100%%, +8%% Sat)." % int(SimConfig.RESTAURANT_MOTIVATE_COST)
	player_action.emit("restaurant_motivate_team", {})
	state_changed.emit(state)
	return true


func restaurant_clean_store() -> bool:
	if not _can_act() or state.money < SimConfig.RESTAURANT_CLEAN_COST:
		return false
	state.money -= SimConfig.RESTAURANT_CLEAN_COST
	state.satisfaction = minf(100.0, state.satisfaction + SimConfig.RESTAURANT_CLEAN_SAT_GAIN)
	state.sanitary_risk = maxf(0.0, state.sanitary_risk - SimConfig.RESTAURANT_CLEAN_RISK_RELIEF)
	state.last_log = "Local: Limpieza profunda (-$%d, +%.0f%% Sat, -%.0f%% Riesgo)." % [
		int(SimConfig.RESTAURANT_CLEAN_COST), SimConfig.RESTAURANT_CLEAN_SAT_GAIN, SimConfig.RESTAURANT_CLEAN_RISK_RELIEF
	]
	player_action.emit("restaurant_clean_store", {})
	state_changed.emit(state)
	return true


func adjust_menu_price(delta: float) -> void:
	if not _can_act():
		return
	state.menu_price = snappedf(
		clampf(state.menu_price + delta, SimConfig.MIN_MENU_PRICE, SimConfig.MAX_MENU_PRICE),
		0.1
	)
	player_action.emit("adjust_menu_price", {"menu_price": state.menu_price})
	state_changed.emit(state)


# ==============================================================================
# 4. ACCIONES TACTILES DE CORPORATIVO / OFICINA
# ==============================================================================

func toggle_marketing() -> void:
	if not _can_act():
		return
	state.marketing_active = not state.marketing_active
	state.last_log = "Oficina: Campana TV/Redes %s." % ("ACTIVA" if state.marketing_active else "PAUSADA")
	player_action.emit("toggle_marketing", {"active": state.marketing_active})
	state_changed.emit(state)


func run_sanitary_audit() -> bool:
	if not _can_act() or state.money < SimConfig.SANITARY_AUDIT_COST:
		return false
	state.money -= SimConfig.SANITARY_AUDIT_COST
	state.sanitary_risk = maxf(0.0, state.sanitary_risk - SimConfig.SANITARY_AUDIT_RISK_RELIEF)
	state.inspection_heat = maxf(0.0, state.inspection_heat - 25.0)
	state.last_log = "Oficina: Limpieza sanitaria (-$%d, -%.0f Riesgo)." % [
		int(SimConfig.SANITARY_AUDIT_COST), SimConfig.SANITARY_AUDIT_RISK_RELIEF
	]
	player_action.emit("run_sanitary_audit", {})
	state_changed.emit(state)
	return true


func run_lobby_bribe() -> bool:
	if not _can_act() or state.money < SimConfig.LOBBY_BRIBE_COST:
		return false
	state.money -= SimConfig.LOBBY_BRIBE_COST
	state.inspection_heat = maxf(0.0, state.inspection_heat - SimConfig.LOBBY_HEAT_RELIEF)
	state.reputation = maxf(0.0, state.reputation - SimConfig.LOBBY_REP_HIT)
	state.last_log = "Oficina: Lobby politico (-$%d, -%.0f Presion, -%.0f Rep)." % [
		int(SimConfig.LOBBY_BRIBE_COST), SimConfig.LOBBY_HEAT_RELIEF, SimConfig.LOBBY_REP_HIT
	]
	player_action.emit("run_lobby_bribe", {})
	state_changed.emit(state)
	return true


func run_greenwash_campaign() -> bool:
	if not _can_act() or state.money < SimConfig.GREENWASH_COST:
		return false
	state.money -= SimConfig.GREENWASH_COST
	state.reputation = minf(100.0, state.reputation + SimConfig.GREENWASH_REP_GAIN)
	state.last_log = "Oficina: Campana 'Eco-Friendly' (-$%d, +%.0f Rep)." % [
		int(SimConfig.GREENWASH_COST), SimConfig.GREENWASH_REP_GAIN
	]
	player_action.emit("run_greenwash_campaign", {})
	state_changed.emit(state)
	return true


# ==============================================================================
# BUCLE DIARIO DE SIMULACION (1 tick = 1 dia)
# ==============================================================================

func _on_tick_timeout() -> void:
	_process_tick()


func _process_tick() -> void:
	if state.is_game_over or active_dilemma != null:
		return

	var opex_mult: float = current_mission.opex_multiplier if current_mission != null else 1.0
	var demand_mult: float = current_mission.demand_multiplier if current_mission != null else 1.0
	var risk_mult: float = current_mission.risk_multiplier if current_mission != null else 1.0
	var soil_mult: float = current_mission.soil_degradation_multiplier if current_mission != null else 1.0

	var alerts: PackedStringArray = []

	# --- 1. GRANJA: Parcelas -> Alimento y Lotes de Ganado ---
	var active_plots: int = 0
	var pasture_count: int = 0
	var feed_prod: float = 0.0

	for p in state.farm_plots:
		var ptype: String = str(p["type"])
		var fert: float = float(p["fertility"])
		if ptype == "crop":
			active_plots += 1
			feed_prod += SimConfig.CROP_FEED_YIELD * (fert / 100.0)
			var drain: float = (4.8 if state.use_additives else 2.4) * soil_mult
			fert = maxf(0.0, fert - drain)
		elif ptype == "pasture":
			active_plots += 1
			pasture_count += 1
			var drain: float = (6.2 if state.use_additives else 2.8) * soil_mult
			fert = maxf(0.0, fert - drain)
		elif ptype == "empty":
			fert = minf(100.0, fert + 7.5)

		if (ptype == "crop" or ptype == "pasture") and fert <= 10.0:
			p["type"] = "dead"
			alerts.append("Una parcela murio por sobreexplotacion")
		p["fertility"] = fert

	state.recompute_soil_health()
	state.feed_stock += feed_prod

	var feed_needed: float = float(pasture_count) * SimConfig.PASTURE_FEED_NEED
	var starving: bool = false
	if state.feed_stock >= feed_needed:
		state.feed_stock -= feed_needed
	else:
		state.feed_stock = 0.0
		starving = pasture_count > 0
		if starving:
			state.sanitary_risk += 3.0 * risk_mult
			alerts.append("Falta alimento en granja")

	if state.use_additives and pasture_count > 0:
		state.sanitary_risk += 2.6 * risk_mult

	var opex_farm: float = float(active_plots) * SimConfig.PLOT_DAILY_OPEX + (
		SimConfig.ADDITIVES_DAILY_OPEX if state.use_additives else 0.0
	)

	# --- 2. PLANTA: Procesamiento automatico + Llegada de lotes ---
	var auto_cap: int = 2 if state.plant_turbo else 1
	var processed_today: int = 0
	for slot in state.plant_slots:
		if processed_today >= auto_cap:
			break
		var s_state: String = str(slot["state"])
		if s_state == "healthy":
			slot["state"] = "empty"
			state.processed_units += SimConfig.HEALTHY_BATCH_BURGERS
			processed_today += 1
		elif s_state == "sick":
			# Si el jugador no toco el lote enfermo, la banda lo tritura sola!
			slot["state"] = "empty"
			state.processed_units += SimConfig.MIXED_SICK_BURGERS
			state.sanitary_risk += 10.0 * risk_mult
			state.reputation = maxf(0.0, state.reputation - 3.0)
			alerts.append("Se filtro un lote enfermo en planta!")
			processed_today += 1

	var incoming_batches: int = pasture_count * (2 if state.use_additives else 1)
	if starving:
		incoming_batches = maxi(0, incoming_batches - 1)
	var sick_chance: float = 0.08
	if state.use_additives:
		sick_chance += 0.20
	if state.plant_turbo:
		sick_chance += 0.14
	if starving:
		sick_chance += 0.15

	var overflow: int = 0
	for _i in range(incoming_batches):
		var placed: bool = false
		for slot in state.plant_slots:
			if str(slot["state"]) == "empty":
				slot["state"] = "sick" if _rng.randf() < sick_chance else "healthy"
				placed = true
				break
		if not placed:
			overflow += 1

	if overflow > 0:
		state.sanitary_risk += float(overflow) * 1.5 * risk_mult
		alerts.append("Banda llena en planta")
	if state.count_sick_slots() > 0:
		alerts.append("Lote enfermo en planta! Tocalo")

	var opex_plant: float = SimConfig.PLANT_TURBO_OPEX if state.plant_turbo else SimConfig.PLANT_NORMAL_OPEX
	if state.plant_turbo:
		state.sanitary_risk += 1.6 * risk_mult

	# --- 3. RESTAURANTE: Empleados + Fila + Ventas ---
	var staff_cap: int = 0
	var hired_count: int = 0
	for w in state.workers:
		if bool(w["hired"]):
			hired_count += 1
			var energy: float = maxf(0.0, float(w["energy"]) - _rng.randf_range(7.0, 12.0))
			w["energy"] = energy
			if energy < 32.0:
				w["slacking"] = true
			staff_cap += SimConfig.WORKER_SLACK_CAPACITY if bool(w["slacking"]) else SimConfig.WORKER_ACTIVE_CAPACITY

	if state.count_slacking_workers() > 0:
		alerts.append("Empleado distraido en local! Tocalo")

	var price_ratio: float = state.menu_price / SimConfig.REFERENCE_PRICE
	var price_factor: float = clampf(1.0 / pow(price_ratio, 1.35), 0.3, 1.75)
	var base_dem: float = SimConfig.BASE_DEMAND + (SimConfig.MARKETING_DEMAND_BONUS if state.marketing_active else 0.0)
	var demand: int = int(roundf(base_dem * maxf(0.2, state.reputation / 100.0) * price_factor * demand_mult))
	var available: int = int(floorf(state.processed_units))
	var sales: int = mini(demand, mini(staff_cap, available))
	var unserved: int = maxi(0, demand - sales)

	state.processed_units = maxf(0.0, state.processed_units - float(sales))
	state.queue_count = clampi(int(roundf(float(demand) / 6.0)) + mini(5, int(ceilf(float(unserved) / 3.0))), 1, 10)

	var sat_delta: float = 1.5
	if unserved > 0:
		sat_delta -= minf(9.0, float(unserved) * 0.45)
		if available < demand and available < staff_cap:
			alerts.append("Faltan hamburguesas en local")
		else:
			alerts.append("Fila enojada en local")
	if state.menu_price > SimConfig.REFERENCE_PRICE:
		sat_delta -= (state.menu_price - SimConfig.REFERENCE_PRICE) * 1.2
	elif state.menu_price < SimConfig.REFERENCE_PRICE:
		sat_delta += (SimConfig.REFERENCE_PRICE - state.menu_price) * 0.8

	state.satisfaction = clampf(state.satisfaction + sat_delta, 0.0, 100.0)
	var revenue: float = float(sales) * state.menu_price
	var opex_local: float = float(hired_count) * SimConfig.WORKER_DAILY_OPEX

	# --- 4. CORPORATIVO, FINANZAS Y PRESION ---
	var opex_corp: float = SimConfig.MARKETING_DAILY_OPEX if state.marketing_active else 0.0
	var total_opex: float = (opex_farm + opex_plant + opex_local + opex_corp) * opex_mult
	var net_income: float = revenue - total_opex
	state.money += net_income

	var rep_drift: float = (state.satisfaction - state.reputation) * 0.14
	if state.sanitary_risk > 55.0:
		rep_drift -= (state.sanitary_risk - 55.0) * 0.14
	state.reputation = clampf(state.reputation + rep_drift, 0.0, 100.0)

	state.sanitary_risk = clampf(state.sanitary_risk, 0.0, SimConfig.MAX_SANITARY_RISK)
	var heat_delta: float = maxf(0.0, (state.sanitary_risk - 18.0) * 0.28)
	state.inspection_heat = clampf(state.inspection_heat + heat_delta, 0.0, 100.0)

	state.last_demand = demand
	state.last_sales = sales
	state.last_unserved = unserved
	state.last_revenue = revenue
	state.last_opex = total_opex
	state.last_net = net_income

	var sign_str: String = "+" if net_income >= 0.0 else "-"
	var base_msg: String = "Dia %d: %d/%d vendidos | Neto %s$%d" % [
		state.day, sales, demand, sign_str, int(absf(net_income))
	]
	state.last_log = base_msg if alerts.is_empty() else ("%s | ! %s" % [base_msg, alerts[0]])

	if _check_end_conditions():
		set_speed(0)
		state_changed.emit(state)
		tick_completed.emit(state.day, state)
		game_ended.emit(state.is_victory, state.end_reason)
		return

	state.day += 1

	var next_dilemma: DilemmaData = null
	if SimConfig.ENABLE_DILEMMAS:
		next_dilemma = _dilemma_manager.evaluate_tick(state)

	if next_dilemma != null:
		_trigger_dilemma(next_dilemma)
	elif state.inspection_heat >= 100.0:
		var fine: float = SimConfig.INSPECTION_FINE_BASE + state.sanitary_risk * 4.0
		state.money -= fine
		state.reputation = maxf(0.0, state.reputation - SimConfig.INSPECTION_REP_PENALTY)
		state.sanitary_risk = maxf(15.0, state.sanitary_risk - 22.0)
		state.inspection_heat = 20.0
		state.last_log = "INSPECCION: Multa -$%d y golpe reputacional." % int(fine)

	state_changed.emit(state)
	tick_completed.emit(state.day, state)


func _trigger_dilemma(dilemma: DilemmaData) -> void:
	active_dilemma = dilemma
	_speed_before_dilemma = speed_multiplier if speed_multiplier > 0 else 1
	_tick_timer.stop()
	state.last_log = "DILEMA: %s (%s) espera tu decision." % [dilemma.title, dilemma.advisor_name]
	dilemma_triggered.emit(dilemma)


func _check_end_conditions() -> bool:
	var limit: float = current_mission.bankruptcy_limit if current_mission != null else SimConfig.BANKRUPTCY_LIMIT
	var target_money: float = current_mission.target_money if current_mission != null else SimConfig.VICTORY_MONEY
	var target_rep: float = current_mission.target_min_reputation if current_mission != null else SimConfig.VICTORY_MIN_REPUTATION
	var max_days: int = current_mission.max_days if current_mission != null else SimConfig.VICTORY_DAYS
	var win_mode: String = current_mission.win_mode if current_mission != null else "reach_money_before_deadline"

	if state.money < limit:
		state.is_game_over = true
		state.is_victory = false
		state.end_reason = "Quiebra financiera: superaste el limite de deuda ($%d)." % int(limit)
		return true

	if state.reputation <= 0.0:
		state.is_game_over = true
		state.is_victory = false
		state.end_reason = "Boicot total: la reputacion de BurgerCorp cayo a 0%."
		return true

	if state.sanitary_risk >= SimConfig.MAX_SANITARY_RISK:
		state.is_game_over = true
		state.is_victory = false
		state.end_reason = "Clausura sanitaria inmediata: el riesgo alcanzo 100%."
		return true

	if win_mode == "survive_days":
		if state.day >= max_days:
			state.is_game_over = true
			state.is_victory = state.reputation >= target_rep
			state.end_reason = "Mision completada en %d dias!" % max_days if state.is_victory else "Plazo vencido sin reputacion suficiente."
			return true
	else:
		if state.money >= target_money and state.reputation >= target_rep:
			state.is_game_over = true
			state.is_victory = true
			state.end_reason = "Mision cumplida en %d dias: alcanzaste $%d con %.0f%% de reputacion." % [
				state.day, int(state.money), state.reputation
			]
			return true

		if state.day >= max_days:
			state.is_game_over = true
			state.is_victory = false
			state.end_reason = "Plazo vencido (Dia %d): faltaron $%d o %.0f%% de reputacion." % [
				max_days, int(target_money), target_rep
			]
			return true

	return false
