class_name PlantStation
extends VBoxContainer
## Estacion 2 (v1.5): Banda transportadora 2D interactiva con lotes sanos y enfermos.

var _selected_slot: int = -1
var _stock_label: Label
var _turbo_btn: Button
var _belt_bg: BeltHeader
var _slot_tiles: Array = []
var _action_box: HBoxContainer


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)

	# Barra superior compacta
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	add_child(top_row)

	_stock_label = Label.new()
	_stock_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stock_label.add_theme_font_size_override("font_size", 15)
	top_row.add_child(_stock_label)

	_turbo_btn = _make_btn("Banda: NORMAL", Color(0.22, 0.28, 0.38))
	_turbo_btn.custom_minimum_size = Vector2(160, 38)
	_turbo_btn.pressed.connect(func() -> void: SimulationEngine.toggle_plant_turbo())
	top_row.add_child(_turbo_btn)

	# Banda animada superior decorativa
	_belt_bg = BeltHeader.new()
	add_child(_belt_bg)

	# 4 lotes tactiles sobre la linea de procesamiento (2x2 grande)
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

	# Panel de decision rapida para lotes enfermos
	_action_box = HBoxContainer.new()
	_action_box.add_theme_constant_override("separation", 8)
	_action_box.custom_minimum_size = Vector2(0, 56)
	add_child(_action_box)


func _on_slot_tapped(idx: int) -> void:
	var s: GameState = SimulationEngine.state
	if idx < 0 or idx >= s.plant_slots.size():
		return
	var st: String = str(s.plant_slots[idx]["state"])
	if st == "healthy":
		SimulationEngine.plant_process_healthy(idx)
	elif st == "sick":
		_selected_slot = idx
		refresh(s)


func refresh(s: GameState) -> void:
	_stock_label.text = "Combos listos: %.0f  |  Enfermos: %d" % [s.processed_units, s.count_sick_slots()]
	_belt_bg.turbo_mode = s.plant_turbo

	if s.plant_turbo:
		_turbo_btn.text = "Banda: TURBO (x2)"
		_style_btn(_turbo_btn, Color(0.76, 0.36, 0.16))
	else:
		_turbo_btn.text = "Banda: NORMAL"
		_style_btn(_turbo_btn, Color(0.22, 0.28, 0.38))

	# Auto-seleccionar el primer lote enfermo si existe
	if _selected_slot < 0 or _selected_slot >= s.plant_slots.size() or str(s.plant_slots[_selected_slot]["state"]) != "sick":
		_selected_slot = -1
		for i in range(s.plant_slots.size()):
			if str(s.plant_slots[i]["state"]) == "sick":
				_selected_slot = i
				break

	for i in range(mini(_slot_tiles.size(), s.plant_slots.size())):
		var tile: BeltSlotTile = _slot_tiles[i]
		tile.slot_state = str(s.plant_slots[i]["state"])
		tile.is_selected = (i == _selected_slot)
		tile.queue_redraw()

	_rebuild_actions(s)


func _rebuild_actions(s: GameState) -> void:
	for child in _action_box.get_children():
		child.queue_free()

	if _selected_slot >= 0 and _selected_slot < s.plant_slots.size() and str(s.plant_slots[_selected_slot]["state"]) == "sick":
		var idx: int = _selected_slot
		var discard_btn := _make_btn("Descartar Lote\n(-$%d | -%.0f Riesgo)" % [
			int(SimConfig.DISCARD_SICK_COST), SimConfig.DISCARD_SICK_RISK_RELIEF
		], Color(0.18, 0.56, 0.34))
		discard_btn.disabled = s.money < SimConfig.DISCARD_SICK_COST
		discard_btn.pressed.connect(func() -> void: SimulationEngine.plant_discard_sick(idx))
		_action_box.add_child(discard_btn)

		var mix_btn := _make_btn("Mezclar Igual!\n(+%d Combos | +%.0f Riesgo)" % [
			int(SimConfig.MIXED_SICK_BURGERS), SimConfig.MIX_SICK_RISK_PENALTY
		], Color(0.76, 0.22, 0.22))
		mix_btn.pressed.connect(func() -> void: SimulationEngine.plant_mix_sick(idx))
		_action_box.add_child(mix_btn)
	else:
		var hint := Label.new()
		hint.text = "Toca cualquier lote SANO para procesarlo al instante. Vigila los lotes ENFERMOS!"
		hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_font_size_override("font_size", 12)
		hint.modulate = Color(0.75, 0.80, 0.88)
		_action_box.add_child(hint)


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


class BeltHeader extends Control:
	var turbo_mode: bool = false
	var _offset: float = 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 26)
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
			draw_line(Vector2(x, 5), Vector2(x + 10, size.y * 0.5), chevron_col, 2.5)
			draw_line(Vector2(x + 10, size.y * 0.5), Vector2(x, size.y - 5), chevron_col, 2.5)
			x += 28.0


class BeltSlotTile extends Button:
	var slot_index: int = 0
	var slot_state: String = "empty"
	var is_selected: bool = false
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
			# Caja / lote de carne sana
			draw_rect(Rect2(cx - 34, cy - 22, 68, 42), Color(0.86, 0.42, 0.38))
			draw_rect(Rect2(cx - 24, cy - 12, 48, 22), Color(0.96, 0.88, 0.84))
			draw_circle(Vector2(cx, cy - 1), 7.0, Color(0.22, 0.72, 0.38))
			draw_string(ThemeDB.fallback_font, Vector2(8, size.y - 12), "SANO - Toca +%d" % int(SimConfig.HEALTHY_BATCH_BURGERS), HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 13, Color(0.85, 0.98, 0.88))
			draw_rect(rect.grow(-2), Color(0.32, 0.76, 0.48), false, 2.5)
		else:
			var flash: float = 0.5 + 0.5 * sin(_t)
			var bg: Color = Color(0.38, 0.12, 0.14).lerp(Color(0.58, 0.16, 0.18), flash)
			draw_rect(rect, bg)
			# Triangulo de peligro + rostro enfermo
			var tri := PackedVector2Array([
				Vector2(cx, cy - 28),
				Vector2(cx - 30, cy + 20),
				Vector2(cx + 30, cy + 20),
			])
			draw_colored_polygon(tri, Color(0.95, 0.78, 0.18))
			draw_string(ThemeDB.fallback_font, Vector2(cx - 8, cy + 12), "!", HORIZONTAL_ALIGNMENT_CENTER, 16, 26, Color(0.12, 0.08, 0.08))
			draw_string(ThemeDB.fallback_font, Vector2(8, size.y - 12), "LOTE ENFERMO! TOCA", HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 13, Color(1.0, 0.92, 0.72))
			var bcol: Color = Color(1.0, 0.88, 0.25) if is_selected else Color(0.98, 0.32, 0.28)
			draw_rect(rect.grow(-2), bcol, false, 3.5)
