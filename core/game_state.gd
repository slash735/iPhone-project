class_name GameState
extends Resource
## Estado completo de BurgerCorp v1.5 (desacoplado de las escenas visuales).

# --- Contexto de Mision activa ---
@export var mission_id: String = ""
@export var mission_title: String = ""
@export var mission_briefing: String = ""
@export var mission_goal_text: String = ""
@export var max_days: int = SimConfig.VICTORY_DAYS

# --- Globales ---
@export var day: int = 1
@export var money: float = SimConfig.START_MONEY
@export var reputation: float = SimConfig.START_REPUTATION
@export var sanitary_risk: float = SimConfig.START_SANITARY_RISK

# --- 1. Granja (6 parcelas visuales) ---
# Cada parcela: { "type": "forest"|"empty"|"crop"|"pasture"|"dead", "fertility": float }
var farm_plots: Array = []
@export var feed_stock: float = SimConfig.START_FEED
@export var use_additives: bool = false
@export var soil_health: float = 85.0

# --- 2. Planta (4 lotes en banda transportadora) ---
# Cada lote: { "state": "empty"|"healthy"|"sick" }
var plant_slots: Array = []
@export var processed_units: float = SimConfig.START_PROCESSED
@export var plant_turbo: bool = false

# --- 3. Restaurante (3 empleados + fila visual) ---
# Cada puesto: { "hired": bool, "energy": float, "slacking": bool }
var workers: Array = []
@export var menu_price: float = SimConfig.START_MENU_PRICE
@export var satisfaction: float = SimConfig.START_SATISFACTION
@export var queue_count: int = 2

# --- 4. Corporativo / Oficina ---
@export var marketing_active: bool = false
@export var inspection_heat: float = 0.0

# --- Resumen del ultimo tick ---
var last_demand: int = 0
var last_sales: int = 0
var last_unserved: int = 0
var last_revenue: float = 0.0
var last_opex: float = 0.0
var last_net: float = 0.0
var last_log: String = ""
var dilemmas_resolved: int = 0

# --- Estado de partida ---
var is_game_over: bool = false
var is_victory: bool = false
var end_reason: String = ""


func reset() -> void:
	mission_id = "sandbox"
	mission_title = "Modo Libre"
	mission_briefing = ""
	mission_goal_text = "Meta: $%d y Rep >= %.0f%%" % [
		int(SimConfig.VICTORY_MONEY), SimConfig.VICTORY_MIN_REPUTATION
	]
	max_days = SimConfig.VICTORY_DAYS

	day = 1
	money = SimConfig.START_MONEY
	reputation = SimConfig.START_REPUTATION
	sanitary_risk = SimConfig.START_SANITARY_RISK

	farm_plots = [
		{"type": "crop", "fertility": 90.0},
		{"type": "crop", "fertility": 90.0},
		{"type": "pasture", "fertility": 85.0},
		{"type": "pasture", "fertility": 85.0},
		{"type": "empty", "fertility": 90.0},
		{"type": "forest", "fertility": 100.0},
	]
	feed_stock = SimConfig.START_FEED
	use_additives = false
	recompute_soil_health()

	plant_slots = [
		{"state": "healthy"},
		{"state": "empty"},
		{"state": "empty"},
		{"state": "empty"},
	]
	processed_units = SimConfig.START_PROCESSED
	plant_turbo = false

	workers = [
		{"hired": true, "energy": 92.0, "slacking": false},
		{"hired": true, "energy": 84.0, "slacking": false},
		{"hired": false, "energy": 100.0, "slacking": false},
	]
	menu_price = SimConfig.START_MENU_PRICE
	satisfaction = SimConfig.START_SATISFACTION
	queue_count = 2

	marketing_active = false
	inspection_heat = 0.0

	last_demand = 0
	last_sales = 0
	last_unserved = 0
	last_revenue = 0.0
	last_opex = 0.0
	last_net = 0.0
	dilemmas_resolved = 0
	last_log = "Dia 1: Toca parcelas, lotes y empleados para operar BurgerCorp."

	is_game_over = false
	is_victory = false
	end_reason = ""


func apply_mission(mission: MissionConfig) -> void:
	reset()
	if mission == null:
		return

	mission_id = mission.mission_id
	mission_title = mission.title
	mission_briefing = mission.briefing
	mission_goal_text = mission.get_goal_summary()
	max_days = mission.max_days

	money = mission.start_money
	reputation = mission.start_reputation
	sanitary_risk = mission.start_sanitary_risk
	feed_stock = mission.start_feed
	processed_units = mission.start_processed
	menu_price = mission.start_menu_price
	satisfaction = mission.start_satisfaction
	last_log = "%s - %s" % [mission.title, mission.briefing]


func recompute_soil_health() -> void:
	if farm_plots.is_empty():
		soil_health = 100.0
		return
	var total: float = 0.0
	for p in farm_plots:
		total += float(p["fertility"])
	soil_health = total / float(farm_plots.size())


func count_sick_slots() -> int:
	var c: int = 0
	for s in plant_slots:
		if str(s["state"]) == "sick":
			c += 1
	return c


func count_slacking_workers() -> int:
	var c: int = 0
	for w in workers:
		if bool(w["hired"]) and bool(w["slacking"]):
			c += 1
	return c
