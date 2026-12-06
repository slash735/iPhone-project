class_name FarmStation
extends Control
## Estacion 1 (v1.7): Fondo ilustrado de Granja + 6 parcelas 2D con sprites reales
## (parcelas, grano normal/acelerado, vacas sanas/enfermas, camion ganadero).

signal sheet_requested(title: String, subtitle: String, actions: Array)

var _selected_plot: int = 0
var _feed_label: Label
var _soil_label: Label
var _truck_btn: TruckButton
var _actions_btn: Button
var _plot_tiles: Array = []


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	# Encabezado semi-oscuro legible sobre el fondo ilustrado
	var top_panel := PanelContainer.new()
	var top_st := StyleBoxFlat.new()
	top_st.bg_color = Color(0.07, 0.09, 0.13, 0.82)
	top_st.set_corner_radius_all(8)
	top_st.set_content_margin_all(6)
	top_panel.add_theme_stylebox_override("panel", top_st)
	vbox.add_child(top_panel)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	top_panel.add_child(top_row)

	_feed_label = Label.new()
	_feed_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feed_label.add_theme_font_size_override("font_size", 13)
	top_row.add_child(_feed_label)

	_soil_label = Label.new()
	_soil_label.add_theme_font_size_override("font_size", 13)
	top_row.add_child(_soil_label)

	# Tablero 3x2 de parcelas ilustradas
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(grid)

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

	# Fila inferior: Camion de envio rapido + Boton grande de Acciones (>= 54px)
	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 8)
	bottom_row.custom_minimum_size = Vector2(0, 56)
	vbox.add_child(bottom_row)

	_truck_btn = TruckButton.new()
	_truck_btn.pressed.connect(func() -> void: SimulationEngine.farm_send_to_plant())
	bottom_row.add_child(_truck_btn)

	_actions_btn = Button.new()
	_actions_btn.text = "Acciones de Granja"
	_actions_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actions_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_actions_btn.add_theme_font_size_override("font_size", 14)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.16, 0.48, 0.28, 0.94)
	st.border_color = Color(0.42, 0.82, 0.48)
	st.set_border_width_all(1)
	st.set_corner_radius_all(10)
	_actions_btn.add_theme_stylebox_override("normal", st)
	_actions_btn.add_theme_stylebox_override("hover", st)
	_actions_btn.add_theme_stylebox_override("pressed", st)
	_actions_btn.pressed.connect(func() -> void: _open_plot_sheet(_selected_plot))
	bottom_row.add_child(_actions_btn)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var bg: Texture2D = ArtAssets.get_tex("farm_bg")
	if bg != null:
		ArtAssets.draw_tex_cover(self, bg, rect)
		draw_rect(rect, Color(0.05, 0.07, 0.10, 0.42))
	else:
		draw_rect(rect, Color(0.12, 0.18, 0.14))


func refresh(s: GameState) -> void:
	_feed_label.text = "Alimento: %.0f u" % s.feed_stock
	_feed_label.modulate = Color(0.98, 0.40, 0.36) if s.feed_stock < 12.0 else Color(0.95, 0.98, 0.95)
	_soil_label.text = "Suelo: %.0f%% | Acelerado: %s" % [s.soil_health, "ON" if s.use_additives else "OFF"]
	_soil_label.modulate = Color(0.98, 0.48, 0.34) if s.soil_health < 45.0 else Color(0.76, 0.96, 0.56)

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

	_truck_btn.is_loaded = has_pasture and has_free_belt
	_truck_btn.disabled = (not has_pasture) or (not has_free_belt) or (s.money < SimConfig.FARM_SEND_PLANT_COST)
	_truck_btn.queue_redraw()

	for i in range(mini(_plot_tiles.size(), s.farm_plots.size())):
		var tile: PlotTile = _plot_tiles[i]
		var p: Dictionary = s.farm_plots[i]
		tile.plot_type = str(p["type"])
		tile.fertility = float(p["fertility"])
		tile.additives_on = s.use_additives
		tile.sick_cows = s.sanitary_risk >= 48.0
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


class TruckButton extends Button:
	var is_loaded: bool = false

	func _ready() -> void:
		custom_minimum_size = Vector2(126, 56)
		flat = true

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var bg: Color = Color(0.14, 0.18, 0.24, 0.86) if disabled else Color(0.20, 0.38, 0.56, 0.94)
		draw_rect(rect, bg)
		var tex: Texture2D = ArtAssets.get_tex("truck_loaded" if is_loaded else "truck_empty")
		ArtAssets.draw_tex_fit(self, tex, Rect2(6, 4, 58, size.y - 8), Color(0.5, 0.5, 0.55) if disabled else Color.WHITE)
		var font: Font = ThemeDB.fallback_font
		draw_string(font, Vector2(66, 24), "Enviar", HORIZONTAL_ALIGNMENT_LEFT, 58, 13, Color(0.96, 0.98, 1.0))
		draw_string(font, Vector2(66, 42), "-$%d" % int(SimConfig.FARM_SEND_PLANT_COST), HORIZONTAL_ALIGNMENT_LEFT, 58, 12, Color(0.98, 0.86, 0.36))
		draw_rect(rect.grow(-1), Color(0.36, 0.68, 0.92) if not disabled else Color(0.24, 0.28, 0.34), false, 1.5)


class PlotTile extends Button:
	var plot_index: int = 0
	var plot_type: String = "empty"
	var fertility: float = 90.0
	var additives_on: bool = false
	var sick_cows: bool = false
	var is_selected: bool = false
	var _anim_t: float = 0.0

	func _ready() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, 118)
		flat = true

	func _process(delta: float) -> void:
		_anim_t += delta * 2.4
		if plot_type == "pasture" or (plot_type == "crop" and additives_on):
			queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var fert_t: float = clampf(fertility / 100.0, 0.0, 1.0)
		draw_rect(rect, Color(0.08, 0.11, 0.15, 0.78), true)

		var art_rect := Rect2(4, 4, size.x - 8, size.y - 30)

		if plot_type == "forest":
			draw_rect(art_rect, Color(0.10, 0.28, 0.15, 0.85))
			var cx: float = size.x * 0.5
			var cy: float = size.y * 0.42
			for ox in [-24.0, 0.0, 24.0]:
				var oy: float = -6.0 if ox == 0.0 else 6.0
				draw_rect(Rect2(cx + ox - 4, cy + oy + 8, 8, 14), Color(0.38, 0.24, 0.12))
				var tri := PackedVector2Array([
					Vector2(cx + ox, cy + oy - 20),
					Vector2(cx + ox - 16, cy + oy + 10),
					Vector2(cx + ox + 16, cy + oy + 10),
				])
				draw_colored_polygon(tri, Color(0.20, 0.56, 0.26))
		elif plot_type == "empty":
			ArtAssets.draw_tex_fit(self, ArtAssets.get_tex("plot_empty"), art_rect)
		elif plot_type == "crop":
			var key: String = "plot_crop_boosted" if additives_on else "plot_crop"
			ArtAssets.draw_tex_fit(self, ArtAssets.get_tex(key), art_rect)
		elif plot_type == "dead":
			ArtAssets.draw_tex_fit(self, ArtAssets.get_tex("plot_dead"), art_rect)
		elif plot_type == "pasture":
			ArtAssets.draw_tex_fit(self, ArtAssets.get_tex("plot_empty"), art_rect, Color(0.88, 0.92, 0.86))
			var bob: float = sin(_anim_t + float(plot_index)) * 2.5
			var cow_key: String = ("cow_sick_1" if (plot_index % 2 == 0) else "cow_sick_2") if (sick_cows or additives_on) else ("cow_healthy_1" if (plot_index % 2 == 0) else "cow_healthy_2")
			var cow_rect := Rect2(art_rect.position.x + 12, art_rect.position.y + 4 + bob, art_rect.size.x - 24, art_rect.size.y - 6)
			ArtAssets.draw_tex_fit(self, ArtAssets.get_tex(cow_key), cow_rect)

		# Barra de fertilidad
		var bar_w: float = size.x - 16.0
		draw_rect(Rect2(8, size.y - 24, bar_w, 6), Color(0.06, 0.08, 0.10, 0.90))
		var bar_col: Color = Color(0.32, 0.84, 0.42) if fert_t > 0.5 else (Color(0.94, 0.74, 0.20) if fert_t > 0.25 else Color(0.94, 0.28, 0.24))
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
		draw_string(font, Vector2(6, size.y - 6), tag, HORIZONTAL_ALIGNMENT_CENTER, size.x - 12, 11, Color(0.98, 0.98, 1.0))

		var border_col: Color = Color(0.98, 0.82, 0.25) if is_selected else Color(0.28, 0.34, 0.44, 0.85)
		draw_rect(rect.grow(-1.5), border_col, false, 3.0 if is_selected else 1.5)
