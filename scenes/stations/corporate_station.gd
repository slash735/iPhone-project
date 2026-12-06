class_name CorporateStation
extends Control
## Estacion 4 (v1.7): Fondo ilustrado de Oficina HQ + tarjetas de Marketing, PR y Lobbying.

signal sheet_requested(title: String, subtitle: String, actions: Array)

var _finance_label: Label
var _heat_label: Label
var _heat_bar: ProgressBar
var _mkt_tile: CorpDeskTile
var _pr_tile: CorpDeskTile
var _lobby_tile: CorpDeskTile
var _audit_tile: CorpDeskTile
var _actions_btn: Button


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	var top_panel := PanelContainer.new()
	var top_st := StyleBoxFlat.new()
	top_st.bg_color = Color(0.07, 0.09, 0.13, 0.84)
	top_st.set_corner_radius_all(8)
	top_st.set_content_margin_all(8)
	top_panel.add_theme_stylebox_override("panel", top_st)
	vbox.add_child(top_panel)

	var top_box := VBoxContainer.new()
	top_box.add_theme_constant_override("separation", 4)
	top_panel.add_child(top_box)

	_finance_label = Label.new()
	_finance_label.add_theme_font_size_override("font_size", 13)
	_finance_label.modulate = Color(0.90, 0.94, 0.98)
	top_box.add_child(_finance_label)

	var heat_row := HBoxContainer.new()
	top_box.add_child(heat_row)

	var h_title := Label.new()
	h_title.text = "Presion de Inspeccion Sanitaria"
	h_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_title.add_theme_font_size_override("font_size", 12)
	h_title.modulate = Color(0.98, 0.74, 0.44)
	heat_row.add_child(h_title)

	_heat_label = Label.new()
	_heat_label.add_theme_font_size_override("font_size", 12)
	heat_row.add_child(_heat_label)

	_heat_bar = ProgressBar.new()
	_heat_bar.min_value = 0.0
	_heat_bar.max_value = 100.0
	_heat_bar.show_percentage = false
	_heat_bar.custom_minimum_size = Vector2(0, 12)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.10, 0.14)
	bg.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.94, 0.46, 0.18)
	fill.set_corner_radius_all(4)
	_heat_bar.add_theme_stylebox_override("background", bg)
	_heat_bar.add_theme_stylebox_override("fill", fill)
	top_box.add_child(_heat_bar)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(grid)

	_mkt_tile = _create_tile("megaphone", Color(0.24, 0.60, 0.94), "Marketing", "$60/dia | +Demanda")
	_mkt_tile.pressed.connect(_open_corp_sheet)
	grid.add_child(_mkt_tile)

	_pr_tile = _create_tile("handshake", Color(0.32, 0.80, 0.46), "Relaciones Publicas", "-$%d | +%.0f%% Rep" % [
		int(SimConfig.GREENWASH_COST), SimConfig.GREENWASH_REP_GAIN
	])
	_pr_tile.pressed.connect(_open_corp_sheet)
	grid.add_child(_pr_tile)

	_lobby_tile = _create_tile("briefcase", Color(0.88, 0.48, 0.20), "Lobbying", "-$%d | -%.0f%% Presion" % [
		int(SimConfig.LOBBY_BRIBE_COST), SimConfig.LOBBY_HEAT_RELIEF
	])
	_lobby_tile.pressed.connect(_open_corp_sheet)
	grid.add_child(_lobby_tile)

	_audit_tile = _create_tile("soap", Color(0.26, 0.78, 0.72), "Auditoria Global", "-$%d | -%.0f%% Riesgo" % [
		int(SimConfig.SANITARY_AUDIT_COST), SimConfig.SANITARY_AUDIT_RISK_RELIEF
	])
	_audit_tile.pressed.connect(_open_corp_sheet)
	grid.add_child(_audit_tile)

	_actions_btn = Button.new()
	_actions_btn.text = "Acciones Corporativas (Marketing, PR, Lobbying)"
	_actions_btn.custom_minimum_size = Vector2(0, 52)
	_actions_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actions_btn.add_theme_font_size_override("font_size", 14)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.28, 0.26, 0.56, 0.94)
	st.border_color = Color(0.62, 0.56, 0.94)
	st.set_border_width_all(1)
	st.set_corner_radius_all(10)
	_actions_btn.add_theme_stylebox_override("normal", st)
	_actions_btn.add_theme_stylebox_override("hover", st)
	_actions_btn.add_theme_stylebox_override("pressed", st)
	_actions_btn.pressed.connect(_open_corp_sheet)
	vbox.add_child(_actions_btn)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var bg: Texture2D = ArtAssets.get_tex("corporate_bg")
	if bg != null:
		ArtAssets.draw_tex_cover(self, bg, rect)
		draw_rect(rect, Color(0.05, 0.06, 0.10, 0.45))
	else:
		draw_rect(rect, Color(0.12, 0.13, 0.18))


func _create_tile(icon_key: String, accent: Color, title_s: String, sub_s: String) -> CorpDeskTile:
	var t := CorpDeskTile.new()
	t.icon_key = icon_key
	t.accent = accent
	t.title_txt = title_s
	t.sub_txt = sub_s
	return t


func refresh(s: GameState) -> void:
	_finance_label.text = "Ultimo dia: Ingresos $%d  |  Gastos (OPEX) $%d" % [
		int(roundf(s.last_revenue)), int(roundf(s.last_opex))
	]
	_heat_label.text = "%.0f%%" % s.inspection_heat
	_heat_bar.value = s.inspection_heat

	_mkt_tile.is_active = s.marketing_active
	_mkt_tile.title_txt = "Marketing: ON" if s.marketing_active else "Marketing: OFF"
	_mkt_tile.queue_redraw()
	_pr_tile.queue_redraw()
	_lobby_tile.queue_redraw()
	_audit_tile.queue_redraw()


func _open_corp_sheet() -> void:
	var s: GameState = SimulationEngine.state
	var actions: Array = [
		{
			"icon": "megaphone",
			"icon_color": Color(0.28, 0.66, 0.98),
			"title": "Campana de Marketing (%s)" % ("ACTIVA" if s.marketing_active else "APAGADA"),
			"effect": "+22 demanda diaria de clientes en el local",
			"cost_text": "$%d/dia" % int(SimConfig.MARKETING_DAILY_OPEX),
			"accent": Color(0.20, 0.52, 0.84),
			"disabled": false,
			"callback": func() -> void: SimulationEngine.toggle_marketing(),
		},
		{
			"icon": "handshake",
			"icon_color": Color(0.36, 0.86, 0.50),
			"title": "Relaciones Publicas / Control de danos",
			"effect": "+%.0f%% reputacion inmediata tras crisis" % SimConfig.GREENWASH_REP_GAIN,
			"cost_text": "-$%d" % int(SimConfig.GREENWASH_COST),
			"accent": Color(0.20, 0.62, 0.36),
			"disabled": s.money < SimConfig.GREENWASH_COST,
			"callback": func() -> void: SimulationEngine.run_greenwash_campaign(),
		},
		{
			"icon": "briefcase",
			"icon_color": Color(0.94, 0.56, 0.24),
			"title": "Lobbying / Acuerdo bajo la mesa",
			"effect": "-%.0f%% presion de inspeccion | -%.0f%% reputacion" % [
				SimConfig.LOBBY_HEAT_RELIEF, SimConfig.LOBBY_REP_HIT
			],
			"cost_text": "-$%d" % int(SimConfig.LOBBY_BRIBE_COST),
			"accent": Color(0.76, 0.38, 0.16),
			"disabled": s.money < SimConfig.LOBBY_BRIBE_COST,
			"callback": func() -> void: SimulationEngine.run_lobby_bribe(),
		},
		{
			"icon": "soap",
			"icon_color": Color(0.30, 0.84, 0.78),
			"title": "Auditoria Sanitaria Global",
			"effect": "-%.0f%% riesgo sanitario | -25%% presion inspeccion" % SimConfig.SANITARY_AUDIT_RISK_RELIEF,
			"cost_text": "-$%d" % int(SimConfig.SANITARY_AUDIT_COST),
			"accent": Color(0.18, 0.54, 0.56),
			"disabled": s.money < SimConfig.SANITARY_AUDIT_COST,
			"callback": func() -> void: SimulationEngine.run_sanitary_audit(),
		},
	]
	sheet_requested.emit(
		"Corporativo / HQ",
		"Reputacion: %.0f%% | Presion inspeccion: %.0f%%" % [s.reputation, s.inspection_heat],
		actions
	)


class CorpDeskTile extends Button:
	var icon_key: String = "megaphone"
	var title_txt: String = ""
	var sub_txt: String = ""
	var accent: Color = Color(0.25, 0.55, 0.85)
	var is_active: bool = false
	var _icon: IconBadge

	func _ready() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, 120)
		flat = true

		_icon = IconBadge.new()
		_icon.custom_minimum_size = Vector2(44, 44)
		_icon.icon_name = icon_key
		_icon.icon_color = accent
		_icon.show_bg = true
		_icon.bg_color = Color(0.10, 0.12, 0.17)
		_icon.anchor_left = 0.5
		_icon.anchor_right = 0.5
		_icon.anchor_top = 0.34
		_icon.anchor_bottom = 0.34
		_icon.offset_left = -22
		_icon.offset_right = 22
		_icon.offset_top = -22
		_icon.offset_bottom = 22
		add_child(_icon)

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var bg: Color = Color(accent.r * 0.45, accent.g * 0.45, accent.b * 0.45, 0.88) if is_active else Color(0.09, 0.11, 0.16, 0.82)
		draw_rect(rect, bg)
		var font: Font = ThemeDB.fallback_font
		draw_string(font, Vector2(8, size.y - 30), title_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 13, Color(0.96, 0.97, 1.0))
		draw_string(font, Vector2(8, size.y - 12), sub_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 11, Color(0.80, 0.86, 0.94))
		draw_rect(rect.grow(-1.5), accent if is_active else Color(0.28, 0.34, 0.44), false, 3.0 if is_active else 1.5)
