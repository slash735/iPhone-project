class_name CorporateStation
extends VBoxContainer
## Estacion 4 (v1.5): Sala de juntas 2D con 4 acciones ejecutivas directas de 1 toque.

var _finance_label: Label
var _heat_label: Label
var _heat_bar: ProgressBar
var _mkt_tile: CorpActionTile
var _audit_tile: CorpActionTile
var _lobby_tile: CorpActionTile
var _green_tile: CorpActionTile


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)

	# Resumen financiero y termometro de inspeccion
	var top_box := VBoxContainer.new()
	top_box.add_theme_constant_override("separation", 4)
	add_child(top_box)

	_finance_label = Label.new()
	_finance_label.add_theme_font_size_override("font_size", 13)
	_finance_label.modulate = Color(0.84, 0.90, 0.96)
	top_box.add_child(_finance_label)

	var heat_row := HBoxContainer.new()
	top_box.add_child(heat_row)

	var h_title := Label.new()
	h_title.text = "Presion de Inspeccion Sanitaria"
	h_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_title.add_theme_font_size_override("font_size", 12)
	h_title.modulate = Color(0.95, 0.72, 0.45)
	heat_row.add_child(h_title)

	_heat_label = Label.new()
	_heat_label.add_theme_font_size_override("font_size", 12)
	heat_row.add_child(_heat_label)

	_heat_bar = ProgressBar.new()
	_heat_bar.min_value = 0.0
	_heat_bar.max_value = 100.0
	_heat_bar.show_percentage = false
	_heat_bar.custom_minimum_size = Vector2(0, 14)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.10, 0.14)
	bg.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.94, 0.46, 0.18)
	fill.set_corner_radius_all(4)
	_heat_bar.add_theme_stylebox_override("background", bg)
	_heat_bar.add_theme_stylebox_override("fill", fill)
	top_box.add_child(_heat_bar)

	# Cuadricula 2x2 de departamentos interactivos
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)

	_mkt_tile = CorpActionTile.new()
	_mkt_tile.icon_kind = "tv"
	_mkt_tile.accent = Color(0.22, 0.56, 0.88)
	_mkt_tile.pressed.connect(func() -> void: SimulationEngine.toggle_marketing())
	grid.add_child(_mkt_tile)

	_audit_tile = CorpActionTile.new()
	_audit_tile.icon_kind = "clean"
	_audit_tile.accent = Color(0.20, 0.68, 0.44)
	_audit_tile.title_txt = "Limpieza Sanitaria"
	_audit_tile.sub_txt = "-$%d | -%.0f Riesgo" % [int(SimConfig.SANITARY_AUDIT_COST), SimConfig.SANITARY_AUDIT_RISK_RELIEF]
	_audit_tile.pressed.connect(func() -> void: SimulationEngine.run_sanitary_audit())
	grid.add_child(_audit_tile)

	_lobby_tile = CorpActionTile.new()
	_lobby_tile.icon_kind = "lobby"
	_lobby_tile.accent = Color(0.82, 0.44, 0.18)
	_lobby_tile.title_txt = "Lobby Politico"
	_lobby_tile.sub_txt = "-$%d | -%.0f Presion | -%.0f Rep" % [
		int(SimConfig.LOBBY_BRIBE_COST), SimConfig.LOBBY_HEAT_RELIEF, SimConfig.LOBBY_REP_HIT
	]
	_lobby_tile.pressed.connect(func() -> void: SimulationEngine.run_lobby_bribe())
	grid.add_child(_lobby_tile)

	_green_tile = CorpActionTile.new()
	_green_tile.icon_kind = "eco"
	_green_tile.accent = Color(0.44, 0.74, 0.26)
	_green_tile.title_txt = "Campana 'Eco'"
	_green_tile.sub_txt = "-$%d | +%.0f Reputacion" % [int(SimConfig.GREENWASH_COST), SimConfig.GREENWASH_REP_GAIN]
	_green_tile.pressed.connect(func() -> void: SimulationEngine.run_greenwash_campaign())
	grid.add_child(_green_tile)


func refresh(s: GameState) -> void:
	_finance_label.text = "Ultimo dia: Ingresos $%d  |  Gastos (OPEX) $%d" % [
		int(roundf(s.last_revenue)), int(roundf(s.last_opex))
	]
	_heat_label.text = "%.0f%%" % s.inspection_heat
	_heat_bar.value = s.inspection_heat

	_mkt_tile.is_active = s.marketing_active
	_mkt_tile.title_txt = "TV / Redes: ON" if s.marketing_active else "TV / Redes: OFF"
	_mkt_tile.sub_txt = "$%d/dia | +Demanda" % int(SimConfig.MARKETING_DAILY_OPEX)
	_mkt_tile.queue_redraw()

	_audit_tile.disabled = s.money < SimConfig.SANITARY_AUDIT_COST
	_audit_tile.queue_redraw()
	_lobby_tile.disabled = s.money < SimConfig.LOBBY_BRIBE_COST
	_lobby_tile.queue_redraw()
	_green_tile.disabled = s.money < SimConfig.GREENWASH_COST
	_green_tile.queue_redraw()


class CorpActionTile extends Button:
	var icon_kind: String = "tv"
	var title_txt: String = ""
	var sub_txt: String = ""
	var accent: Color = Color(0.25, 0.55, 0.85)
	var is_active: bool = false

	func _ready() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, 148)
		flat = true

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var bg: Color = accent.darkened(0.55) if is_active else Color(0.15, 0.18, 0.25)
		if disabled:
			bg = Color(0.11, 0.13, 0.17)
		draw_rect(rect, bg)

		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.36
		var col: Color = accent.darkened(0.4) if disabled else accent

		if icon_kind == "tv":
			draw_rect(Rect2(cx - 26, cy - 18, 52, 34), col)
			draw_rect(Rect2(cx - 20, cy - 12, 40, 22), Color(0.92, 0.96, 1.0) if is_active else Color(0.18, 0.22, 0.28))
			draw_line(Vector2(cx - 8, cy - 18), Vector2(cx - 16, cy - 28), col, 2.5)
			draw_line(Vector2(cx + 8, cy - 18), Vector2(cx + 16, cy - 28), col, 2.5)
		elif icon_kind == "clean":
			draw_circle(Vector2(cx, cy), 22.0, col)
			draw_rect(Rect2(cx - 5, cy - 13, 10, 26), Color(0.96, 0.98, 0.98))
			draw_rect(Rect2(cx - 13, cy - 5, 26, 10), Color(0.96, 0.98, 0.98))
		elif icon_kind == "lobby":
			draw_rect(Rect2(cx - 26, cy - 16, 52, 34), col)
			draw_line(Vector2(cx - 26, cy - 16), Vector2(cx, cy + 4), Color(0.98, 0.92, 0.78), 2.5)
			draw_line(Vector2(cx + 26, cy - 16), Vector2(cx, cy + 4), Color(0.98, 0.92, 0.78), 2.5)
			draw_circle(Vector2(cx, cy + 4), 6.0, Color(0.96, 0.78, 0.22))
		else:
			draw_circle(Vector2(cx - 6, cy + 2), 16.0, col)
			draw_circle(Vector2(cx + 10, cy - 6), 14.0, col.lightened(0.2))
			draw_line(Vector2(cx - 14, cy + 16), Vector2(cx + 12, cy - 10), Color(0.92, 0.98, 0.88), 2.5)

		var font: Font = ThemeDB.fallback_font
		var txt_col: Color = Color(0.55, 0.58, 0.64) if disabled else Color(0.96, 0.97, 1.0)
		draw_string(font, Vector2(8, size.y - 34), title_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 14, txt_col)
		draw_string(font, Vector2(8, size.y - 14), sub_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 11, Color(0.76, 0.82, 0.90))

		var bcol: Color = accent if is_active else Color(0.24, 0.28, 0.36)
		draw_rect(rect.grow(-1.5), bcol, false, 3.0 if is_active else 1.5)
