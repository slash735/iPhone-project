class_name PlantStation
extends Control
## Estacion 2 (v1.9): Planta de procesamiento a pantalla completa sobre plant_bg.jpg
## con operario tactil, banda animada, 4 lotes y controles rapidos estilo arcade.

signal sheet_requested(title: String, subtitle: String, actions: Array)

var _status_strip: PlantStatusStrip
var _slot_tiles: Array = []
var _turbo_pill: Button
var _qc_pill: Button


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_top", 104)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	# Franja interactiva de operario + cinta + caja empacada (tocarla abre menu Planta)
	_status_strip = PlantStatusStrip.new()
	_status_strip.pressed.connect(func() -> void: _open_plant_sheet(-1))
	vbox.add_child(_status_strip)

	# 4 Lotes de carne sobre la banda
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

	# Controles rapidos inferiores (>= 52px)
	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 8)
	bottom_row.custom_minimum_size = Vector2(0, 54)
	vbox.add_child(bottom_row)

	_turbo_pill = _make_pill("Linea: NORMAL", Color(0.24, 0.36, 0.56, 0.94))
	_turbo_pill.pressed.connect(func() -> void: SimulationEngine.toggle_plant_turbo())
	bottom_row.add_child(_turbo_pill)

	_qc_pill = _make_pill("Limpieza QC -$%d" % int(SimConfig.PLANT_QC_CLEAN_COST), Color(0.16, 0.54, 0.52, 0.94))
	_qc_pill.pressed.connect(func() -> void: SimulationEngine.plant_run_qc_clean())
	bottom_row.add_child(_qc_pill)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var bg: Texture2D = ArtAssets.get_tex("plant_bg")
	if bg != null:
		ArtAssets.draw_tex_cover(self, bg, rect)
		draw_rect(rect, Color(0.04, 0.06, 0.09, 0.32))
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
	_status_strip.turbo_mode = s.plant_turbo
	_status_strip.alert_mode = (sick_n > 0) or s.plant_turbo or (s.sanitary_risk >= 60.0)
	_status_strip.packed_units = int(floorf(s.processed_units))
	_status_strip.queue_redraw()

	_turbo_pill.text = "Linea: TURBO (x2)" if s.plant_turbo else "Linea: NORMAL"
	_style_pill(_turbo_pill, Color(0.82, 0.32, 0.12, 0.96) if s.plant_turbo else Color(0.24, 0.36, 0.56, 0.94))
	_qc_pill.disabled = s.money < SimConfig.PLANT_QC_CLEAN_COST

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
		"Combos listos: %.0f | Lotes contaminados: %d" % [s.processed_units, s.count_sick_slots()],
		actions
	)


func _make_pill(txt: String, bg: Color) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 13)
	_style_pill(btn, bg)
	return btn


func _style_pill(btn: Button, bg: Color) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = Color(0.98, 0.84, 0.22)
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	st.set_content_margin_all(6)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("pressed", st)


class PlantStatusStrip extends Button:
	var turbo_mode: bool = false
	var alert_mode: bool = false
	var packed_units: int = 0
	var _offset: float = 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 96)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flat = true

	func _process(delta: float) -> void:
		var spd: float = 115.0 if turbo_mode else 46.0
		_offset = fmod(_offset + delta * spd, 28.0)
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color(0.08, 0.10, 0.14, 0.72))
		var belt_rect := Rect2(92, size.y * 0.5 - 14, size.x - 184, 28)
		draw_rect(belt_rect, Color(0.18, 0.22, 0.28))
		var x: float = belt_rect.position.x + _offset
		var chevron_col: Color = Color(0.98, 0.56, 0.18) if turbo_mode else Color(0.46, 0.66, 0.90)
		while x < belt_rect.end.x - 10.0:
			draw_line(Vector2(x, belt_rect.position.y + 4), Vector2(x + 10, belt_rect.get_center().y), chevron_col, 2.5)
			draw_line(Vector2(x + 10, belt_rect.get_center().y), Vector2(x, belt_rect.end.y - 4), chevron_col, 2.5)
			x += 28.0

		var op_tex: Texture2D = ArtAssets.get_tex("operator_alert" if alert_mode else "operator_normal")
		ArtAssets.draw_tex_fit(self, op_tex, Rect2(8, 4, 80, size.y - 8))

		var box_tex: Texture2D = ArtAssets.get_tex("box_packed")
		ArtAssets.draw_tex_fit(self, box_tex, Rect2(size.x - 88, 4, 80, size.y - 8))
		draw_string(ThemeDB.fallback_font, Vector2(size.x - 88, size.y - 6), "%d u" % packed_units, HORIZONTAL_ALIGNMENT_CENTER, 80.0, 11, Color(1.0, 0.92, 0.36))
		draw_rect(rect.grow(-1), Color(0.98, 0.84, 0.22, 0.70), false, 2.0)


class BeltSlotTile extends Button:
	var slot_index: int = 0
	var slot_state: String = "empty"
	var _t: float = 0.0

	func _ready() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, 148)
		flat = true

	func _process(delta: float) -> void:
		_t += delta * 5.0
		if slot_state == "sick":
			queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var art_rect := Rect2(14, 10, size.x - 28, size.y - 38)
		var font: Font = ThemeDB.fallback_font

		if slot_state == "empty":
			draw_rect(rect, Color(0.08, 0.10, 0.14, 0.56))
			draw_rect(rect.grow(-6), Color(0.45, 0.52, 0.64, 0.65), false, 2.0)
			draw_string(font, Vector2(8, size.y * 0.54), "BANDA LIBRE", HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 13, Color(0.75, 0.80, 0.88))
			return

		if slot_state == "healthy":
			draw_rect(rect, Color(0.10, 0.30, 0.18, 0.80))
			ArtAssets.draw_tex_fit(self, ArtAssets.get_tex("meat_fresh"), art_rect)
			draw_rect(Rect2(6, size.y - 24, size.x - 12, 18), Color(0.10, 0.44, 0.22, 0.90))
			draw_string(font, Vector2(8, size.y - 11), "FRESCA - Toca +%d" % int(SimConfig.HEALTHY_BATCH_BURGERS), HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 12, Color.WHITE)
			draw_rect(rect.grow(-2), Color(0.32, 0.86, 0.50), false, 2.5)
		else:
			var flash: float = 0.5 + 0.5 * sin(_t)
			var bg: Color = Color(0.46, 0.08, 0.10, 0.86).lerp(Color(0.72, 0.12, 0.14, 0.94), flash)
			draw_rect(rect, bg)
			ArtAssets.draw_tex_fit(self, ArtAssets.get_tex("meat_contaminated"), art_rect)
			draw_rect(Rect2(6, size.y - 24, size.x - 12, 18), Color(0.68, 0.08, 0.08, 0.95))
			draw_string(font, Vector2(8, size.y - 11), "CONTAMINADO! TOCA", HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 12, Color(1.0, 0.94, 0.50))
			draw_rect(rect.grow(-2), Color(1.0, 0.84, 0.22), false, 3.5)
