extends Control
## Shell principal movil de BurgerCorp (v1.6).
## HUD superior fijo (3 indicadores + tiempo + Mision), barra inferior con alertas,
## Bottom Sheets interactivos y tarjetas de asesores estilo Tropico.

enum StationTab { FARM, PLANT, RESTAURANT, CORPORATE }

@onready var _top_hud_panel: PanelContainer = $SafeAreaContainer/RootVBox/TopHUD
@onready var _hud_vbox: VBoxContainer = $SafeAreaContainer/RootVBox/TopHUD/HudVBox
@onready var _station_panel: PanelContainer = $SafeAreaContainer/RootVBox/StationViewport
@onready var _station_root: VBoxContainer = $SafeAreaContainer/RootVBox/StationViewport/StationRoot
@onready var _ticker_panel: PanelContainer = $SafeAreaContainer/RootVBox/TickerPanel
@onready var _ticker_label: Label = $SafeAreaContainer/RootVBox/TickerPanel/TickerLabel
@onready var _bottom_nav: HBoxContainer = $SafeAreaContainer/RootVBox/BottomNav
@onready var _sheet_layer: Control = $SheetLayer

@onready var _dilemma_overlay: ColorRect = $DilemmaOverlay
@onready var _dilemma_card: PanelContainer = $DilemmaOverlay/Center/DilemmaCard
@onready var _advisor_header: HBoxContainer = $DilemmaOverlay/Center/DilemmaCard/DilemmaVBox/AdvisorHeader
@onready var _dilemma_desc: Label = $DilemmaOverlay/Center/DilemmaCard/DilemmaVBox/DilemmaDesc
@onready var _choices_box: VBoxContainer = $DilemmaOverlay/Center/DilemmaCard/DilemmaVBox/ChoicesBox

@onready var _end_overlay: ColorRect = $EndOverlay
@onready var _end_card: PanelContainer = $EndOverlay/Center/EndCard
@onready var _end_title: Label = $EndOverlay/Center/EndCard/EndVBox/EndTitle
@onready var _end_reason: Label = $EndOverlay/Center/EndCard/EndVBox/EndReason
@onready var _restart_btn: Button = $EndOverlay/Center/EndCard/EndVBox/RestartButton

var _active_tab: int = StationTab.FARM
var _last_play_speed: int = 1
var _farm_station: FarmStation
var _plant_station: PlantStation
var _restaurant_station: RestaurantStation
var _corporate_station: CorporateStation
var _station_views: Array[Control] = []
var _nav_buttons: Array = []
var _bottom_sheet: BottomSheet

# Referencias HUD
var _money_label: Label
var _net_label: Label
var _day_chip: Label
var _pause_btn: Button
var _pause_icon: IconBadge
var _speed_btn: Button
var _mission_btn: Button
var _rep_value_label: Label
var _rep_bar: ProgressBar
var _rep_fill_style: StyleBoxFlat
var _risk_value_label: Label
var _risk_bar: ProgressBar
var _risk_fill_style: StyleBoxFlat

# Estilos reutilizables
var _style_panel: StyleBoxFlat
var _style_btn_normal: StyleBoxFlat
var _style_btn_active: StyleBoxFlat
var _splash_overlay: ColorRect


func _ready() -> void:
	_init_styles()
	_apply_panel_styles()
	_build_top_hud()
	_build_stations()
	_build_bottom_nav()

	_bottom_sheet = BottomSheet.new()
	_sheet_layer.add_child(_bottom_sheet)
	_build_splash_overlay()

	_restart_btn.pressed.connect(_on_restart_pressed)
	_apply_button_style(_restart_btn, _style_btn_active)
	_end_title.add_theme_font_size_override("font_size", 24)
	_end_reason.add_theme_font_size_override("font_size", 15)
	_dilemma_desc.add_theme_font_size_override("font_size", 14)
	_dilemma_desc.modulate = Color(0.90, 0.93, 0.98)

	SimulationEngine.state_changed.connect(_on_state_changed)
	SimulationEngine.speed_changed.connect(_on_speed_changed)
	SimulationEngine.dilemma_triggered.connect(_on_dilemma_triggered)
	SimulationEngine.game_ended.connect(_on_game_ended)

	if is_instance_valid(AchievementManager):
		AchievementManager.achievement_unlocked.connect(_on_achievement_unlocked)

	_select_tab(StationTab.FARM)
	_on_state_changed(SimulationEngine.state)
	SimulationEngine.set_speed(0)
	_on_speed_changed(SimulationEngine.speed_multiplier)

	if SimulationEngine.active_dilemma != null:
		_on_dilemma_triggered(SimulationEngine.active_dilemma)


func _build_splash_overlay() -> void:
	_splash_overlay = ColorRect.new()
	_splash_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_splash_overlay.color = Color(0.05, 0.06, 0.09, 0.96)
	add_child(_splash_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_splash_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 420)
	card.add_theme_stylebox_override("panel", _style_panel)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var logo_tex: Texture2D = ArtAssets.get_tex("logo")
	if logo_tex != null:
		var logo_rect := TextureRect.new()
		logo_rect.texture = logo_tex
		logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_rect.custom_minimum_size = Vector2(0, 210)
		vb.add_child(logo_rect)

	var ver_lbl := Label.new()
	ver_lbl.text = "Version %s  |  %s" % [SimConfig.APP_VERSION, SimulationEngine.state.mission_title]
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver_lbl.add_theme_font_size_override("font_size", 14)
	ver_lbl.modulate = Color(0.98, 0.82, 0.30)
	vb.add_child(ver_lbl)

	var goal_lbl := Label.new()
	goal_lbl.text = SimulationEngine.state.mission_briefing
	goal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_lbl.add_theme_font_size_override("font_size", 13)
	goal_lbl.modulate = Color(0.86, 0.90, 0.96)
	vb.add_child(goal_lbl)

	var play_btn := Button.new()
	play_btn.text = "Jugar Mision 1"
	play_btn.custom_minimum_size = Vector2(0, 56)
	play_btn.add_theme_font_size_override("font_size", 17)
	var p_st := StyleBoxFlat.new()
	p_st.bg_color = Color(0.86, 0.22, 0.18)
	p_st.border_color = Color(0.98, 0.80, 0.24)
	p_st.set_border_width_all(2)
	p_st.set_corner_radius_all(12)
	_apply_button_style(play_btn, p_st)
	play_btn.pressed.connect(func() -> void:
		_splash_overlay.visible = false
		SimulationEngine.set_speed(1)
	)
	vb.add_child(play_btn)


func _init_styles() -> void:
	_style_panel = StyleBoxFlat.new()
	_style_panel.bg_color = Color(0.11, 0.13, 0.18, 1.0)
	_style_panel.set_corner_radius_all(14)
	_style_panel.set_content_margin_all(10)
	_style_panel.border_color = Color(0.20, 0.25, 0.34, 1.0)
	_style_panel.set_border_width_all(1)

	_style_btn_normal = StyleBoxFlat.new()
	_style_btn_normal.bg_color = Color(0.18, 0.22, 0.30, 1.0)
	_style_btn_normal.set_corner_radius_all(10)
	_style_btn_normal.set_content_margin_all(6)

	_style_btn_active = StyleBoxFlat.new()
	_style_btn_active.bg_color = Color(0.18, 0.52, 0.86, 1.0)
	_style_btn_active.set_corner_radius_all(10)
	_style_btn_active.set_content_margin_all(6)


func _apply_panel_styles() -> void:
	_top_hud_panel.add_theme_stylebox_override("panel", _style_panel)
	_station_panel.add_theme_stylebox_override("panel", _style_panel)
	_ticker_panel.add_theme_stylebox_override("panel", _style_panel)
	_dilemma_card.add_theme_stylebox_override("panel", _style_panel)
	_end_card.add_theme_stylebox_override("panel", _style_panel)
	_ticker_label.add_theme_font_size_override("font_size", 12)
	_ticker_label.modulate = Color(0.90, 0.93, 0.98)


# ==============================================================================
# 1. HUD SUPERIOR FIJO (Dinero + Tendencia, Reputacion, Sanidad, Tiempo, Mision)
# ==============================================================================

func _build_top_hud() -> void:
	# Fila 1: Dinero + Tendencia | Pausa/Play | 1x/2x | Mision (todos >= 44x44)
	var row_top := HBoxContainer.new()
	row_top.add_theme_constant_override("separation", 6)
	_hud_vbox.add_child(row_top)

	var money_icon := IconBadge.new()
	money_icon.custom_minimum_size = Vector2(30, 30)
	money_icon.icon_name = "money"
	row_top.add_child(money_icon)

	var money_col := VBoxContainer.new()
	money_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	money_col.alignment = BoxContainer.ALIGNMENT_CENTER
	money_col.add_theme_constant_override("separation", 0)
	row_top.add_child(money_col)

	var money_line := HBoxContainer.new()
	money_line.add_theme_constant_override("separation", 6)
	money_col.add_child(money_line)

	_money_label = Label.new()
	_money_label.add_theme_font_size_override("font_size", 20)
	money_line.add_child(_money_label)

	_net_label = Label.new()
	_net_label.add_theme_font_size_override("font_size", 13)
	_net_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	money_line.add_child(_net_label)

	_day_chip = Label.new()
	_day_chip.add_theme_font_size_override("font_size", 11)
	_day_chip.modulate = Color(0.68, 0.76, 0.88)
	money_col.add_child(_day_chip)

	# Boton Pausa / Play (44x44)
	_pause_btn = Button.new()
	_pause_btn.custom_minimum_size = Vector2(44, 44)
	_apply_button_style(_pause_btn, _style_btn_normal)
	_pause_icon = IconBadge.new()
	_pause_icon.icon_name = "pause"
	_pause_icon.icon_color = Color(0.95, 0.97, 1.0)
	_pause_icon.set_anchors_preset(Control.PRESET_CENTER)
	_pause_icon.custom_minimum_size = Vector2(24, 24)
	_pause_icon.offset_left = -12
	_pause_icon.offset_right = 12
	_pause_icon.offset_top = -12
	_pause_icon.offset_bottom = 12
	_pause_btn.add_child(_pause_icon)
	_pause_btn.pressed.connect(_on_pause_toggled)
	row_top.add_child(_pause_btn)

	# Boton Velocidad 1x / 2x (44x44)
	_speed_btn = Button.new()
	_speed_btn.text = "1x"
	_speed_btn.custom_minimum_size = Vector2(44, 44)
	_speed_btn.add_theme_font_size_override("font_size", 14)
	_apply_button_style(_speed_btn, _style_btn_active)
	_speed_btn.pressed.connect(_on_speed_toggled)
	row_top.add_child(_speed_btn)

	# Boton Mision Actual (44x44)
	_mission_btn = Button.new()
	_mission_btn.custom_minimum_size = Vector2(44, 44)
	var m_st := StyleBoxFlat.new()
	m_st.bg_color = Color(0.28, 0.24, 0.14)
	m_st.border_color = Color(0.92, 0.76, 0.28)
	m_st.set_border_width_all(1)
	m_st.set_corner_radius_all(10)
	_apply_button_style(_mission_btn, m_st)
	var m_icon := IconBadge.new()
	m_icon.icon_name = "mission"
	m_icon.icon_color = Color(0.96, 0.80, 0.28)
	m_icon.set_anchors_preset(Control.PRESET_CENTER)
	m_icon.custom_minimum_size = Vector2(24, 24)
	m_icon.offset_left = -12
	m_icon.offset_right = 12
	m_icon.offset_top = -12
	m_icon.offset_bottom = 12
	_mission_btn.add_child(m_icon)
	_mission_btn.pressed.connect(_open_mission_sheet)
	row_top.add_child(_mission_btn)

	# Fila 2: Reputacion (barra color dinamico) + Calidad / Sanidad (riesgo)
	var row_bars := HBoxContainer.new()
	row_bars.add_theme_constant_override("separation", 12)
	_hud_vbox.add_child(row_bars)

	var rep_box := _create_icon_meter("star", Color(0.96, 0.80, 0.26), "Reputacion")
	row_bars.add_child(rep_box["root"])
	_rep_value_label = rep_box["value"]
	_rep_bar = rep_box["bar"]
	_rep_fill_style = rep_box["fill"]

	var risk_box := _create_icon_meter("risk", Color(0.42, 0.86, 0.68), "Riesgo Sanitario")
	row_bars.add_child(risk_box["root"])
	_risk_value_label = risk_box["value"]
	_risk_bar = risk_box["bar"]
	_risk_fill_style = risk_box["fill"]


# ==============================================================================
# 2. ESTACIONES Y NAVEGACION INFERIOR (4 pestanas >= 68px con badge de alerta)
# ==============================================================================

func _build_stations() -> void:
	_farm_station = FarmStation.new()
	_plant_station = PlantStation.new()
	_restaurant_station = RestaurantStation.new()
	_corporate_station = CorporateStation.new()

	_farm_station.sheet_requested.connect(_on_sheet_requested)
	_plant_station.sheet_requested.connect(_on_sheet_requested)
	_restaurant_station.sheet_requested.connect(_on_sheet_requested)
	_corporate_station.sheet_requested.connect(_on_sheet_requested)

	_station_views = [_farm_station, _plant_station, _restaurant_station, _corporate_station]
	for view in _station_views:
		_station_root.add_child(view)


func _build_bottom_nav() -> void:
	var specs := [
		{"icon": "farm", "label": "Granja", "color": Color(0.42, 0.84, 0.42)},
		{"icon": "plant", "label": "Planta", "color": Color(0.46, 0.72, 0.96)},
		{"icon": "burger", "label": "Local", "color": Color(0.96, 0.68, 0.26)},
		{"icon": "corp", "label": "Corp", "color": Color(0.76, 0.62, 0.96)},
	]
	for i in range(specs.size()):
		var spec: Dictionary = specs[i]
		var tab := NavTabButton.new()
		tab.icon_key = str(spec["icon"])
		tab.label_text = str(spec["label"])
		tab.icon_tint = spec["color"]
		var idx: int = i
		tab.pressed.connect(func() -> void: _select_tab(idx))
		_bottom_nav.add_child(tab)
		_nav_buttons.append(tab)


func _select_tab(tab_idx: int) -> void:
	_active_tab = tab_idx
	_bottom_sheet.close_sheet()
	for i in range(_station_views.size()):
		_station_views[i].visible = (i == _active_tab)
	_refresh_nav_badges(SimulationEngine.state)


# ==============================================================================
# CONTROL DE TIEMPO, MISION Y BOTTOM SHEET
# ==============================================================================

func _on_pause_toggled() -> void:
	if SimulationEngine.speed_multiplier == 0:
		SimulationEngine.set_speed(_last_play_speed)
	else:
		_last_play_speed = SimulationEngine.speed_multiplier
		SimulationEngine.set_speed(0)


func _on_speed_toggled() -> void:
	var next_spd: int = 2 if SimulationEngine.speed_multiplier == 1 else 1
	_last_play_speed = next_spd
	SimulationEngine.set_speed(next_spd)


func _on_speed_changed(mult: int) -> void:
	if mult == 0:
		_pause_icon.icon_name = "play"
		_pause_icon.icon_color = Color(0.36, 0.88, 0.52)
		_apply_button_style(_pause_btn, _style_btn_active)
		_apply_button_style(_speed_btn, _style_btn_normal)
	else:
		_last_play_speed = mult
		_pause_icon.icon_name = "pause"
		_pause_icon.icon_color = Color(0.95, 0.97, 1.0)
		_speed_btn.text = "%dx" % mult
		_apply_button_style(_pause_btn, _style_btn_normal)
		_apply_button_style(_speed_btn, _style_btn_active)


func _open_mission_sheet() -> void:
	var s: GameState = SimulationEngine.state
	var ach_txt: String = ""
	if is_instance_valid(AchievementManager):
		ach_txt = "Logros desbloqueados: %d / %d" % [
			AchievementManager.get_unlocked_count(),
			AchievementManager.get_total_count()
		]
	var lines: Array = [
		"Objetivo: %s" % s.mission_goal_text,
		"Resumen: %s" % s.mission_briefing,
		"Progreso actual: Dia %d/%d | Caja $%d | Reputacion %.0f%% | Riesgo %.0f%%" % [
			s.day, s.max_days, int(roundf(s.money)), s.reputation, s.sanitary_risk
		],
		ach_txt,
	]
	_bottom_sheet.open_info(s.mission_title, "BurgerCorp v%s - Capitulo activo" % SimConfig.APP_VERSION, lines)


func _on_sheet_requested(title: String, subtitle: String, actions: Array) -> void:
	_bottom_sheet.open_actions(title, subtitle, actions)


# ==============================================================================
# ACTUALIZACION REACTIVA DEL ESTADO Y ALERTAS (< 20% O CRISIS ACTIVA)
# ==============================================================================

func _on_state_changed(s: GameState) -> void:
	_money_label.text = "$%d" % int(roundf(s.money))
	_money_label.modulate = Color(0.96, 0.34, 0.34) if s.money < 0.0 else Color(0.97, 0.98, 1.0)

	var net_sign: String = "+" if s.last_net >= 0.0 else "-"
	_net_label.text = "%s$%d" % [net_sign, int(absf(s.last_net))]
	_net_label.modulate = Color(0.32, 0.88, 0.48) if s.last_net >= 0.0 else Color(0.96, 0.38, 0.34)

	_day_chip.text = "Dia %d/%d  |  %s v%s" % [s.day, s.max_days, SimConfig.APP_NAME, SimConfig.APP_VERSION]

	# Reputacion con color dinamico (verde / amarillo / rojo)
	_rep_value_label.text = "%.0f%%" % s.reputation
	_rep_bar.value = s.reputation
	if s.reputation >= 65.0:
		_rep_fill_style.bg_color = Color(0.22, 0.78, 0.44)
	elif s.reputation >= 35.0:
		_rep_fill_style.bg_color = Color(0.94, 0.74, 0.20)
	else:
		_rep_fill_style.bg_color = Color(0.92, 0.28, 0.26)

	# Riesgo sanitario con color dinamico (verde / amarillo / rojo)
	_risk_value_label.text = "%.0f%%" % s.sanitary_risk
	_risk_bar.value = s.sanitary_risk
	if s.sanitary_risk < 35.0:
		_risk_fill_style.bg_color = Color(0.22, 0.76, 0.56)
	elif s.sanitary_risk < 65.0:
		_risk_fill_style.bg_color = Color(0.94, 0.68, 0.18)
	else:
		_risk_fill_style.bg_color = Color(0.92, 0.26, 0.24)

	_ticker_label.text = s.last_log

	_farm_station.refresh(s)
	_plant_station.refresh(s)
	_restaurant_station.refresh(s)
	_corporate_station.refresh(s)
	_refresh_nav_badges(s)


func _refresh_nav_badges(s: GameState) -> void:
	# Regla: recurso critico < 20% o crisis activa en cada estacion
	var has_dead_plot: bool = false
	for p in s.farm_plots:
		if str(p["type"]) == "dead" or float(p["fertility"]) < 20.0:
			has_dead_plot = true
			break
	var farm_alert: bool = has_dead_plot or s.soil_health < 20.0 or s.feed_stock < (SimConfig.START_FEED * 0.2)

	var full_belt: bool = true
	for slot in s.plant_slots:
		if str(slot["state"]) == "empty":
			full_belt = false
			break
	var plant_alert: bool = (s.count_sick_slots() > 0) or full_belt

	var low_worker: bool = false
	for w in s.workers:
		if bool(w["hired"]) and (float(w["energy"]) < 20.0 or bool(w["slacking"])):
			low_worker = true
			break
	var local_alert: bool = low_worker or s.satisfaction < 20.0 or s.processed_units < 4.0

	var corp_alert: bool = s.reputation < 20.0 or s.sanitary_risk >= 75.0 or s.inspection_heat >= 80.0

	var flags := [farm_alert, plant_alert, local_alert, corp_alert]
	for i in range(mini(_nav_buttons.size(), flags.size())):
		var tab: NavTabButton = _nav_buttons[i]
		tab.is_selected = (i == _active_tab)
		tab.has_alert = flags[i]
		tab.queue_redraw()


# ==============================================================================
# 5. TARJETAS DE ASESORES (Estilo Tropico: <= 2 lineas, Aceptar / Rechazar)
# ==============================================================================

func _on_dilemma_triggered(dilemma: DilemmaData) -> void:
	_bottom_sheet.close_sheet()

	for child in _advisor_header.get_children():
		child.queue_free()

	var adv_tex: Texture2D = ArtAssets.get_tex(dilemma.advisor_icon)
	if adv_tex != null:
		var portrait_frame := PanelContainer.new()
		portrait_frame.custom_minimum_size = Vector2(82, 82)
		var pf_st := StyleBoxFlat.new()
		pf_st.bg_color = Color(0.16, 0.20, 0.28)
		pf_st.border_color = Color(0.96, 0.78, 0.28)
		pf_st.set_border_width_all(2)
		pf_st.set_corner_radius_all(12)
		pf_st.set_content_margin_all(4)
		portrait_frame.add_theme_stylebox_override("panel", pf_st)
		var tr := TextureRect.new()
		tr.texture = adv_tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait_frame.add_child(tr)
		_advisor_header.add_child(portrait_frame)
	else:
		var portrait := IconBadge.new()
		portrait.custom_minimum_size = Vector2(56, 56)
		portrait.icon_name = dilemma.advisor_icon
		portrait.icon_color = Color(0.96, 0.80, 0.30)
		portrait.show_bg = true
		portrait.bg_color = Color(0.18, 0.22, 0.32)
		_advisor_header.add_child(portrait)

	var head_col := VBoxContainer.new()
	head_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_col.add_theme_constant_override("separation", 2)
	_advisor_header.add_child(head_col)

	var role_lbl := Label.new()
	role_lbl.text = "%s - %s" % [dilemma.advisor_name, dilemma.advisor_role.to_upper()]
	role_lbl.add_theme_font_size_override("font_size", 12)
	role_lbl.modulate = Color(0.96, 0.78, 0.32)
	head_col.add_child(role_lbl)

	var title_lbl := Label.new()
	title_lbl.text = dilemma.title
	title_lbl.add_theme_font_size_override("font_size", 19)
	head_col.add_child(title_lbl)

	_dilemma_desc.text = dilemma.description

	for child in _choices_box.get_children():
		child.queue_free()

	for i in range(dilemma.choices.size()):
		var choice: Dictionary = dilemma.choices[i]
		var is_accept: bool = (i == 0)
		var label_text: String = str(choice.get("label", "Aceptar" if is_accept else "Rechazar"))
		var hint_text: String = str(choice.get("hint", ""))
		var btn := _create_dilemma_button(
			"check" if is_accept else "cross",
			label_text,
			hint_text,
			Color(0.16, 0.48, 0.30) if is_accept else Color(0.46, 0.20, 0.22)
		)
		var idx: int = i
		btn.pressed.connect(func() -> void:
			_dilemma_overlay.visible = false
			SimulationEngine.resolve_dilemma(idx)
		)
		_choices_box.add_child(btn)

	_dilemma_overlay.visible = true


func _create_dilemma_button(icon_key: String, title_txt: String, impact_txt: String, bg: Color) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 60)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = bg.lightened(0.28)
	st.set_border_width_all(1)
	st.set_corner_radius_all(12)
	_apply_button_style(btn, st)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	btn.add_child(margin)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	margin.add_child(row)

	var ico := IconBadge.new()
	ico.custom_minimum_size = Vector2(32, 32)
	ico.icon_name = icon_key
	row.add_child(ico)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)

	var t_lbl := Label.new()
	t_lbl.text = title_txt
	t_lbl.add_theme_font_size_override("font_size", 15)
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(t_lbl)

	var h_lbl := Label.new()
	h_lbl.text = impact_txt
	h_lbl.add_theme_font_size_override("font_size", 12)
	h_lbl.modulate = Color(0.92, 0.94, 0.98)
	h_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(h_lbl)

	return btn


func _on_achievement_unlocked(achievement: Dictionary) -> void:
	_ticker_label.text = "[LOGRO] %s: %s" % [
		str(achievement.get("title", "")),
		str(achievement.get("description", ""))
	]


func _on_game_ended(victory: bool, reason: String) -> void:
	_bottom_sheet.close_sheet()
	_dilemma_overlay.visible = false
	_end_overlay.visible = true
	_end_title.text = "MISION CUMPLIDA" if victory else "MISION FALLIDA"
	_end_title.modulate = Color(0.35, 0.88, 0.52) if victory else Color(0.95, 0.35, 0.35)
	_end_reason.text = reason


func _on_restart_pressed() -> void:
	_end_overlay.visible = false
	_dilemma_overlay.visible = false
	_bottom_sheet.close_sheet()
	SimulationEngine.restart_current_mission()


func _create_icon_meter(icon_key: String, icon_col: Color, title_text: String) -> Dictionary:
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 3)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 5)
	root.add_child(header)

	var ico := IconBadge.new()
	ico.custom_minimum_size = Vector2(16, 16)
	ico.icon_name = icon_key
	ico.icon_color = icon_col
	header.add_child(ico)

	var lbl := Label.new()
	lbl.text = title_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.modulate = Color(0.80, 0.84, 0.92)
	header.add_child(lbl)

	var val := Label.new()
	val.add_theme_font_size_override("font_size", 11)
	header.add_child(val)

	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.07, 0.09, 0.13, 1.0)
	bg.set_corner_radius_all(5)
	var fill := StyleBoxFlat.new()
	fill.bg_color = icon_col
	fill.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	root.add_child(bar)

	return {"root": root, "value": val, "bar": bar, "fill": fill}


func _apply_button_style(btn: Button, style: StyleBoxFlat) -> void:
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)


class NavTabButton extends Button:
	var icon_key: String = "farm"
	var label_text: String = "Granja"
	var icon_tint: Color = Color(0.5, 0.8, 0.5)
	var is_selected: bool = false
	var has_alert: bool = false
	var _icon: IconBadge

	func _ready() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(44, 66)
		flat = true

		_icon = IconBadge.new()
		_icon.custom_minimum_size = Vector2(28, 28)
		_icon.icon_name = icon_key
		_icon.icon_color = icon_tint
		_icon.anchor_left = 0.5
		_icon.anchor_right = 0.5
		_icon.anchor_top = 0.34
		_icon.anchor_bottom = 0.34
		_icon.offset_left = -14
		_icon.offset_right = 14
		_icon.offset_top = -14
		_icon.offset_bottom = 14
		add_child(_icon)

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var bg: Color = Color(0.16, 0.36, 0.62) if is_selected else Color(0.14, 0.17, 0.24)
		draw_rect(rect, bg)
		var border_col: Color = Color(0.32, 0.66, 0.98) if is_selected else Color(0.22, 0.26, 0.34)
		draw_rect(rect.grow(-1), border_col, false, 2.5 if is_selected else 1.0)

		var font: Font = ThemeDB.fallback_font
		var txt_col: Color = Color(0.98, 0.99, 1.0) if is_selected else Color(0.78, 0.82, 0.90)
		draw_string(font, Vector2(4, size.y - 10), label_text, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 12, txt_col)

		# Badge rojo circular de alerta critica (<20% o crisis activa)
		if has_alert:
			var bx: float = size.x - 16.0
			var by: float = 15.0
			draw_circle(Vector2(bx, by), 10.0, Color(0.94, 0.20, 0.20))
			draw_string(font, Vector2(bx - 5.0, by + 5.0), "!", HORIZONTAL_ALIGNMENT_CENTER, 10, 14, Color(1.0, 1.0, 1.0))
