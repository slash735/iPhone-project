class_name DepthProp2D
extends StaticBody2D
## Objeto de escenario con colision y origen en su base Y para Y-sorting (v1.8).
## Personajes con position.y < prop.position.y pasan DETRAS; con position.y > pasan DELANTE.

@export var prop_kind: String = "counter" # "counter" | "rail" | "table"
@export var prop_width: float = 180.0
@export var prop_height: float = 26.0
@export var footprint_depth: float = 14.0
@export var label_text: String = ""

var _col_shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_rebuild_collision()
	queue_redraw()


func configure(kind: String, w: float, h: float, depth: float = 14.0, tag: String = "") -> void:
	prop_kind = kind
	prop_width = w
	prop_height = h
	footprint_depth = depth
	label_text = tag
	_rebuild_collision()
	queue_redraw()


func _rebuild_collision() -> void:
	if _col_shape == null:
		_col_shape = CollisionShape2D.new()
		add_child(_col_shape)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(maxf(8.0, prop_width), maxf(6.0, footprint_depth))
	_col_shape.shape = rect
	# Base del colisionador pegada al origen Y=0 (linea de corte del Y-sort)
	_col_shape.position = Vector2(0.0, -footprint_depth * 0.5)


func _draw() -> void:
	var hw: float = prop_width * 0.5
	var font: Font = ThemeDB.fallback_font

	if prop_kind == "counter":
		# Sombra en el piso
		draw_rect(Rect2(-hw - 3.0, -2.0, prop_width + 6.0, 6.0), Color(0.02, 0.03, 0.05, 0.40))
		# Frente rojo y franja amarilla BurgerCorp (estilo caricatura anos 2000)
		draw_rect(Rect2(-hw, -prop_height, prop_width, prop_height), Color(0.86, 0.14, 0.12))
		draw_rect(Rect2(-hw, -prop_height * 0.45, prop_width, prop_height * 0.30), Color(0.98, 0.82, 0.14))
		# Cubierta superior con perspectiva 3/4
		draw_rect(Rect2(-hw - 2.0, -prop_height - 7.0, prop_width + 4.0, 9.0), Color(0.96, 0.24, 0.18))
		draw_rect(Rect2(-hw - 2.0, -prop_height - 7.0, prop_width + 4.0, 9.0), Color(0.10, 0.08, 0.08), false, 2.0)
		draw_rect(Rect2(-hw, -prop_height, prop_width, prop_height), Color(0.10, 0.08, 0.08), false, 2.0)
		if not label_text.is_empty():
			draw_rect(Rect2(-34.0, -prop_height * 0.62, 68.0, 13.0), Color(0.98, 0.86, 0.22))
			draw_rect(Rect2(-34.0, -prop_height * 0.62, 68.0, 13.0), Color(0.10, 0.08, 0.08), false, 1.2)
			draw_string(font, Vector2(-34.0, -prop_height * 0.62 + 10.5), label_text, HORIZONTAL_ALIGNMENT_CENTER, 68.0, 9, Color(0.10, 0.08, 0.08))
	elif prop_kind == "rail":
		# Barandal metalico de fila (el personaje pasa detras y delante claramente)
		draw_rect(Rect2(-hw, -2.0, prop_width, 4.0), Color(0.02, 0.03, 0.05, 0.30))
		var post_xs := [-hw + 6.0, 0.0, hw - 6.0]
		for px in post_xs:
			draw_rect(Rect2(px - 2.5, -prop_height, 5.0, prop_height), Color(0.68, 0.74, 0.80))
			draw_rect(Rect2(px - 2.5, -prop_height, 5.0, prop_height), Color(0.14, 0.16, 0.20), false, 1.2)
		draw_rect(Rect2(-hw + 3.0, -prop_height, prop_width - 6.0, 5.0), Color(0.82, 0.88, 0.94))
		draw_rect(Rect2(-hw + 3.0, -prop_height, prop_width - 6.0, 5.0), Color(0.14, 0.16, 0.20), false, 1.4)
		draw_rect(Rect2(-hw + 3.0, -prop_height * 0.52, prop_width - 6.0, 3.5), Color(0.74, 0.80, 0.86))
	else:
		draw_rect(Rect2(-hw, -prop_height, prop_width, prop_height), Color(0.42, 0.46, 0.54))
		draw_rect(Rect2(-hw, -prop_height, prop_width, prop_height), Color(0.10, 0.12, 0.16), false, 2.0)
