class_name GameState
extends Resource
## Estado completo y serializable de la simulacion (desacoplado de la UI).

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

# --- 1. Granja ---
@export var feed_stock: float = SimConfig.START_FEED
@export var cattle_count: int = SimConfig.START_CATTLE
@export var soil_health: float = SimConfig.START_SOIL_HEALTH
@export var growth_intensity: int = SimConfig.START_GROWTH_INTENSITY

# --- 2. Planta de Procesamiento ---
@export var raw_meat_stock: float = SimConfig.START_RAW_MEAT
@export var processed_units: float = SimConfig.START_PROCESSED
@export var line_speed: int = SimConfig.START_LINE_SPEED
@export var qc_level: int = SimConfig.START_QC_LEVEL

# --- 3. Restaurante ---
@export var menu_price: float = SimConfig.START_MENU_PRICE
@export var staff_level: int = SimConfig.START_STAFF_LEVEL
@export var satisfaction: float = SimConfig.START_SATISFACTION

# --- 4. Corporativo / PR ---
@export var marketing_level: int = SimConfig.START_MARKETING_LEVEL
@export var pr_level: int = SimConfig.START_PR_LEVEL
@export var inspection_heat: float = 0.0

# --- Resumen del ultimo tick (solo lectura para UI) ---
var last_feed_prod: float = 0.0
var last_raw_out: float = 0.0
var last_processed_out: float = 0.0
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

	feed_stock = SimConfig.START_FEED
	cattle_count = SimConfig.START_CATTLE
	soil_health = SimConfig.START_SOIL_HEALTH
	growth_intensity = SimConfig.START_GROWTH_INTENSITY

	raw_meat_stock = SimConfig.START_RAW_MEAT
	processed_units = SimConfig.START_PROCESSED
	line_speed = SimConfig.START_LINE_SPEED
	qc_level = SimConfig.START_QC_LEVEL

	menu_price = SimConfig.START_MENU_PRICE
	staff_level = SimConfig.START_STAFF_LEVEL
	satisfaction = SimConfig.START_SATISFACTION

	marketing_level = SimConfig.START_MARKETING_LEVEL
	pr_level = SimConfig.START_PR_LEVEL
	inspection_heat = 0.0

	last_feed_prod = 0.0
	last_raw_out = 0.0
	last_processed_out = 0.0
	last_demand = 0
	last_sales = 0
	last_unserved = 0
	last_revenue = 0.0
	last_opex = 0.0
	last_net = 0.0
	dilemmas_resolved = 0
	last_log = "Dia 1: Operaciones iniciadas."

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
	cattle_count = mission.start_cattle
	soil_health = mission.start_soil_health
	raw_meat_stock = mission.start_raw_meat
	processed_units = mission.start_processed
	menu_price = mission.start_menu_price
	satisfaction = mission.start_satisfaction
	last_log = "%s - %s" % [mission.title, mission.briefing]
