class_name RestaurantStation
extends VBoxContainer
## Estacion 3 (v1.5): Mostrador 2D con fila animada de clientes y 3 puestos de empleados.

var _selected_worker: int = 0
var _diorama: RestaurantDiorama
var _worker_tiles: Array = []
var _worker_action_box: HBoxContainer
var _price_label: Label


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)

	# Escena 2D superior: Parrilla, hamburguesas y fila de clientes
	_diorama = RestaurantDiorama.new()
	add_child(_diorama)

	# 3 Puestos interactivos de empleados
	var staff_row := HBoxContainer.new()
	staff_row.add_theme_constant_override("separation", 8)
	staff_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(staff_row)

	for i in range(SimConfig.WORKER_COUNT):
		var tile := WorkerTile.new()
		tile.worker_index = i
		var idx: int = i
		tile.pressed.connect(func() -> void: _on_worker_tapped(idx))
		staff_row.add_child(tile)
		_worker_tiles.append(tile)

	# Accion rapida sobre el empleado seleccionado
	_worker_action_box = HBoxContainer.new()
	_worker_action_box.add_theme_constant_override("separation", 8)
	_worker_action_box.custom_minimum_size = Vector2(0, 48)
	add_child(_worker_action_box)

	# Barra compacta de precio del combo
	var price_row := HBoxContainer.new()
	price_row.add_theme_constant_override("separation", 8)
	price_row.custom_minimum_size = Vector2(0, 46)
	add_child(price_row)

	var dec_btn := _make_btn("-$0.50", Color(0.24, 0.30, 0.40))
	dec_btn.pressed.connect(func() -> void: SimulationEngine.adjust_menu_price(-SimConfig.PRICE_STEP))
	price_row.add_child(dec_btn)

	_price_label = Label.new()
	_price_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_price_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_price_label.add_theme_font_size_override("font_size", 18)
	price_row.add_child(_price_label)

	var inc_btn := _make_btn("+$0.50", Color(0.24, 0.30, 0.40))
	inc_btn.pressed.connect(func() -> void: SimulationEngine.adjust_menu_price(SimConfig.PRICE_STEP))
	price_row.add_child(inc_btn)


func _on_worker_tapped(idx: int) -> void:
	var s: GameState = SimulationEngine.state
	if idx < 0 or idx >= s.workers.size():
		return
	var w: Dictionary = s.workers[idx]
	if not bool(w["hired"]):
		SimulationEngine.restaurant_hire_worker(idx)
		_selected_worker = idx
	else:
		_selected_worker = idx
		refresh(s)


func refresh(s: GameState) -> void:
	_diorama.burgers_ready = int(floorf(s.processed_units))
	_diorama.queue_count = s.queue_count
	_diorama.satisfaction = s.satisfaction
	_diorama.last_sales = s.last_sales
	_diorama.last_demand = s.last_demand
	_diorama.queue_redraw()

	_price_label.text = "Combo: $%.2f" % s.menu_price

	# Auto-enfocar un empleado distraido si el actual esta bien
	if _selected_worker < 0 or _selected_worker >= s.workers.size() or not bool(s.workers[_selected_worker]["hired"]):
		_selected_worker = 0
	for i in range(s.workers.size()):
		if bool(s.workers[i]["hired"]) and bool(s.workers[i]["slacking"]):
			if not bool(s.workers[_selected_worker]["slacking"]):
				_selected_worker = i
			break

	for i in range(mini(_worker_tiles.size(), s.workers.size())):
		var tile: WorkerTile = _worker_tiles[i]
		var w: Dictionary = s.workers[i]
		tile.hired = bool(w["hired"])
		tile.energy = float(w["energy"])
		tile.slacking = bool(w["slacking"])
		tile.is_selected = (i == _selected_worker)
		tile.queue_redraw()

	_rebuild_worker_actions(s)


func _rebuild_worker_actions(s: GameState) -> void:
	for child in _worker_action_box.get_children():
		child.queue_free()

	if _selected_worker < 0 or _selected_worker >= s.workers.size():
		return
	var w: Dictionary = s.workers[_selected_worker]
	var idx: int = _selected_worker

	if bool(w["hired"]):
		var scold_btn := _make_btn("Reganar Puesto %d (Gratis | -1.5 Rep)" % (idx + 1), Color(0.70, 0.30, 0.22))
		scold_btn.pressed.connect(func() -> void: SimulationEngine.restaurant_scold_worker(idx))
		_worker_action_box.add_child(scold_btn)

		var bonus_btn := _make_btn("Dar Bono (-$%d | 100%%)" % int(SimConfig.WORKER_BONUS_COST), Color(0.18, 0.56, 0.36))
		bonus_btn.disabled = s.money < SimConfig.WORKER_BONUS_COST
		bonus_btn.pressed.connect(func() -> void: SimulationEngine.restaurant_bonus_worker(idx))
		_worker_action_box.add_child(bonus_btn)


func _make_btn(txt: String, bg: Color) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 12)
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_corner_radius_all(8)
	st.set_content_margin_all(6)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("pressed", st)
	return btn


class RestaurantDiorama extends Control:
	var burgers_ready: int = 20
	var queue_count: int = 3
	var satisfaction: float = 70.0
	var last_sales: int = 0
	var last_demand: int = 0
	var _t: float = 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 148)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _process(delta: float) -> void:
		_t += delta * 3.0
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		# Piso del local
		draw_rect(rect, Color(0.16, 0.14, 0.18))
		# Barra / Mostrador superior con parrilla
		draw_rect(Rect2(0, 0, size.x, 54), Color(0.26, 0.20, 0.18))
		draw_line(Vector2(0, 54), Vector2(size.x, 54), Color(0.86, 0.64, 0.24), 3.0)

		# Hamburguesas visibles sobre la barra
		var shown_burgers: int = mini(12, maxi(0, int(ceilf(float(burgers_ready) / 3.0))))
		for b in range(shown_burgers):
			var bx: float = 18.0 + float(b) * 34.0
			if bx > size.x - 24.0:
				break
			draw_rect(Rect2(bx, 22, 22, 7), Color(0.90, 0.64, 0.24))
			draw_rect(Rect2(bx, 29, 22, 4), Color(0.32, 0.72, 0.34))
			draw_rect(Rect2(bx, 33, 22, 6), Color(0.48, 0.22, 0.14))
			draw_rect(Rect2(bx, 39, 22, 5), Color(0.90, 0.64, 0.24))

		# Clientes haciendo fila frente al mostrador
		var mood_col: Color = Color(0.35, 0.84, 0.48) if satisfaction >= 60.0 else (Color(0.95, 0.76, 0.22) if satisfaction >= 38.0 else Color(0.94, 0.30, 0.26))
		var count: int = clampi(queue_count, 0, 10)
		var spacing: float = minf(42.0, (size.x - 40.0) / float(maxi(1, count)))
		for c in range(count):
			var cx: float = 28.0 + float(c) * spacing
			var bob: float = sin(_t + float(c) * 0.9) * 3.0
			var cy: float = 96.0 + bob
			# Cuerpo y cabeza
			draw_rect(Rect2(cx - 10, cy + 8, 20, 22), Color(0.28, 0.42, 0.64))
			draw_circle(Vector2(cx, cy), 12.0, mood_col)
			# Ojos
			draw_circle(Vector2(cx - 4, cy - 2), 1.8, Color(0.1, 0.1, 0.12))
			draw_circle(Vector2(cx + 4, cy - 2), 1.8, Color(0.1, 0.1, 0.12))
			# Boca segun satisfaccion
			if satisfaction >= 60.0:
				draw_line(Vector2(cx - 4, cy + 4), Vector2(cx + 4, cy + 4), Color(0.1, 0.1, 0.12), 2.0)
			elif satisfaction < 38.0:
				draw_line(Vector2(cx - 5, cy + 6), Vector2(cx, cy + 3), Color(0.1, 0.1, 0.12), 2.0)
				draw_line(Vector2(cx, cy + 3), Vector2(cx + 5, cy + 6), Color(0.1, 0.1, 0.12), 2.0)

		# Resumen superpuesto
		var font: Font = ThemeDB.fallback_font
		draw_string(font, Vector2(10, 15), "Parrilla: %d combos | Ventas: %d/%d | Satisf: %.0f%%" % [
			burgers_ready, last_sales, last_demand, satisfaction
		], HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 12, Color(0.98, 0.95, 0.88))
		draw_rect(rect.grow(-1), Color(0.24, 0.28, 0.36), false, 1.5)


class WorkerTile extends Button:
	var worker_index: int = 0
	var hired: bool = false
	var energy: float = 100.0
	var slacking: bool = false
	var is_selected: bool = false
	var _t: float = 0.0

	func _ready() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, 110)
		flat = true

	func _process(delta: float) -> void:
		_t += delta * 4.0
		if slacking:
			queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.42
		var font: Font = ThemeDB.fallback_font

		if not hired:
			draw_rect(rect, Color(0.13, 0.15, 0.20))
			draw_rect(rect.grow(-4), Color(0.28, 0.34, 0.44), false, 2.0)
			draw_string(font, Vector2(6, cy), "+ CONTRATAR", HORIZONTAL_ALIGNMENT_CENTER, size.x - 12, 13, Color(0.75, 0.88, 1.0))
			draw_string(font, Vector2(6, cy + 18), "-$%d" % int(SimConfig.WORKER_HIRE_COST), HORIZONTAL_ALIGNMENT_CENTER, size.x - 12, 12, Color(0.55, 0.82, 0.62))
			return

		var bg: Color = Color(0.34, 0.22, 0.12) if slacking else Color(0.16, 0.22, 0.30)
		draw_rect(rect, bg)

		# Empleado con gorra BurgerCorp
		draw_rect(Rect2(cx - 14, cy + 10, 28, 22), Color(0.84, 0.22, 0.22))
		draw_circle(Vector2(cx, cy - 2), 14.0, Color(0.94, 0.80, 0.66))
		# Gorra
		draw_rect(Rect2(cx - 14, cy - 18, 28, 8), Color(0.88, 0.24, 0.20))
		draw_rect(Rect2(cx - 10, cy - 12, 24, 4), Color(0.96, 0.78, 0.22))

		if slacking:
			var y_off: float = sin(_t) * 3.0
			draw_string(font, Vector2(cx + 12, cy - 14 + y_off), "Zzz!", HORIZONTAL_ALIGNMENT_LEFT, 48, 14, Color(1.0, 0.86, 0.28))

		# Barra de energia
		var e_t: float = clampf(energy / 100.0, 0.0, 1.0)
		draw_rect(Rect2(8, size.y - 24, size.x - 16, 6), Color(0.08, 0.10, 0.12))
		var e_col: Color = Color(0.95, 0.35, 0.25) if slacking else Color(0.32, 0.82, 0.48)
		draw_rect(Rect2(8, size.y - 24, (size.x - 16) * e_t, 6), e_col)

		var status_txt: String = "DISTRAIDO!" if slacking else "Puesto %d (%.0f%%)" % [worker_index + 1, energy]
		draw_string(font, Vector2(6, size.y - 6), status_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x - 12, 11, Color(0.96, 0.96, 0.98))

		var bcol: Color = Color(0.98, 0.82, 0.25) if is_selected else (Color(0.96, 0.56, 0.18) if slacking else Color(0.24, 0.30, 0.40))
		draw_rect(rect.grow(-1.5), bcol, false, 3.0 if (is_selected or slacking) else 1.5)
