class_name SimConfig
extends RefCounted
## Constantes centralizadas de balance y parametros del MVP (v1.3).

const APP_NAME: String = "BurgerCorp"
const APP_VERSION: String = "1.3"
const DEFAULT_MISSION_PATH: String = "res://data/missions/mission_01.json"

# --- Reloj ---
const BASE_TICK_SECONDS: float = 2.0

# --- Valores iniciales ---
const START_MONEY: float = 2500.0
const START_REPUTATION: float = 65.0
const START_SANITARY_RISK: float = 10.0
const START_FEED: float = 80.0
const START_CATTLE: int = 12
const START_SOIL_HEALTH: float = 85.0
const START_RAW_MEAT: float = 30.0
const START_PROCESSED: float = 35.0
const START_MENU_PRICE: float = 6.5
const START_SATISFACTION: float = 70.0
const START_GROWTH_INTENSITY: int = 1
const START_LINE_SPEED: int = 1
const START_QC_LEVEL: int = 0
const START_STAFF_LEVEL: int = 2
const START_MARKETING_LEVEL: int = 0
const START_PR_LEVEL: int = 0

# --- Condiciones de fin de partida ---
const BANKRUPTCY_LIMIT: float = -500.0
const MAX_SANITARY_RISK: float = 100.0
const VICTORY_MONEY: float = 20000.0
const VICTORY_MIN_REPUTATION: float = 50.0
const VICTORY_DAYS: int = 60

# --- 1. Granja ---
const BASE_FEED_PRODUCTION: float = 32.0
const FEED_PER_CATTLE: float = 2.2
const BASE_MEAT_YIELD_PER_CATTLE: float = 2.5
const MIN_CATTLE: int = 1
const MAX_CATTLE: int = 50
const CATTLE_BUY_COST: float = 140.0
const CATTLE_SELL_VALUE: float = 75.0
const CATTLE_DAILY_UPKEEP: float = 1.5
const FEED_PACK_AMOUNT: float = 50.0
const FEED_PACK_COST: float = 95.0

# Indices 0..2 corresponden a growth_intensity 1..3
const GROWTH_LABELS := PackedStringArray(["Estandar", "Intensivo", "Ultra-Aditivos"])
const GROWTH_MULTIPLIERS := PackedFloat32Array([1.0, 1.45, 2.0])
const GROWTH_SOIL_DELTA := PackedFloat32Array([1.0, -2.5, -5.5])
const GROWTH_RISK_DELTA := PackedFloat32Array([0.0, 1.5, 4.0])
const GROWTH_OPEX := PackedFloat32Array([45.0, 85.0, 140.0])

# --- 2. Planta de Procesamiento ---
# Indices 0..2 corresponden a line_speed 1..3
const PLANT_SPEED_LABELS := PackedStringArray(["Normal", "Acelerada", "Al Limite"])
const PLANT_CAPACITIES := PackedFloat32Array([32.0, 58.0, 90.0])
const PLANT_SPEED_RISK := PackedFloat32Array([0.6, 2.5, 5.5])
const PLANT_SPEED_OPEX := PackedFloat32Array([55.0, 105.0, 175.0])
const PLANT_WASTE_RATE := PackedFloat32Array([0.0, 0.06, 0.14])

# Indices 0..2 corresponden a qc_level 0..2
const QC_LABELS := PackedStringArray(["Sin QC", "Basico", "Estricto"])
const QC_RISK_MITIGATION := PackedFloat32Array([0.0, 2.2, 4.8])
const QC_OPEX := PackedFloat32Array([0.0, 60.0, 135.0])
const RAW_SAFE_BUFFER: float = 45.0
const RAW_SPOILAGE_RATE: float = 0.08

# --- 3. Restaurante ---
const BASE_DEMAND: float = 55.0
const REFERENCE_PRICE: float = 6.5
const MIN_MENU_PRICE: float = 4.0
const MAX_MENU_PRICE: float = 12.0
const PRICE_STEP: float = 0.5
const PROCESSED_SAFE_BUFFER: float = 60.0
const PROCESSED_SPOILAGE_RATE: float = 0.06

# Indices 0..3 corresponden a staff_level 1..4
const STAFF_LABELS := PackedStringArray(["Minimo", "Turno Base", "Reforzado", "Full Equipo"])
const STAFF_CAPACITIES := PackedFloat32Array([25.0, 45.0, 72.0, 105.0])
const STAFF_OPEX := PackedFloat32Array([45.0, 85.0, 145.0, 220.0])

# --- 4. Corporativo / PR ---
# Indices 0..3 corresponden a marketing_level 0..3
const MARKETING_LABELS := PackedStringArray(["Apagado", "Volantes", "Redes", "Campana Total"])
const MARKETING_DEMAND_BONUS := PackedFloat32Array([0.0, 18.0, 38.0, 62.0])
const MARKETING_OPEX := PackedFloat32Array([0.0, 55.0, 125.0, 215.0])

# Indices 0..3 corresponden a pr_level 0..3
const PR_LABELS := PackedStringArray(["Ninguno", "Vocero", "Agencia PR", "Lobby Elite"])
const PR_REP_BONUS := PackedFloat32Array([0.0, 1.0, 2.4, 4.2])
const PR_HEAT_REDUCTION := PackedFloat32Array([0.0, 1.5, 3.5, 6.0])
const PR_OPEX := PackedFloat32Array([0.0, 55.0, 130.0, 225.0])

const SANITARY_AUDIT_COST: float = 320.0
const SANITARY_AUDIT_REDUCTION: float = 18.0
const INSPECTION_FINE_BASE: float = 650.0
const INSPECTION_REP_PENALTY: float = 14.0
