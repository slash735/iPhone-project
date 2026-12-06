class_name MissionConfig
extends Resource
## Definicion basada en datos de una Mision/Escenario (estructura tipo Tropico).
## Puede cargarse desde JSON o crearse como Resource (.tres) para campanas.

@export var mission_id: String = "m01_default"
@export var chapter_number: int = 1
@export var title: String = "Mision 1: Primer Bocado"
@export var briefing: String = "Demuestra a la junta directiva que BurgerCorp puede generar ganancias sin ser clausurada."

# --- Estado inicial especifico de la mision ---
@export var start_money: float = SimConfig.START_MONEY
@export var start_reputation: float = SimConfig.START_REPUTATION
@export var start_sanitary_risk: float = SimConfig.START_SANITARY_RISK
@export var start_feed: float = SimConfig.START_FEED
@export var start_cattle: int = SimConfig.START_CATTLE
@export var start_soil_health: float = SimConfig.START_SOIL_HEALTH
@export var start_raw_meat: float = SimConfig.START_RAW_MEAT
@export var start_processed: float = SimConfig.START_PROCESSED
@export var start_menu_price: float = SimConfig.START_MENU_PRICE
@export var start_satisfaction: float = SimConfig.START_SATISFACTION

# --- Modificadores de dificultad ---
@export var opex_multiplier: float = 1.0
@export var demand_multiplier: float = 1.0
@export var risk_multiplier: float = 1.0
@export var soil_degradation_multiplier: float = 1.0

# --- Reglas de victoria y derrota ---
# win_mode: "reach_money_before_deadline" o "survive_days"
@export var win_mode: String = "reach_money_before_deadline"
@export var target_money: float = 6000.0
@export var target_min_reputation: float = 55.0
@export var max_days: int = 30
@export var bankruptcy_limit: float = SimConfig.BANKRUPTCY_LIMIT

# --- Dilemas/Eventos propios de la mision ---
var dilemmas: Array[DilemmaData] = []


func get_goal_summary() -> String:
	if win_mode == "survive_days":
		return "Meta: Sobrevive %d dias (Rep >= %.0f%%)" % [max_days, target_min_reputation]
	return "Meta: $%d y Rep >= %.0f%% antes del Dia %d" % [
		int(target_money), target_min_reputation, max_days
	]


static func from_json(path: String) -> MissionConfig:
	var cfg := MissionConfig.new()
	if not FileAccess.file_exists(path):
		push_error("MissionConfig: No se encontro el archivo %s" % path)
		return cfg

	var raw_text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("MissionConfig: JSON invalido en %s" % path)
		return cfg

	var data: Dictionary = parsed
	cfg.mission_id = str(data.get("mission_id", cfg.mission_id))
	cfg.chapter_number = int(data.get("chapter_number", cfg.chapter_number))
	cfg.title = str(data.get("title", cfg.title))
	cfg.briefing = str(data.get("briefing", cfg.briefing))

	var initial: Dictionary = data.get("initial_state", {})
	cfg.start_money = float(initial.get("money", cfg.start_money))
	cfg.start_reputation = float(initial.get("reputation", cfg.start_reputation))
	cfg.start_sanitary_risk = float(initial.get("sanitary_risk", cfg.start_sanitary_risk))
	cfg.start_feed = float(initial.get("feed_stock", cfg.start_feed))
	cfg.start_cattle = int(initial.get("cattle_count", cfg.start_cattle))
	cfg.start_soil_health = float(initial.get("soil_health", cfg.start_soil_health))
	cfg.start_raw_meat = float(initial.get("raw_meat_stock", cfg.start_raw_meat))
	cfg.start_processed = float(initial.get("processed_units", cfg.start_processed))
	cfg.start_menu_price = float(initial.get("menu_price", cfg.start_menu_price))
	cfg.start_satisfaction = float(initial.get("satisfaction", cfg.start_satisfaction))

	var mods: Dictionary = data.get("modifiers", {})
	cfg.opex_multiplier = float(mods.get("opex_multiplier", cfg.opex_multiplier))
	cfg.demand_multiplier = float(mods.get("demand_multiplier", cfg.demand_multiplier))
	cfg.risk_multiplier = float(mods.get("risk_multiplier", cfg.risk_multiplier))
	cfg.soil_degradation_multiplier = float(
		mods.get("soil_degradation_multiplier", cfg.soil_degradation_multiplier)
	)

	var rules: Dictionary = data.get("rules", {})
	cfg.win_mode = str(rules.get("win_mode", cfg.win_mode))
	cfg.target_money = float(rules.get("target_money", cfg.target_money))
	cfg.target_min_reputation = float(rules.get("target_min_reputation", cfg.target_min_reputation))
	cfg.max_days = int(rules.get("max_days", cfg.max_days))
	cfg.bankruptcy_limit = float(rules.get("bankruptcy_limit", cfg.bankruptcy_limit))

	var raw_dilemmas: Array = data.get("dilemmas", [])
	for item in raw_dilemmas:
		if typeof(item) == TYPE_DICTIONARY:
			cfg.dilemmas.append(DilemmaData.from_dict(item))

	return cfg
