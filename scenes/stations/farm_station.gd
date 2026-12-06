class_name FarmStation
extends VBoxContainer
## Estacion 1 (v1.5): Tablero 2D interactivo 3x2 de parcelas de granja.

var _selected_plot: int = 0
var _feed_label: Label
var _soil_label: Label
var _buy_feed_btn: Button
var _additives_btn: Button
var _context_box: HBoxContainer
var _plot_tiles: Array = []


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)

	# Barra superior compacta
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	add_child(top_row)

	_feed_label = Label.new()
	_feed_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feed_label.add_theme_font_size_override("font_size", 14)
	top_row.add_child(_feed_label)

	_soil_label = Label.new()
	_soil_label.add_theme_font_size_override("font_size", 14)
	top_row.add_child(_soil_label)

	_buy_feed_btn = _make_btn("+%d Alim (-$%d)" % [int(SimConfig.FEED_PACK_AMOUNT), int(SimConfig.FEED_PACK_COST)], Color(0.24, 0.42, 0.28))
	_buy_feed_btn.custom_minimum_size = Vector2(138, 36)
	_buy_feed_btn.pressed.connect(func() -> void: SimulationEngine.buy_feed())
	top_row.add_child(_buy_feed_btn)

	# Tablero 3x2 de parcelas 2D
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	add_child(grid)

	for i in range(SimConfig.FARM_PLOT_COUNT):
		var tile := PlotTile.new()
		tile.plot_index = i
		var idx: int = i
		tile.pressed.connect(func() -> void:
			_selected_plot = idx
			refresh(SimulationEngine.state)
		)
		grid.add_child(tile)
		_plot_tiles.append(tile)

	# Barra contextual segun la parcela tocada
	_context_box = HBoxContainer.new()
	_context_box.add_theme_constant_override("separation", 8)
	_context_box.custom_minimum_size = Vector2(0, 50)
	add_child(_context_box)

	# Toggle global de Aditivos Quimicos
	_additives_btn = _make_btn("Aditivos Quimicos: OFF", Color(0.22, 0.25, 0.34))
	_additives_btn.custom_minimum_size = Vector2(0, 46)
	_additives_btn.pressed.connect(func() -> void: SimulationEngine.toggle_additives())
	add_child(_additives_btn)


func refresh(s: GameState) -> void:
	_feed_label.text = "Alimento: %.0f u" % s.feed_stock
	_feed_label.modulate = Color(0.95, 0.38, 0.35) if s.feed_stock < 12.0 else Color(0.92, 0.96, 0.92)
	_soil_label.text = "Suelo: %.0f%%" % s.soil_health
	_soil_label.modulate = Color(0.95, 0.45, 0.32) if s.soil_health < 45.0 else Color(0.75, 0.92, 0.58)
	_buy_feed_btn.disabled = s.money < SimConfig.FEED_PACK_COST

	for i in range(mini(_plot_tiles.size(), s.farm_plots.size())):
		var tile: PlotTile = _plot_tiles[i]
		var p: Dictionary = s.farm_plots[i]
		tile.plot_type = str(p["type"])
		tile.fertility = float(p["fertility"])
		tile.additives_on = s.use_additives
		tile.is_selected = (i == _selected_plot)
		tile.queue_redraw()

	if s.use_additives:
		_additives_btn.text = "Aditivos Quimicos: ON (x2 Ganado | +Riesgo | Quema Suelo)"
		_style_btn(_additives_btn, Color(0.42, 0.65, 0.16))
	else:
		_additives_btn.text = "Aditivos Quimicos: OFF (Tocar para acelerar engorde)"
		_style_btn(_additives_btn, Color(0.22, 0.25, 0.34))

	_rebuild_context_actions(s)


func _rebuild_context_actions(s: GameState) -> void:
	for child in _context_box.get_children():
		child.queue_free()

	if _selected_plot < 0 or _selected_plot >= s.farm_plots.size():
		return

	var p: Dictionary = s.farm_plots[_selected_plot]
	var ptype: String = str(p["type"])
	var idx: int = _selected_plot

	if ptype == "forest":
		var btn := _make_btn("Talar Bosque (-$%d | -%.0f Rep)" % [
			int(SimConfig.PLOT_CLEAR_FOREST_COST), SimConfig.PLOT_CLEAR_FOREST_REP_HIT
		], Color(0.68, 0.34, 0.18))
		btn.disabled = s.money < SimConfig.PLOT_CLEAR_FOREST_COST
		btn.pressed.connect(func() -> void: SimulationEngine.farm_clear_forest(idx))
		_context_box.add_child(btn)
	elif ptype == "empty":
		var crop_btn := _make_btn("Sembrar Cereal (-$%d)" % int(SimConfig.PLOT_PLANT_CROP_COST), Color(0.62, 0.50, 0.16))
		crop_btn.disabled = s.money < SimConfig.PLOT_PLANT_CROP_COST
		crop_btn.pressed.connect(func() -> void: SimulationEngine.farm_set_plot(idx, "crop"))
		_context_box.add_child(crop_btn)

		var cow_btn := _make_btn("Poner Corral (-$%d)" % int(SimConfig.PLOT_BUILD_PASTURE_COST), Color(0.22, 0.52, 0.72))
		cow_btn.disabled = s.money < SimConfig.PLOT_BUILD_PASTURE_COST
		cow_btn.pressed.connect(func() -> void: SimulationEngine.farm_set_plot(idx, "pasture"))
		_context_box.add_child(cow_btn)
	elif ptype == "crop" or ptype == "pasture":
		var rest_btn := _make_btn("Dejar Descansar Parcela %d (Recupera Suelo)" % (idx + 1), Color(0.26, 0.34, 0.44))
		rest_btn.pressed.connect(func() -> void: SimulationEngine.farm_set_plot(idx, "empty"))
		_context_box.add_child(rest_btn)
	elif ptype == "dead":
		var fix_btn := _make_btn("Rehabilitar Tierra Arida (-$%d)" % int(SimConfig.PLOT_RECOVER_DEAD_COST), Color(0.32, 0.54, 0.28))
		fix_btn.disabled = s.money < SimConfig.PLOT_RECOVER_DEAD_COST
		fix_btn.pressed.connect(func() -> void: SimulationEngine.farm_set_plot(idx, "empty"))
		_context_box.add_child(fix_btn)


func _make_btn(txt: String, bg: Color) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 13)
	_style_btn(btn, bg)
	return btn


func _style_btn(btn: Button, bg: Color) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_corner_radius_all(8)
	st.set_content_margin_all(6)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("pressed", st)


class PlotTile extends Button:
	var plot_index: int = 0
	var plot_type: String = "empty"
	var fertility: float = 90.0
	var additives_on: bool = false
	var is_selected: bool = false
	var _anim_t: float = 0.0

	func _ready() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, 118)
		flat = true

	func _process(delta: float) -> void:
		_anim_t += delta * 2.2
		if plot_type == "crop" or plot_type == "pasture":
			queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var fert_t: float = clampf(fertility / 100.0, 0.0, 1.0)

		# Color del suelo segun tipo y fertilidad
		var bg: Color
		if plot_type == "forest":
			bg = Color(0.11, 0.30, 0.16)
		elif plot_type == "dead":
			bg = Color(0.32, 0.22, 0.16)
		elif plot_type == "empty":
			bg = Color(0.28, 0.22, 0.15).lerp(Color(0.24, 0.34, 0.18), fert_t)
		else:
			bg = Color(0.46, 0.38, 0.16).lerp(Color(0.18, 0.44, 0.22), fert_t)

		draw_rect(rect, bg, true)

		# Brillo toxico si hay aditivos en potreros
		if additives_on and plot_type == "pasture":
			var pulse: float = 0.14 + 0.10 * sin(_anim_t * 2.5)
			draw_rect(rect, Color(0.55, 0.95, 0.15, pulse), true)

		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.44

		# Dibujo 2D procedural segun contenido de la parcela
		if plot_type == "forest":
			for ox in [-26.0, 0.0, 26.0]:
				var oy: float = -6.0 if ox == 0.0 else 6.0
				draw_rect(Rect2(cx + ox - 4, cy + oy + 8, 8, 16), Color(0.36, 0.22, 0.12))
				var tri := PackedVector2Array([
					Vector2(cx + ox, cy + oy - 22),
					Vector2(cx + ox - 18, cy + oy + 10),
					Vector2(cx + ox + 18, cy + oy + 10),
				])
				draw_colored_polygon(tri, Color(0.18, 0.52, 0.24))
		elif plot_type == "crop":
			var sway: float = sin(_anim_t + float(plot_index)) * 4.0
			for i in range(-2, 3):
				var bx: float = cx + float(i) * 16.0
				draw_line(Vector2(bx, cy + 20), Vector2(bx + sway, cy - 16), Color(0.86, 0.72, 0.22), 3.0)
				draw_circle(Vector2(bx + sway, cy - 18), 5.0, Color(0.96, 0.82, 0.28))
		elif plot_type == "pasture":
			# Cerca de madera
			draw_rect(Rect2(10, 12, size.x - 20, size.y - 42), Color(0.58, 0.42, 0.24), false, 2.5)
			# Dos vacas minimalistas moviendose suave
			for j in range(2):
				var bob: float = sin(_anim_t + float(j) * 2.0) * 3.0
				var vx: float = cx + (-20.0 if j == 0 else 18.0) + bob
				var vy: float = cy + (-4.0 if j == 0 else 10.0)
				draw_rect(Rect2(vx - 14, vy - 9, 28, 16), Color(0.95, 0.95, 0.94))
				draw_rect(Rect2(vx - 6, vy - 7, 10, 8), Color(0.14, 0.14, 0.16))
				draw_circle(Vector2(vx + 14, vy - 4), 6.0, Color(0.92, 0.86, 0.82))
				draw_circle(Vector2(vx + 16, vy - 5), 1.5, Color(0.1, 0.1, 0.1))
		elif plot_type == "dead":
			draw_line(Vector2(cx - 24, cy - 12), Vector2(cx + 6, cy + 8), Color(0.16, 0.10, 0.08), 3.0)
			draw_line(Vector2(cx + 6, cy + 8), Vector2(cx + 26, cy - 4), Color(0.16, 0.10, 0.08), 2.5)
			draw_line(Vector2(cx - 8, cy + 16), Vector2(cx + 10, cy - 16), Color(0.16, 0.10, 0.08), 2.0)
		else:
			# Surcos de tierra lista
			for row in range(-1, 2):
				draw_line(Vector2(18, cy + float(row) * 12.0), Vector2(size.x - 18, cy + float(row) * 12.0), Color(0.18, 0.14, 0.10, 0.6), 2.5)

		# Barra de fertilidad inferior
		var bar_w: float = size.x - 16.0
		draw_rect(Rect2(8, size.y - 24, bar_w, 6), Color(0.08, 0.10, 0.12, 0.85))
		var bar_col: Color = Color(0.35, 0.82, 0.40) if fert_t > 0.5 else (Color(0.92, 0.72, 0.20) if fert_t > 0.25 else Color(0.90, 0.28, 0.24))
		draw_rect(Rect2(8, size.y - 24, bar_w * fert_t, 6), bar_col)

		# Etiqueta inferior
		var tag: String = "LIBRE"
		if plot_type == "forest":
			tag = "BOSQUE"
		elif plot_type == "crop":
			tag = "CEREAL %.0f%%" % fertility
		elif plot_type == "pasture":
			tag = "CORRAL %.0f%%" % fertility
		elif plot_type == "dead":
			tag = "ARIDO!"

		var font: Font = ThemeDB.fallback_font
		draw_string(font, Vector2(8, size.y - 6), tag, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 11, Color(0.96, 0.97, 0.98))

		# Borde de seleccion
		var border_col: Color = Color(0.98, 0.82, 0.25) if is_selected else Color(0.22, 0.26, 0.34)
		draw_rect(rect.grow(-1.5), border_col, false, 3.5 if is_selected else 1.5)
