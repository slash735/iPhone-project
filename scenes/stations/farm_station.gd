class_name FarmStation
extends VBoxContainer
## Estacion 1 (v1.6): Tablero 2D interactivo 3x2 + Bottom Sheet de acciones de Granja.

signal sheet_requested(title: String, subtitle: String, actions: Array)

var _selected_plot: int = 0
var _feed_label: Label
var _soil_label: Label
var _actions_btn: Button
var _plot_tiles: Array = []


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)

	# Barra superior de resumen rapido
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
			_open_plot_sheet(idx)
		)
		grid.add_child(tile)
		_plot_tiles.append(tile)

	# Boton grande inferior para abrir el Bottom Sheet completo de Granja (>= 50px)
	_actions_btn = Button.new()
	_actions_btn.text = "Acciones de Granja (Toca una parcela o pulsa aqui)"
	_actions_btn.custom_minimum_size = Vector2(0, 52)
	_actions_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actions_btn.add_theme_font_size_override("font_size", 14)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.18, 0.46, 0.28)
	st.set_corner_radius_all(10)
	st.set_content_margin_all(8)
	_actions_btn.add_theme_stylebox_override("normal", st)
	_actions_btn.add_theme_stylebox_override("hover", st)
	_actions_btn.add_theme_stylebox_override("pressed", st)
	_actions_btn.pressed.connect(func() -> void: _open_plot_sheet(_selected_plot))
	add_child(_actions_btn)


func refresh(s: GameState) -> void:
	_feed_label.text = "Alimento: %.0f u" % s.feed_stock
	_feed_label.modulate = Color(0.95, 0.38, 0.35) if s.feed_stock < 12.0 else Color(0.92, 0.96, 0.92)
	_soil_label.text = "Suelo: %.0f%% | Acelerado: %s" % [s.soil_health, "ON" if s.use_additives else "OFF"]
	_soil_label.modulate = Color(0.95, 0.45, 0.32) if s.soil_health < 45.0 else Color(0.75, 0.92, 0.58)

	for i in range(mini(_plot_tiles.size(), s.farm_plots.size())):
		var tile: PlotTile = _plot_tiles[i]
		var p: Dictionary = s.farm_plots[i]
		tile.plot_type = str(p["type"])
		tile.fertility = float(p["fertility"])
		tile.additives_on = s.use_additives
		tile.is_selected = (i == _selected_plot)
		tile.queue_redraw()


func _open_plot_sheet(idx: int) -> void:
	var s: GameState = SimulationEngine.state
	if idx < 0 or idx >= s.farm_plots.size():
		return
	var p: Dictionary = s.farm_plots[idx]
	var ptype: String = str(p["type"])
	var fert: float = float(p["fertility"])

	var actions: Array = []

	# Acciones contextuales de la parcela tocada
	if ptype == "forest":
		actions.append({
			"icon": "axe",
			"icon_color": Color(0.92, 0.54, 0.24),
			"title": "Talar bosque (Parcela %d)" % (idx + 1),
			"effect": "Libera tierra fertil | -%.0f%% reputacion" % SimConfig.PLOT_CLEAR_FOREST_REP_HIT,
			"cost_text": "-$%d" % int(SimConfig.PLOT_CLEAR_FOREST_COST),
			"accent": Color(0.78, 0.38, 0.18),
			"disabled": s.money < SimConfig.PLOT_CLEAR_FOREST_COST,
			"callback": func() -> void: SimulationEngine.farm_clear_forest(idx),
		})
	elif ptype == "empty":
		actions.append({
			"icon": "seed",
			"icon_color": Color(0.92, 0.78, 0.24),
			"title": "Sembrar alimento (Parcela %d)" % (idx + 1),
			"effect": "+15 alimento/dia | desgaste estandar",
			"cost_text": "-$%d" % int(SimConfig.PLOT_PLANT_CROP_COST),
			"accent": Color(0.68, 0.56, 0.18),
			"disabled": s.money < SimConfig.PLOT_PLANT_CROP_COST,
			"callback": func() -> void: SimulationEngine.farm_set_plot(idx, "crop"),
		})
		actions.append({
			"icon": "cow",
			"icon_color": Color(0.38, 0.78, 0.96),
			"title": "Comprar ganado (Parcela %d)" % (idx + 1),
			"effect": "Instala corral | +1 lote/dia hacia Planta",
			"cost_text": "-$%d" % int(SimConfig.PLOT_BUILD_PASTURE_COST),
			"accent": Color(0.22, 0.56, 0.78),
			"disabled": s.money < SimConfig.PLOT_BUILD_PASTURE_COST,
			"callback": func() -> void: SimulationEngine.farm_set_plot(idx, "pasture"),
		})
	elif ptype == "crop" or ptype == "pasture":
		actions.append({
			"icon": "sprout",
			"icon_color": Color(0.42, 0.88, 0.44),
			"title": "Descansar tierra (Parcela %d)" % (idx + 1),
			"effect": "+7.5%% calidad suelo/dia | detiene uso",
			"cost_text": "Gratis",
			"accent": Color(0.24, 0.62, 0.36),
			"disabled": false,
			"callback": func() -> void: SimulationEngine.farm_set_plot(idx, "empty"),
		})
	elif ptype == "dead":
		actions.append({
			"icon": "sprout",
			"icon_color": Color(0.42, 0.88, 0.44),
			"title": "Descansar y rehabilitar tierra",
			"effect": "Recupera parcela arida a 45%% fertilidad",
			"cost_text": "-$%d" % int(SimConfig.PLOT_RECOVER_DEAD_COST),
			"accent": Color(0.28, 0.64, 0.34),
			"disabled": s.money < SimConfig.PLOT_RECOVER_DEAD_COST,
			"callback": func() -> void: SimulationEngine.farm_set_plot(idx, "empty"),
		})

	# Acciones globales de Granja siempre disponibles
	var has_pasture: bool = false
	for item in s.farm_plots:
		if str(item["type"]) == "pasture":
			has_pasture = true
			break
	var has_free_belt: bool = false
	for slot in s.plant_slots:
		if str(slot["state"]) == "empty":
			has_free_belt = true
			break

	actions.append({
		"icon": "truck",
		"icon_color": Color(0.32, 0.76, 0.94),
		"title": "Enviar a planta",
		"effect": "Manda 1 lote de ganado listo directo a Planta",
		"cost_text": "-$%d" % int(SimConfig.FARM_SEND_PLANT_COST),
		"accent": Color(0.20, 0.52, 0.76),
		"disabled": (not has_pasture) or (not has_free_belt) or (s.money < SimConfig.FARM_SEND_PLANT_COST),
		"callback": func() -> void: SimulationEngine.farm_send_to_plant(),
	})

	actions.append({
		"icon": "dna",
		"icon_color": Color(0.62, 0.94, 0.24),
		"title": "Alimento acelerado (%s)" % ("ON" if s.use_additives else "OFF"),
		"effect": "+100%% ritmo ganado | +riesgo sanitario y desgaste",
		"cost_text": "$%d/dia" % int(SimConfig.ADDITIVES_DAILY_OPEX),
		"accent": Color(0.46, 0.70, 0.16),
		"disabled": false,
		"callback": func() -> void: SimulationEngine.toggle_additives(),
	})

	actions.append({
		"icon": "seed",
		"icon_color": Color(0.88, 0.74, 0.24),
		"title": "Comprar paquete de alimento",
		"effect": "+%d alimento inmediato para corrales" % int(SimConfig.FEED_PACK_AMOUNT),
		"cost_text": "-$%d" % int(SimConfig.FEED_PACK_COST),
		"accent": Color(0.45, 0.52, 0.22),
		"disabled": s.money < SimConfig.FEED_PACK_COST,
		"callback": func() -> void: SimulationEngine.buy_feed(),
	})

	sheet_requested.emit(
		"Granja - Parcela %d" % (idx + 1),
		"Estado: %s | Fertilidad: %.0f%% | Alimento: %.0f u" % [ptype.to_upper(), fert, s.feed_stock],
		actions
	)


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

		if additives_on and plot_type == "pasture":
			var pulse: float = 0.14 + 0.10 * sin(_anim_t * 2.5)
			draw_rect(rect, Color(0.55, 0.95, 0.15, pulse), true)

		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.44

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
			draw_rect(Rect2(10, 12, size.x - 20, size.y - 42), Color(0.58, 0.42, 0.24), false, 2.5)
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
			for row in range(-1, 2):
				draw_line(Vector2(18, cy + float(row) * 12.0), Vector2(size.x - 18, cy + float(row) * 12.0), Color(0.18, 0.14, 0.10, 0.6), 2.5)

		var bar_w: float = size.x - 16.0
		draw_rect(Rect2(8, size.y - 24, bar_w, 6), Color(0.08, 0.10, 0.12, 0.85))
		var bar_col: Color = Color(0.35, 0.82, 0.40) if fert_t > 0.5 else (Color(0.92, 0.72, 0.20) if fert_t > 0.25 else Color(0.90, 0.28, 0.24))
		draw_rect(Rect2(8, size.y - 24, bar_w * fert_t, 6), bar_col)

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

		var border_col: Color = Color(0.98, 0.82, 0.25) if is_selected else Color(0.22, 0.26, 0.34)
		draw_rect(rect.grow(-1.5), border_col, false, 3.5 if is_selected else 1.5)
