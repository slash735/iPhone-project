class_name ArtAssets
extends RefCounted
## Registro centralizado de sprites y fondos 2D de BurgerCorp (v1.7) con cache en memoria.

const PATHS: Dictionary = {
	# UI / Marca
	"logo": "res://assets/ui/logo_burgercorp.png",

	# 1. Granja
	"farm_bg": "res://assets/farm/farm_bg.jpg",
	"plot_empty": "res://assets/farm/plot_empty.png",
	"plot_crop": "res://assets/farm/plot_crop.png",
	"plot_crop_boosted": "res://assets/farm/plot_crop_boosted.png",
	"plot_dead": "res://assets/farm/plot_dead.png",
	"truck_empty": "res://assets/farm/truck_empty.png",
	"truck_loaded": "res://assets/farm/truck_loaded.png",
	"cow_healthy_1": "res://assets/farm/cow_healthy_1.png",
	"cow_healthy_2": "res://assets/farm/cow_healthy_2.png",
	"cow_sick_1": "res://assets/farm/cow_sick_1.png",
	"cow_sick_2": "res://assets/farm/cow_sick_2.png",

	# 2. Planta
	"plant_bg": "res://assets/plant/plant_bg.jpg",
	"meat_fresh": "res://assets/plant/meat_fresh.png",
	"meat_contaminated": "res://assets/plant/meat_contaminated.png",
	"box_packed": "res://assets/plant/box_packed.png",
	"operator_normal": "res://assets/plant/operator_normal.png",
	"operator_alert": "res://assets/plant/operator_alert.png",

	# 3. Restaurante
	"restaurant_bg": "res://assets/restaurant/restaurant_bg.jpg",
	"worker_happy": "res://assets/restaurant/worker_happy.png",
	"worker_tired": "res://assets/restaurant/worker_tired.png",
	"worker_star": "res://assets/restaurant/worker_star.png",
	"customer_happy_1": "res://assets/restaurant/customer_happy_1.png",
	"customer_happy_2": "res://assets/restaurant/customer_happy_2.png",
	"customer_waiting_1": "res://assets/restaurant/customer_waiting_1.png",
	"customer_waiting_2": "res://assets/restaurant/customer_waiting_2.png",
	"customer_angry_1": "res://assets/restaurant/customer_angry_1.png",
	"customer_angry_2": "res://assets/restaurant/customer_angry_2.png",

	# 4. Corporativo
	"corporate_bg": "res://assets/corporate/corporate_bg.jpg",

	# Asesores
	"advisor_finance": "res://assets/advisors/advisor_finance.png",
	"advisor_plant": "res://assets/advisors/advisor_plant.png",
	"advisor_pr": "res://assets/advisors/advisor_pr.png",
}

static var _cache: Dictionary = {}


static func get_tex(key: String) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	if not PATHS.has(key):
		return null
	var path: String = str(PATHS[key])
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path) as Texture2D
	_cache[key] = tex
	return tex


static func draw_tex_fit(canvas: CanvasItem, tex: Texture2D, target_rect: Rect2, modulate_col: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var ts: Vector2 = tex.get_size()
	if ts.x <= 0.0 or ts.y <= 0.0:
		return
	var scale: float = minf(target_rect.size.x / ts.x, target_rect.size.y / ts.y)
	var draw_size: Vector2 = ts * scale
	var pos: Vector2 = target_rect.position + (target_rect.size - draw_size) * 0.5
	canvas.draw_texture_rect(tex, Rect2(pos, draw_size), false, modulate_col)


static func draw_tex_cover(canvas: CanvasItem, tex: Texture2D, target_rect: Rect2, modulate_col: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var ts: Vector2 = tex.get_size()
	if ts.x <= 0.0 or ts.y <= 0.0:
		return
	var scale: float = maxf(target_rect.size.x / ts.x, target_rect.size.y / ts.y)
	var draw_size: Vector2 = ts * scale
	var pos: Vector2 = target_rect.position + (target_rect.size - draw_size) * 0.5
	canvas.draw_texture_rect(tex, Rect2(pos, draw_size), false, modulate_col)
