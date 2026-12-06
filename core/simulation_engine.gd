extends Node
## Autoload principal de simulacion de BurgerCorp (v1.2).
## Soporta carga de Misiones por datos, dilemas de asesores y senales para
## UI y AchievementManager sin acoplarse a nodos visuales.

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
var _current_mission_path: String = SimConfig.DEFAULT_MISSION_PATH
var _speed_before_dilemma: int = 1


func _ready() -> void:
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
	var log_msg: String = _dilemma_manager.apply_choice(resolved, choice_index, state)
	active_dilemma = null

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


# ==============================================================================
# ACCIONES DEL JUGADOR (Comandos invocados desde la UI)
# ==============================================================================

func _can_act() -> bool:
	return (not state.is_game_over) and (active_dilemma == null)


func buy_cattle() -> bool:
	if not _can_act():
		return false
	if state.cattle_count >= SimConfig.MAX_CATTLE:
		return false
	if state.money < SimConfig.CATTLE_BUY_COST:
		return false
	state.money -= SimConfig.CATTLE_BUY_COST
	state.cattle_count += 1
	state.last_log = "Granja: +1 cabeza de ganado (-$%d)." % int(SimConfig.CATTLE_BUY_COST)
	player_action.emit("buy_cattle", {"cattle_count": state.cattle_count})
	state_changed.emit(state)
	return true


func sell_cattle() -> bool:
	if not _can_act():
		return false
	if state.cattle_count <= SimConfig.MIN_CATTLE:
		return false
	state.cattle_count -= 1
	state.money += SimConfig.CATTLE_SELL_VALUE
	state.last_log = "Granja: -1 cabeza vendida (+$%d)." % int(SimConfig.CATTLE_SELL_VALUE)
	player_action.emit("sell_cattle", {"cattle_count": state.cattle_count})
	state_changed.emit(state)
	return true


func buy_feed() -> bool:
	if not _can_act():
		return false
	if state.money < SimConfig.FEED_PACK_COST:
		return false
	state.money -= SimConfig.FEED_PACK_COST
	state.feed_stock += SimConfig.FEED_PACK_AMOUNT
	state.last_log = "Granja: +%d alimento comprado (-$%d)." % [
		int(SimConfig.FEED_PACK_AMOUNT), int(SimConfig.FEED_PACK_COST)
	]
	player_action.emit("buy_feed", {"feed_stock": state.feed_stock})
	state_changed.emit(state)
	return true


func set_growth_intensity(level: int) -> void:
	if not _can_act():
		return
	state.growth_intensity = clampi(level, 1, 3)
	player_action.emit("set_growth_intensity", {"level": state.growth_intensity})
	state_changed.emit(state)


func set_line_speed(level: int) -> void:
	if not _can_act():
		return
	state.line_speed = clampi(level, 1, 3)
	player_action.emit("set_line_speed", {"level": state.line_speed})
	state_changed.emit(state)


func set_qc_level(level: int) -> void:
	if not _can_act():
		return
	state.qc_level = clampi(level, 0, 2)
	player_action.emit("set_qc_level", {"level": state.qc_level})
	state_changed.emit(state)


func adjust_menu_price(delta: float) -> void:
	if not _can_act():
		return
	state.menu_price = snappedf(
		clampf(state.menu_price + delta, SimConfig.MIN_MENU_PRICE, SimConfig.MAX_MENU_PRICE),
		0.1
	)
	player_action.emit("adjust_menu_price", {"menu_price": state.menu_price})
	state_changed.emit(state)


func set_staff_level(level: int) -> void:
	if not _can_act():
		return
	state.staff_level = clampi(level, 1, 4)
	player_action.emit("set_staff_level", {"level": state.staff_level})
	state_changed.emit(state)


func set_marketing_level(level: int) -> void:
	if not _can_act():
		return
	state.marketing_level = clampi(level, 0, 3)
	player_action.emit("set_marketing_level", {"level": state.marketing_level})
	state_changed.emit(state)


func set_pr_level(level: int) -> void:
	if not _can_act():
		return
	state.pr_level = clampi(level, 0, 3)
	player_action.emit("set_pr_level", {"level": state.pr_level})
	state_changed.emit(state)


func run_sanitary_audit() -> bool:
	if not _can_act():
		return false
	if state.money < SimConfig.SANITARY_AUDIT_COST:
		return false
	state.money -= SimConfig.SANITARY_AUDIT_COST
	state.sanitary_risk = maxf(0.0, state.sanitary_risk - SimConfig.SANITARY_AUDIT_REDUCTION)
	state.inspection_heat = maxf(0.0, state.inspection_heat - 25.0)
	state.last_log = "Corporativo: Auditoria sanitaria ejecutada (-$%d, -%.0f riesgo)." % [
		int(SimConfig.SANITARY_AUDIT_COST), SimConfig.SANITARY_AUDIT_REDUCTION
	]
	player_action.emit("run_sanitary_audit", {"sanitary_risk": state.sanitary_risk})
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

	# --- 1. GRANJA: Alimento -> Ganado -> Materia Prima ---
	var growth_idx: int = state.growth_intensity - 1
	var feed_prod: float = SimConfig.BASE_FEED_PRODUCTION * (state.soil_health / 100.0)
	state.feed_stock += feed_prod

	var feed_needed: float = float(state.cattle_count) * SimConfig.FEED_PER_CATTLE
	var feed_ratio: float = 1.0
	if feed_needed > 0.0:
		if state.feed_stock >= feed_needed:
			state.feed_stock -= feed_needed
		else:
			feed_ratio = clampf(state.feed_stock / feed_needed, 0.2, 1.0)
			state.feed_stock = 0.0
			state.sanitary_risk += 2.5 * risk_mult
			alerts.append("Falta alimento en granja")

	var raw_out: float = (
		float(state.cattle_count)
		* SimConfig.BASE_MEAT_YIELD_PER_CATTLE
		* SimConfig.GROWTH_MULTIPLIERS[growth_idx]
		* feed_ratio
	)
	state.raw_meat_stock += raw_out

	var raw_soil_delta: float = SimConfig.GROWTH_SOIL_DELTA[growth_idx]
	if raw_soil_delta < 0.0:
		raw_soil_delta *= soil_mult
	state.soil_health = clampf(state.soil_health + raw_soil_delta, 5.0, 100.0)
	state.sanitary_risk += SimConfig.GROWTH_RISK_DELTA[growth_idx] * risk_mult
	if state.soil_health < 35.0:
		alerts.append("Suelo degradado")

	var opex_farm: float = (
		SimConfig.GROWTH_OPEX[growth_idx]
		+ float(state.cattle_count) * SimConfig.CATTLE_DAILY_UPKEEP
	)

	# --- 2. PLANTA: Materia Prima -> Producto Listo ---
	var speed_idx: int = state.line_speed - 1
	var qc_idx: int = state.qc_level
	var plant_cap: float = SimConfig.PLANT_CAPACITIES[speed_idx]
	var raw_consumed: float = minf(state.raw_meat_stock, plant_cap)
	state.raw_meat_stock -= raw_consumed

	var waste_rate: float = SimConfig.PLANT_WASTE_RATE[speed_idx]
	var processed_out: float = raw_consumed * (1.0 - waste_rate)
	state.processed_units += processed_out

	if state.raw_meat_stock > SimConfig.RAW_SAFE_BUFFER:
		var excess_raw: float = state.raw_meat_stock - SimConfig.RAW_SAFE_BUFFER
		var spoiled_raw: float = excess_raw * SimConfig.RAW_SPOILAGE_RATE
		state.raw_meat_stock -= spoiled_raw
		state.sanitary_risk += minf(3.0, spoiled_raw * 0.15) * risk_mult
		alerts.append("Cuello de botella en planta")

	var plant_risk_delta: float = maxf(
		-1.5,
		(SimConfig.PLANT_SPEED_RISK[speed_idx] * risk_mult) - SimConfig.QC_RISK_MITIGATION[qc_idx]
	)
	state.sanitary_risk += plant_risk_delta
	var opex_plant: float = SimConfig.PLANT_SPEED_OPEX[speed_idx] + SimConfig.QC_OPEX[qc_idx]

	# --- 3. RESTAURANTE: Demanda + Personal + Stock -> Ventas ---
	var mkt_idx: int = state.marketing_level
	var staff_idx: int = state.staff_level - 1
	var price_ratio: float = state.menu_price / SimConfig.REFERENCE_PRICE
	var price_factor: float = clampf(1.0 / pow(price_ratio, 1.35), 0.25, 1.8)

	var raw_demand: float = (
		(SimConfig.BASE_DEMAND + SimConfig.MARKETING_DEMAND_BONUS[mkt_idx])
		* maxf(0.15, state.reputation / 100.0)
		* price_factor
		* demand_mult
	)
	var demand: int = int(roundf(raw_demand))
	var staff_cap: int = int(SimConfig.STAFF_CAPACITIES[staff_idx])
	var available_units: int = int(floorf(state.processed_units))
	var sales: int = mini(demand, mini(staff_cap, available_units))
	var unserved: int = maxi(0, demand - sales)

	state.processed_units = maxf(0.0, state.processed_units - float(sales))

	if state.processed_units > SimConfig.PROCESSED_SAFE_BUFFER:
		var excess_proc: float = state.processed_units - SimConfig.PROCESSED_SAFE_BUFFER
		state.processed_units -= excess_proc * SimConfig.PROCESSED_SPOILAGE_RATE

	var sat_delta: float = 1.0
	if unserved > 0:
		sat_delta -= minf(8.0, float(unserved) * 0.35)
		if available_units < demand and available_units < staff_cap:
			alerts.append("Sin stock en restaurante")
		else:
			alerts.append("Filas largas en restaurante")
	if state.menu_price > SimConfig.REFERENCE_PRICE:
		sat_delta -= (state.menu_price - SimConfig.REFERENCE_PRICE) * 1.1
	elif state.menu_price < SimConfig.REFERENCE_PRICE:
		sat_delta += (SimConfig.REFERENCE_PRICE - state.menu_price) * 0.7

	state.satisfaction = clampf(state.satisfaction + sat_delta, 0.0, 100.0)
	var revenue: float = float(sales) * state.menu_price
	var opex_restaurant: float = SimConfig.STAFF_OPEX[staff_idx]

	# --- 4. CORPORATIVO, FINANZAS Y PRESION SANITARIA ---
	var pr_idx: int = state.pr_level
	var opex_corp: float = SimConfig.MARKETING_OPEX[mkt_idx] + SimConfig.PR_OPEX[pr_idx]
	var total_opex: float = (opex_farm + opex_plant + opex_restaurant + opex_corp) * opex_mult
	var net_income: float = revenue - total_opex
	state.money += net_income

	var rep_drift: float = (state.satisfaction - state.reputation) * 0.12
	rep_drift += SimConfig.PR_REP_BONUS[pr_idx]
	if state.sanitary_risk > 55.0:
		rep_drift -= (state.sanitary_risk - 55.0) * 0.12
	state.reputation = clampf(state.reputation + rep_drift, 0.0, 100.0)

	state.sanitary_risk = clampf(state.sanitary_risk, 0.0, SimConfig.MAX_SANITARY_RISK)
	var heat_delta: float = maxf(0.0, (state.sanitary_risk - 20.0) * 0.25) - SimConfig.PR_HEAT_REDUCTION[pr_idx]
	state.inspection_heat = clampf(state.inspection_heat + heat_delta, 0.0, 100.0)

	# Guardar resumen del dia
	state.last_feed_prod = feed_prod
	state.last_raw_out = raw_out
	state.last_processed_out = processed_out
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
	if alerts.is_empty():
		state.last_log = base_msg
	else:
		state.last_log = "%s | ! %s" % [base_msg, alerts[0]]

	# Evaluar condiciones de fin antes de disparar dilemas o avanzar dia
	if _check_end_conditions():
		set_speed(0)
		state_changed.emit(state)
		tick_completed.emit(state.day, state)
		game_ended.emit(state.is_victory, state.end_reason)
		return

	state.day += 1

	# Evaluar si corresponde disparar un dilema de asesor/inspeccion
	var next_dilemma: DilemmaData = _dilemma_manager.evaluate_tick(state)
	if next_dilemma != null:
		_trigger_dilemma(next_dilemma)
	elif state.inspection_heat >= 100.0:
		# Fallback si una mision no define dilema de inspeccion propio
		var fine: float = SimConfig.INSPECTION_FINE_BASE + state.sanitary_risk * 5.0
		state.money -= fine
		state.reputation = maxf(0.0, state.reputation - SimConfig.INSPECTION_REP_PENALTY)
		state.sanitary_risk = maxf(15.0, state.sanitary_risk - 22.0)
		state.inspection_heat = 20.0
		state.last_log = "INSPECCION: Multa -$%d y golpe a reputacion." % int(fine)

	state_changed.emit(state)
	tick_completed.emit(state.day, state)


func _trigger_dilemma(dilemma: DilemmaData) -> void:
	active_dilemma = dilemma
	_speed_before_dilemma = speed_multiplier if speed_multiplier > 0 else 1
	_tick_timer.stop()
	state.last_log = "DILEMA: %s (%s) solicita tu decision." % [dilemma.title, dilemma.advisor_name]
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
			if state.reputation >= target_rep:
				state.is_victory = true
				state.end_reason = "Mision completada: sobreviviste %d dias con $%d y %.0f%% de reputacion." % [
					max_days, int(state.money), state.reputation
				]
			else:
				state.is_victory = false
				state.end_reason = "Plazo vencido: terminaste con %.0f%% de reputacion (minimo %.0f%%)." % [
					state.reputation, target_rep
				]
			return true
	else:
		# Modo Tropico por meta antes de la fecha limite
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
			state.end_reason = "Despedido por la junta: llego el Dia %d sin alcanzar $%d y %.0f%% de reputacion." % [
				max_days, int(target_money), target_rep
			]
			return true

	return false
