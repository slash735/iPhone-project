class_name SimConfig
extends RefCounted
## Constantes centralizadas de balance y parametros de BurgerCorp (v1.9).

const APP_NAME: String = "BurgerCorp"
const APP_VERSION: String = "1.9"
const DEFAULT_MISSION_PATH: String = "res://data/missions/mission_01.json"

# --- Feature flags ---
const ENABLE_DILEMMAS: bool = false

# --- Reloj ---
const BASE_TICK_SECONDS: float = 2.0

# --- Personajes 2D (Movimiento y Escala Normalizada) ---
const CHAR_DEFAULT_SPEED: float = 78.0
const CHAR_CUSTOMER_SPEED: float = 62.0
const CHAR_TARGET_HEIGHT: float = 68.0

# --- Valores iniciales ---
const START_MONEY: float = 2500.0
const START_REPUTATION: float = 65.0
const START_SANITARY_RISK: float = 10.0
const START_FEED: float = 60.0
const START_PROCESSED: float = 28.0
const START_MENU_PRICE: float = 6.5
const START_SATISFACTION: float = 72.0

# --- Condiciones de fin de partida ---
const BANKRUPTCY_LIMIT: float = -500.0
const MAX_SANITARY_RISK: float = 100.0
const VICTORY_MONEY: float = 5500.0
const VICTORY_MIN_REPUTATION: float = 55.0
const VICTORY_DAYS: int = 30

# --- 1. Granja (Tablero 3x2 de 6 parcelas) ---
const FARM_PLOT_COUNT: int = 6
const PLOT_CLEAR_FOREST_COST: float = 80.0
const PLOT_CLEAR_FOREST_REP_HIT: float = 4.0
const PLOT_PLANT_CROP_COST: float = 60.0
const PLOT_BUILD_PASTURE_COST: float = 150.0
const PLOT_RECOVER_DEAD_COST: float = 90.0
const FARM_SEND_PLANT_COST: float = 25.0
const PLOT_DAILY_OPEX: float = 12.0
const ADDITIVES_DAILY_OPEX: float = 55.0
const CROP_FEED_YIELD: float = 15.0
const PASTURE_FEED_NEED: float = 10.0
const FEED_PACK_AMOUNT: float = 45.0
const FEED_PACK_COST: float = 85.0

# --- 2. Planta (4 lotes en banda transportadora) ---
const PLANT_SLOT_COUNT: int = 4
const PLANT_NORMAL_OPEX: float = 35.0
const PLANT_TURBO_OPEX: float = 80.0
const HEALTHY_BATCH_BURGERS: float = 16.0
const MIXED_SICK_BURGERS: float = 12.0
const DISCARD_SICK_COST: float = 40.0
const DISCARD_SICK_RISK_RELIEF: float = 5.0
const MIX_SICK_RISK_PENALTY: float = 12.0
const PLANT_QC_CLEAN_COST: float = 180.0
const PLANT_QC_RISK_RELIEF: float = 16.0

# --- 3. Restaurante (3 puestos de empleados + fila) ---
const WORKER_COUNT: int = 3
const WORKER_HIRE_COST: float = 120.0
const WORKER_DAILY_OPEX: float = 25.0
const WORKER_BONUS_COST: float = 35.0
const RESTAURANT_MOTIVATE_COST: float = 60.0
const RESTAURANT_CLEAN_COST: float = 90.0
const RESTAURANT_CLEAN_SAT_GAIN: float = 10.0
const RESTAURANT_CLEAN_RISK_RELIEF: float = 6.0
const WORKER_ACTIVE_CAPACITY: int = 16
const WORKER_SLACK_CAPACITY: int = 5
const BASE_DEMAND: float = 42.0
const MARKETING_DEMAND_BONUS: float = 22.0
const REFERENCE_PRICE: float = 6.5
const MIN_MENU_PRICE: float = 4.0
const MAX_MENU_PRICE: float = 11.0
const PRICE_STEP: float = 0.5

# --- 4. Corporativo / Oficina (acciones directas) ---
const MARKETING_DAILY_OPEX: float = 60.0
const SANITARY_AUDIT_COST: float = 260.0
const SANITARY_AUDIT_RISK_RELIEF: float = 20.0
const LOBBY_BRIBE_COST: float = 220.0
const LOBBY_HEAT_RELIEF: float = 45.0
const LOBBY_REP_HIT: float = 4.0
const GREENWASH_COST: float = 240.0
const GREENWASH_REP_GAIN: float = 14.0

const INSPECTION_FINE_BASE: float = 600.0
const INSPECTION_REP_PENALTY: float = 12.0
