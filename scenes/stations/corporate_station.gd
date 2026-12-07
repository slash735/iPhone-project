class_name CorporateStation
extends Control
## Estacion 4 (v1.9): Oficina HQ a pantalla completa sobre corporate_bg.jpg
## con 4 departamentos tactiles translucidos y termometro de inspeccion.

signal sheet_requested(title: String, subtitle: String, actions: Array)

var _finance_label: Label
var _heat_label: Label
var _heat_bar: ProgressBar
var _mkt_tile: CorpDeskTile
var _pr_tile: CorpDeskTile
var _lobby_tile: CorpDeskTile
var _audit_tile: CorpDeskTile


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_top", 104)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	# Panel compacto superior de balance financiero + presion sanitaria
	var top_panel := PanelContainer.new()
	var top_st := StyleBoxFlat.new()
	top_st.bg_color = Color(0.48, 0.06, 0.06, 0.86)
	top_st.border_color = Color(0.98, 0.84, 0.22)
	top_st.set_border_width_all(2)
	top_st.set_corner_radius_all(12)
	top_st.set_content_margin_all(8)
	top_panel.add_theme_stylebox_override("panel", top_st)
	vbox.add_child(top_panel)

	var top_box := VBoxContainer.new()
	top_box.add_theme_constant_override("separation", 4)
	top_panel.add_child(top_box)

	_finance_label = Label.new()
	_finance_label.add_theme_font_size_override("font_size", 13)
	_finance_label.modulate = Color(1.0, 0.96, 0.86)
	top_box.add_child(_finance_label)

	var heat_row := HBoxContainer.new()
	top_box.add_child(heat_row)

	var h_title := Label.new()
	h_title.text = "Presion de Inspeccion Sanitaria"
	h_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_title.add_theme_font_size_override("font_size", 12)
	h_title.modulate = Color(1.0, 0.86, 0.36)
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
	bg.bg_color = Color(0.24, 0.04, 0.04)
	bg.set_corner_radius_all(5)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.98, 0.64, 0.16)
	fill.set_corner_radius_all(5)
	_heat_bar.add_theme_stylebox_override("background", bg)
	_heat_bar.add_theme_stylebox_override("fill", fill)
	top_box.add_child(_heat_bar)

	# 2x2 Departamentos interactivos sobre la oficina ejecutiva
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(grid)

	_mkt_tile = _create_tile("megaphone", Color(0.22, 0.62, 0.96), "Marketing", "$60/dia | +Demanda")
	_mkt_tile.pressed.connect(_open_corp_sheet)
	grid.add_child(_mkt_tile)

	_pr_tile = _create_tile("handshake", Color(0.26, 0.82, 0.44), "Relaciones Publicas", "-$%d | +%.0f%% Rep" % [
		int(SimConfig.GREENWASH_COST), SimConfig.GREENWASH_REP_GAIN
	])
	_pr_tile.pressed.connect(_open_corp_sheet)
	grid.add_child(_pr_tile)

	_lobby_tile = _create_tile("briefcase", Color(0.94, 0.50, 0.18), "Lobbying", "-$%d | -%.0f%% Presion" % [
		int(SimConfig.LOBBY_BRIBE_COST), SimConfig.LOBBY_HEAT_RELIEF
	])
	_lobby_tile.pressed.connect(_open_corp_sheet)
	grid.add_child(_lobby_tile)

	_audit_tile = _create_tile("soap", Color(0.24, 0.80, 0.74), "Auditoria Global", "-$%d | -%.0f%% Riesgo" % [
		int(SimConfig.SANITARY_AUDIT_COST), SimConfig.SANITARY_AUDIT_RISK_RELIEF
	])
	_audit_tile.pressed.connect(_open_corp_sheet)
	grid.add_child(_audit_tile)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var bg: Texture2D = ArtAssets.get_tex("corporate_bg")
	if bg != null:
		ArtAssets.draw_tex_cover(self, bg, rect)
		draw_rect(rect, Color(0.05, 0.05, 0.08, 0.24))
	else:
		draw_rect(rect, Color(0.16, 0.12, 0.12))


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
		custom_minimum_size = Vector2(0, 148)
		flat = true

		_icon = IconBadge.new()
		_icon.custom_minimum_size = Vector2(50, 50)
		_icon.icon_name = icon_key
		_icon.icon_color = accent
		_icon.show_bg = true
		_icon.bg_color = Color(0.10, 0.08, 0.10, 0.90)
		_icon.anchor_left = 0.5
		_icon.anchor_right = 0.5
		_icon.anchor_top = 0.36
		_icon.anchor_bottom = 0.36
		_icon.offset_left = -25
		_icon.offset_right = 25
		_icon.offset_top = -25
		_icon.offset_bottom = 25
		add_child(_icon)

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var bg: Color = Color(accent.r * 0.42, accent.g * 0.42, accent.b * 0.42, 0.80) if is_active else Color(0.10, 0.08, 0.12, 0.62)
		draw_rect(rect, bg)
		var font: Font = ThemeDB.fallback_font
		draw_rect(Rect2(6, size.y - 44, size.x - 12, 38), Color(0.46, 0.06, 0.06, 0.84))
		draw_string(font, Vector2(8, size.y - 26), title_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 13, Color.WHITE)
		draw_string(font, Vector2(8, size.y - 10), sub_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 11, Color(1.0, 0.92, 0.52))
		draw_rect(rect.grow(-1.5), Color(1.0, 0.88, 0.22) if is_active else Color(0.98, 0.84, 0.22, 0.65), false, 3.0 if is_active else 2.0)
