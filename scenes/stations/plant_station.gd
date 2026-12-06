class_name PlantStation
extends VBoxContainer
## Estacion 2 (v1.6): Banda transportadora 2D + Bottom Sheet de control de planta.

signal sheet_requested(title: String, subtitle: String, actions: Array)

var _stock_label: Label
var _belt_bg: BeltHeader
var _slot_tiles: Array = []
var _actions_btn: Button


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)

	_stock_label = Label.new()
	_stock_label.add_theme_font_size_override("font_size", 14)
	add_child(_stock_label)

	_belt_bg = BeltHeader.new()
	add_child(_belt_bg)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)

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
	st.bg_color = Color(0.24, 0.36, 0.56)
	st.set_corner_radius_all(10)
	st.set_content_margin_all(8)
	_actions_btn.add_theme_stylebox_override("normal", st)
	_actions_btn.add_theme_stylebox_override("hover", st)
	_actions_btn.add_theme_stylebox_override("pressed", st)
	_actions_btn.pressed.connect(func() -> void: _open_plant_sheet(-1))
	add_child(_actions_btn)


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
	_stock_label.text = "Combos listos: %.0f  |  Banda: %s  |  Enfermos: %d" % [
		s.processed_units, "TURBO" if s.plant_turbo else "NORMAL", sick_n
	]
	_stock_label.modulate = Color(0.98, 0.42, 0.36) if sick_n > 0 else Color(0.92, 0.95, 0.98)
	_belt_bg.turbo_mode = s.plant_turbo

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


class BeltHeader extends Control:
	var turbo_mode: bool = false
	var _offset: float = 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 24)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _process(delta: float) -> void:
		var spd: float = 110.0 if turbo_mode else 45.0
		_offset = fmod(_offset + delta * spd, 28.0)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.18, 0.23))
		var x: float = -28.0 + _offset
		var chevron_col: Color = Color(0.95, 0.56, 0.22) if turbo_mode else Color(0.42, 0.52, 0.68)
		while x < size.x + 28.0:
			draw_line(Vector2(x, 4), Vector2(x + 10, size.y * 0.5), chevron_col, 2.5)
			draw_line(Vector2(x + 10, size.y * 0.5), Vector2(x, size.y - 4), chevron_col, 2.5)
			x += 28.0


class BeltSlotTile extends Button:
	var slot_index: int = 0
	var slot_state: String = "empty"
	var _t: float = 0.0

	func _ready() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, 128)
		flat = true

	func _process(delta: float) -> void:
		_t += delta * 5.0
		if slot_state == "sick":
			queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.44

		if slot_state == "empty":
			draw_rect(rect, Color(0.14, 0.16, 0.21))
			draw_rect(rect.grow(-6), Color(0.24, 0.28, 0.36), false, 2.0)
			draw_string(ThemeDB.fallback_font, Vector2(8, cy + 5), "BANDA LIBRE", HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 13, Color(0.50, 0.56, 0.66))
			return

		if slot_state == "healthy":
			draw_rect(rect, Color(0.14, 0.32, 0.24))
			draw_rect(Rect2(cx - 34, cy - 22, 68, 42), Color(0.86, 0.42, 0.38))
			draw_rect(Rect2(cx - 24, cy - 12, 48, 22), Color(0.96, 0.88, 0.84))
			draw_circle(Vector2(cx, cy - 1), 7.0, Color(0.22, 0.72, 0.38))
			draw_string(ThemeDB.fallback_font, Vector2(8, size.y - 12), "SANO - Toca +%d" % int(SimConfig.HEALTHY_BATCH_BURGERS), HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 13, Color(0.85, 0.98, 0.88))
			draw_rect(rect.grow(-2), Color(0.32, 0.76, 0.48), false, 2.5)
		else:
			var flash: float = 0.5 + 0.5 * sin(_t)
			var bg: Color = Color(0.38, 0.12, 0.14).lerp(Color(0.58, 0.16, 0.18), flash)
			draw_rect(rect, bg)
			var tri := PackedVector2Array([
				Vector2(cx, cy - 28),
				Vector2(cx - 30, cy + 20),
				Vector2(cx + 30, cy + 20),
			])
			draw_colored_polygon(tri, Color(0.95, 0.78, 0.18))
			draw_string(ThemeDB.fallback_font, Vector2(cx - 8, cy + 12), "!", HORIZONTAL_ALIGNMENT_CENTER, 16, 26, Color(0.12, 0.08, 0.08))
			draw_string(ThemeDB.fallback_font, Vector2(8, size.y - 12), "LOTE MALO! TOCA", HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 13, Color(1.0, 0.92, 0.72))
			draw_rect(rect.grow(-2), Color(0.98, 0.32, 0.28), false, 3.5)
