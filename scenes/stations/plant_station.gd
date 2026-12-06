class_name PlantStation
extends Control
## Estacion 2 (v1.7): Fondo ilustrado de Planta + operario reactivo + carne fresca/contaminada y cajas.

signal sheet_requested(title: String, subtitle: String, actions: Array)

var _stock_label: Label
var _status_strip: PlantStatusStrip
var _slot_tiles: Array = []
var _actions_btn: Button


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	# Encabezado con operario ilustrado + caja empacada + cinta
	_status_strip = PlantStatusStrip.new()
	vbox.add_child(_status_strip)

	var info_panel := PanelContainer.new()
	var ip_st := StyleBoxFlat.new()
	ip_st.bg_color = Color(0.07, 0.09, 0.13, 0.84)
	ip_st.set_corner_radius_all(8)
	ip_st.set_content_margin_all(6)
	info_panel.add_theme_stylebox_override("panel", ip_st)
	vbox.add_child(info_panel)

	_stock_label = Label.new()
	_stock_label.add_theme_font_size_override("font_size", 13)
	info_panel.add_child(_stock_label)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(grid)

	for i in range(SimConfig.PLANT_SLOT_COUNT):
		var tile := BeltSlotTile.new()
		tile.slot_index = i
		var idx: int = i
		tile.pressed.connect(func() -> void: _on_slot_tapped(idx))
		grid.add_child(tile)
		_slot_tiles.append(tile)

	_actions_btn = Button.new()
	_actions_btn.text = "Acciones de Planta (Acelerar, Limpieza QC, Descartar)"
	_actions_btn.custom_minimum_size = Vector2(0, 52)
	_actions_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actions_btn.add_theme_font_size_override("font_size", 14)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.22, 0.38, 0.60, 0.94)
	st.border_color = Color(0.45, 0.72, 0.96)
	st.set_border_width_all(1)
	st.set_corner_radius_all(10)
	_actions_btn.add_theme_stylebox_override("normal", st)
	_actions_btn.add_theme_stylebox_override("hover", st)
	_actions_btn.add_theme_stylebox_override("pressed", st)
	_actions_btn.pressed.connect(func() -> void: _open_plant_sheet(-1))
	vbox.add_child(_actions_btn)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var bg: Texture2D = ArtAssets.get_tex("plant_bg")
	if bg != null:
		ArtAssets.draw_tex_cover(self, bg, rect)
		draw_rect(rect, Color(0.05, 0.07, 0.10, 0.50))
	else:
		draw_rect(rect, Color(0.14, 0.16, 0.20))


func _on_slot_tapped(idx: int) -> void:
	var s: GameState = SimulationEngine.state
	if idx < 0 or idx >= s.plant_slots.size():
		return
	var st: String = str(s.plant_slots[idx]["state"])
	if st == "healthy":
		SimulationEngine.plant_process_healthy(idx)
	else:
		_open_plant_sheet(idx)


func refresh(s: GameState) -> void:
	var sick_n: int = s.count_sick_slots()
	_stock_label.text = "Combos listos: %.0f  |  Banda: %s  |  Contaminados: %d" % [
		s.processed_units, "TURBO" if s.plant_turbo else "NORMAL", sick_n
	]
	_stock_label.modulate = Color(0.98, 0.44, 0.38) if sick_n > 0 else Color(0.94, 0.96, 0.99)
	_status_strip.turbo_mode = s.plant_turbo
	_status_strip.alert_mode = (sick_n > 0) or s.plant_turbo or (s.sanitary_risk >= 60.0)
	_status_strip.packed_units = int(floorf(s.processed_units))
	_status_strip.queue_redraw()

	for i in range(mini(_slot_tiles.size(), s.plant_slots.size())):
		var tile: BeltSlotTile = _slot_tiles[i]
		tile.slot_state = str(s.plant_slots[i]["state"])
		tile.queue_redraw()


func _open_plant_sheet(focus_slot: int) -> void:
	var s: GameState = SimulationEngine.state
	var sick_idx: int = focus_slot
	if sick_idx < 0 or sick_idx >= s.plant_slots.size() or str(s.plant_slots[sick_idx]["state"]) != "sick":
		sick_idx = -1
		for i in range(s.plant_slots.size()):
			if str(s.plant_slots[i]["state"]) == "sick":
				sick_idx = i
				break

	var actions: Array = []

	if sick_idx >= 0:
		var target: int = sick_idx
		actions.append({
			"icon": "trash",
			"icon_color": Color(0.32, 0.86, 0.52),
			"title": "Descartar lote malo (Lote %d)" % (target + 1),
			"effect": "Elimina contaminacion | -%.0f%% riesgo sanitario" % SimConfig.DISCARD_SICK_RISK_RELIEF,
			"cost_text": "-$%d" % int(SimConfig.DISCARD_SICK_COST),
			"accent": Color(0.18, 0.58, 0.36),
			"disabled": s.money < SimConfig.DISCARD_SICK_COST,
			"callback": func() -> void: SimulationEngine.plant_discard_sick(target),
		})
		actions.append({
			"icon": "warning",
			"icon_color": Color(0.98, 0.72, 0.22),
			"title": "Mezclar lote igual (Atajo sucio)",
			"effect": "+%d combos gratis | +%.0f%% riesgo sanitario!" % [
				int(SimConfig.MIXED_SICK_BURGERS), SimConfig.MIX_SICK_RISK_PENALTY
			],
			"cost_text": "Gratis",
			"accent": Color(0.78, 0.24, 0.22),
			"disabled": false,
			"callback": func() -> void: SimulationEngine.plant_mix_sick(target),
		})
	else:
		actions.append({
			"icon": "trash",
			"icon_color": Color(0.55, 0.60, 0.68),
			"title": "Descartar lote malo",
			"effect": "No hay lotes contaminados en la banda ahora",
			"cost_text": "-$%d" % int(SimConfig.DISCARD_SICK_COST),
			"accent": Color(0.28, 0.32, 0.40),
			"disabled": true,
			"callback": func() -> void: pass,
		})

	actions.append({
		"icon": "bolt",
		"icon_color": Color(0.98, 0.68, 0.20),
		"title": "Acelerar linea (%s)" % ("TURBO ON" if s.plant_turbo else "NORMAL"),
		"effect": "+100%% carne por ciclo | sube riesgo de fallas",
		"cost_text": "$%d/dia" % int(SimConfig.PLANT_TURBO_OPEX),
		"accent": Color(0.78, 0.40, 0.16),
		"disabled": false,
		"callback": func() -> void: SimulationEngine.toggle_plant_turbo(),
	})

	actions.append({
		"icon": "soap",
		"icon_color": Color(0.32, 0.84, 0.72),
		"title": "Limpieza / Control de calidad",
		"effect": "-%.0f%% riesgo sanitario | -15%% presion inspeccion" % SimConfig.PLANT_QC_RISK_RELIEF,
		"cost_text": "-$%d" % int(SimConfig.PLANT_QC_CLEAN_COST),
		"accent": Color(0.18, 0.56, 0.54),
		"disabled": s.money < SimConfig.PLANT_QC_CLEAN_COST,
		"callback": func() -> void: SimulationEngine.plant_run_qc_clean(),
	})

	sheet_requested.emit(
		"Planta de Procesamiento",
		"Combos listos: %.0f | Lotes enfermos: %d" % [s.processed_units, s.count_sick_slots()],
		actions
	)


class PlantStatusStrip extends Control:
	var turbo_mode: bool = false
	var alert_mode: bool = false
	var packed_units: int = 0
	var _offset: float = 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 72)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _process(delta: float) -> void:
		var spd: float = 115.0 if turbo_mode else 46.0
		_offset = fmod(_offset + delta * spd, 28.0)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.10, 0.14, 0.82))
		# Banda animada al centro
		var belt_rect := Rect2(80, size.y * 0.5 - 12, size.x - 160, 24)
		draw_rect(belt_rect, Color(0.18, 0.21, 0.28))
		var x: float = belt_rect.position.x + _offset
		var chevron_col: Color = Color(0.96, 0.56, 0.20) if turbo_mode else Color(0.46, 0.62, 0.84)
		while x < belt_rect.end.x - 10.0:
			draw_line(Vector2(x, belt_rect.position.y + 4), Vector2(x + 9, belt_rect.get_center().y), chevron_col, 2.5)
			draw_line(Vector2(x + 9, belt_rect.get_center().y), Vector2(x, belt_rect.end.y - 4), chevron_col, 2.5)
			x += 28.0

		# Operario a la izquierda
		var op_tex: Texture2D = ArtAssets.get_tex("operator_alert" if alert_mode else "operator_normal")
		ArtAssets.draw_tex_fit(self, op_tex, Rect2(8, 4, 66, size.y - 8))

		# Caja empacada a la derecha
		var box_tex: Texture2D = ArtAssets.get_tex("box_packed")
		ArtAssets.draw_tex_fit(self, box_tex, Rect2(size.x - 74, 4, 66, size.y - 8))


class BeltSlotTile extends Button:
	var slot_index: int = 0
	var slot_state: String = "empty"
	var _t: float = 0.0

	func _ready() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, 122)
		flat = true

	func _process(delta: float) -> void:
		_t += delta * 5.0
		if slot_state == "sick":
			queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var art_rect := Rect2(12, 8, size.x - 24, size.y - 34)
		var font: Font = ThemeDB.fallback_font

		if slot_state == "empty":
			draw_rect(rect, Color(0.09, 0.11, 0.15, 0.72))
			draw_rect(rect.grow(-6), Color(0.28, 0.34, 0.44, 0.8), false, 2.0)
			draw_string(font, Vector2(8, size.y * 0.54), "BANDA LIBRE", HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 13, Color(0.60, 0.66, 0.76))
			return

		if slot_state == "healthy":
			draw_rect(rect, Color(0.10, 0.26, 0.18, 0.86))
			ArtAssets.draw_tex_fit(self, ArtAssets.get_tex("meat_fresh"), art_rect)
			draw_string(font, Vector2(8, size.y - 10), "CARNE FRESCA - Toca +%d" % int(SimConfig.HEALTHY_BATCH_BURGERS), HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 12, Color(0.88, 0.99, 0.90))
			draw_rect(rect.grow(-2), Color(0.32, 0.80, 0.50), false, 2.5)
		else:
			var flash: float = 0.5 + 0.5 * sin(_t)
			var bg: Color = Color(0.38, 0.10, 0.12, 0.88).lerp(Color(0.62, 0.14, 0.16, 0.94), flash)
			draw_rect(rect, bg)
			ArtAssets.draw_tex_fit(self, ArtAssets.get_tex("meat_contaminated"), art_rect)
			draw_string(font, Vector2(8, size.y - 10), "CONTAMINADO! TOCA", HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 12, Color(1.0, 0.92, 0.70))
			draw_rect(rect.grow(-2), Color(0.98, 0.34, 0.28), false, 3.5)
