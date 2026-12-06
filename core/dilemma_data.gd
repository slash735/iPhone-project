class_name DilemmaData
extends Resource
## Modelo de datos para un evento emergente / dilema de asesor con decisiones.

@export var id: String = ""
@export var advisor_name: String = "Asesor"
@export var advisor_role: String = "Corporativo"
@export var advisor_icon: String = "briefcase"
@export var title: String = "Propuesta"
@export var description: String = ""

# Condiciones de disparo (-1 significa condicion desactivada)
@export var trigger_day: int = -1
@export var min_day: int = 1
@export var min_sanitary_risk: float = -1.0
@export var max_soil_health: float = -1.0
@export var min_inspection_heat: float = -1.0
@export var once: bool = true

# Cada opcion es un Dictionary: { "label": String, "hint": String, "effects": Dictionary }
var choices: Array[Dictionary] = []


static func from_dict(data: Dictionary) -> DilemmaData:
	var d := DilemmaData.new()
	d.id = str(data.get("id", ""))
	d.advisor_name = str(data.get("advisor_name", "Asesor"))
	d.advisor_role = str(data.get("advisor_role", "Corporativo"))
	d.advisor_icon = str(data.get("advisor_icon", "briefcase"))
	d.title = str(data.get("title", "Propuesta"))
	d.description = str(data.get("description", ""))

	var cond: Dictionary = data.get("trigger", {})
	d.trigger_day = int(cond.get("trigger_day", -1))
	d.min_day = int(cond.get("min_day", 1))
	d.min_sanitary_risk = float(cond.get("min_sanitary_risk", -1.0))
	d.max_soil_health = float(cond.get("max_soil_health", -1.0))
	d.min_inspection_heat = float(cond.get("min_inspection_heat", -1.0))
	d.once = bool(cond.get("once", true))

	var raw_choices: Array = data.get("choices", [])
	for c in raw_choices:
		if typeof(c) == TYPE_DICTIONARY:
			d.choices.append(c)

	return d
