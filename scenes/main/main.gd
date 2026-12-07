extends Control
## Shell principal de BurgerCorp (v1.9) — Estilo arcade caricaturesco anos 2000.
## - Escena 2D ilustrada a pantalla completa (~80% del viewport vertical).
## - Pastilla superior derecha roja con Dia + Pausa + Velocidad + indicadores compactos.
## - Barra inferior roja/dorada con boton azul MENU, 4 botones circulares de estacion,
##   ticker de eventos y barra de dinero + contadores contextuales.
## - Dilemas emergentes tipo Tropico desactivados mediante SimConfig.ENABLE_DILEMMAS.

enum StationTab { FARM, PLANT, RESTAURANT, CORPORATE }

@onready var _station_root: Control = $MainLayout/StageArea/StationRoot
@onready var _bottom_dock_host: Control = $MainLayout/BottomDockHost
@onready var _top_row: HBoxContainer = $TopSafeOverlay/TopFloatingRow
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

var _active_tab: int = StationTab.RESTAURANT
var _last_play_speed: int = 1
var _farm_station: FarmStation
var _plant_station: PlantStation
var _restaurant_station: RestaurantStation
var _corporate_station: CorporateStation
var _station_views: Array[Control] = []
var _nav_buttons: Array = []
var _bottom_sheet: BottomSheet
var _splash_overlay: ColorRect

# Top floating HUD (estilo pastilla roja 2000s)
var _day_label: Label
var _pause_btn: Button
var _pause_icon: IconBadge
var _speed_btn: Button
var _rep_value_label: Label
var _rep_bar: ProgressBar
var _rep_fill_style: StyleBoxFlat
var _risk_value_label: Label
var _risk_bar: ProgressBar
var _risk_fill_style: StyleBoxFlat

# Bottom arcade dock
var _ticker_label: Label
var _money_label: Label
var _net_label: Label
var _station_name_label: Label
var _stat_a_label: Label
var _stat_b_label: Label

# Estilos compartidos
var _style_modal: StyleBoxFlat
var _style_btn_blue: StyleBoxFlat
var _style_btn_green: StyleBoxFlat
var _style_btn_dark_red: StyleBoxFlat


func _ready() -> void:
	_init_styles()
	_apply_modal_styles()
	_build_top_floating_hud()
	_build_stations()
	_build_bottom_arcade_dock()

	_bottom_sheet = BottomSheet.new()
	_sheet_layer.add_child(_bottom_sheet)
	_build_splash_overlay()

	_restart_btn.pressed.connect(_on_restart_pressed)
	_apply_button_style(_restart_btn, _style_btn_green)
	_end_title.add_theme_font_size_override("font_size", 24)
	_end_reason.add_theme_font_size_override("font_size", 15)
	_dilemma_desc.add_theme_font_size_override("font_size", 14)
	_dilemma_desc.modulate = Color(0.92, 0.94, 0.98)

	SimulationEngine.state_changed.connect(_on_state_changed)
	SimulationEngine.speed_changed.connect(_on_speed_changed)
	SimulationEngine.dilemma_triggered.connect(_on_dilemma_triggered)
	SimulationEngine.game_ended.connect(_on_game_ended)

	if is_instance_valid(AchievementManager):
		AchievementManager.achievement_unlocked.connect(_on_achievement_unlocked)

	# Arrancar mostrando el Restaurante (escena iconica) o Granja segun pestana
	_select_tab(StationTab.RESTAURANT)
	_on_state_changed(SimulationEngine.state)
	SimulationEngine.set_speed(0)
	_on_speed_changed(SimulationEngine.speed_multiplier)

	if SimConfig.ENABLE_DILEMMAS and SimulationEngine.active_dilemma != null:
		_on_dilemma_triggered(SimulationEngine.active_dilemma)


func _init_styles() -> void:
	_style_modal = StyleBoxFlat.new()
	_style_modal.bg_color = Color(0.11, 0.13, 0.18, 0.98)
	_style_modal.set_corner_radius_all(16)
	_style_modal.set_content_margin_all(14)
	_style_modal.border_color = Color(0.96, 0.78, 0.22)
	_style_modal.set_border_width_all(2)

	_style_btn_blue = StyleBoxFlat.new()
	_style_btn_blue.bg_color = Color(0.14, 0.56, 0.92)
	_style_btn_blue.border_color = Color(0.08, 0.22, 0.44)
	_style_btn_blue.set_border_width_all(2)
	_style_btn_blue.set_corner_radius_all(10)
	_style_btn_blue.set_content_margin_all(4)

	_style_btn_green = StyleBoxFlat.new()
	_style_btn_green.bg_color = Color(0.24, 0.76, 0.26)
	_style_btn_green.border_color = Color(0.08, 0.34, 0.10)
	_style_btn_green.set_border_width_all(2)
	_style_btn_green.set_corner_radius_all(10)
	_style_btn_green.set_content_margin_all(4)

	_style_btn_dark_red = StyleBoxFlat.new()
	_style_btn_dark_red.bg_color = Color(0.56, 0.08, 0.08)
	_style_btn_dark_red.border_color = Color(0.96, 0.78, 0.22)
	_style_btn_dark_red.set_border_width_all(2)
	_style_btn_dark_red.set_corner_radius_all(10)
	_style_btn_dark_red.set_content_margin_all(4)


func _apply_modal_styles() -> void:
	_dilemma_card.add_theme_stylebox_override("panel", _style_modal)
	_end_card.add_theme_stylebox_override("panel", _style_modal)


func _build_splash_overlay() -> void:
	_splash_overlay = ColorRect.new()
	_splash_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_splash_overlay.color = Color(0.06, 0.05, 0.07, 0.95)
	add_child(_splash_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_splash_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 410)
	card.add_theme_stylebox_override("panel", _style_modal)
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
	ver_lbl.modulate = Color(0.98, 0.84, 0.28)
	vb.add_child(ver_lbl)

	var goal_lbl := Label.new()
	goal_lbl.text = SimulationEngine.state.mission_briefing
	goal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_lbl.add_theme_font_size_override("font_size", 13)
	goal_lbl.modulate = Color(0.90, 0.92, 0.96)
	vb.add_child(goal_lbl)

	var play_btn := Button.new()
	play_btn.text = "Jugar BurgerCorp"
	play_btn.custom_minimum_size = Vector2(0, 56)
	play_btn.add_theme_font_size_override("font_size", 18)
	var p_st := StyleBoxFlat.new()
	p_st.bg_color = Color(0.86, 0.14, 0.12)
	p_st.border_color = Color(0.98, 0.84, 0.20)
	p_st.set_border_width_all(3)
	p_st.set_corner_radius_all(14)
	_apply_button_style(play_btn, p_st)
	play_btn.pressed.connect(func() -> void:
		_splash_overlay.visible = false
		SimulationEngine.set_speed(1)
	)
	vb.add_child(play_btn)


# ==============================================================================
# 1. PASTILLA SUPERIOR FLOTANTE (Estilo rojo 2000s: Rep/Riesgo + Dia/Tiempo)
# ==============================================================================

func _build_top_floating_hud() -> void:
	# Pastilla izquierda: Reputacion y Riesgo Sanitario compactos
	var vitals_panel := PanelContainer.new()
	vitals_panel.custom_minimum_size = Vector2(188, 62)
	var vp_st := StyleBoxFlat.new()
	vp_st.bg_color = Color(0.62, 0.08, 0.08, 0.92)
	vp_st.border_color = Color(0.98, 0.82, 0.20)
	vp_st.set_border_width_all(2)
	vp_st.set_corner_radius_all(16)
	vp_st.set_content_margin_all(7)
	vitals_panel.add_theme_stylebox_override("panel", vp_st)
	_top_row.add_child(vitals_panel)

	var v_col := VBoxContainer.new()
	v_col.add_theme_constant_override("separation", 4)
	vitals_panel.add_child(v_col)

	var rep_box := _create_compact_meter("star", Color(0.98, 0.84, 0.24), "Rep")
	v_col.add_child(rep_box["root"])
	_rep_value_label = rep_box["value"]
	_rep_bar = rep_box["bar"]
	_rep_fill_style = rep_box["fill"]

	var risk_box := _create_compact_meter("risk", Color(0.36, 0.88, 0.64), "Riesgo")
	v_col.add_child(risk_box["root"])
	_risk_value_label = risk_box["value"]
	_risk_bar = risk_box["bar"]
	_risk_fill_style = risk_box["fill"]

	# Espaciador transparente (deja pasar toques al escenario)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_row.add_child(spacer)

	# Pastilla derecha roja clasica (como "February 2002" + Pausa + Play)
	var time_panel := PanelContainer.new()
	var tp_st := StyleBoxFlat.new()
	tp_st.bg_color = Color(0.86, 0.10, 0.10, 0.96)
	tp_st.border_color = Color(0.98, 0.84, 0.20)
	tp_st.set_border_width_all(2)
	tp_st.set_corner_radius_all(18)
	tp_st.content_margin_left = 10
	tp_st.content_margin_right = 10
	tp_st.content_margin_top = 6
	tp_st.content_margin_bottom = 6
	time_panel.add_theme_stylebox_override("panel", tp_st)
	_top_row.add_child(time_panel)

	var t_col := VBoxContainer.new()
	t_col.add_theme_constant_override("separation", 4)
	time_panel.add_child(t_col)

	# Encabezado oscuro del dia
	var day_pill := PanelContainer.new()
	var dp_st := StyleBoxFlat.new()
	dp_st.bg_color = Color(0.48, 0.04, 0.04, 1.0)
	dp_st.set_corner_radius_all(8)
	dp_st.content_margin_left = 8
	dp_st.content_margin_right = 8
	dp_st.content_margin_top = 2
	dp_st.content_margin_bottom = 2
	day_pill.add_theme_stylebox_override("panel", dp_st)
	t_col.add_child(day_pill)

	_day_label = Label.new()
	_day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_day_label.add_theme_font_size_override("font_size", 12)
	_day_label.modulate = Color(1.0, 0.95, 0.78)
	day_pill.add_child(_day_label)

	# Controles tactiles >= 44x44: Pausa azul + Play/Velocidad verde
	var ctrl_row := HBoxContainer.new()
	ctrl_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ctrl_row.add_theme_constant_override("separation", 6)
	t_col.add_child(ctrl_row)

	_pause_btn = Button.new()
	_pause_btn.custom_minimum_size = Vector2(44, 44)
	_apply_button_style(_pause_btn, _style_btn_blue)
	_pause_icon = IconBadge.new()
	_pause_icon.icon_name = "pause"
	_pause_icon.icon_color = Color(1.0, 1.0, 1.0)
	_pause_icon.set_anchors_preset(Control.PRESET_CENTER)
	_pause_icon.custom_minimum_size = Vector2(22, 22)
	_pause_icon.offset_left = -11
	_pause_icon.offset_right = 11
	_pause_icon.offset_top = -11
	_pause_icon.offset_bottom = 11
	_pause_btn.add_child(_pause_icon)
	_pause_btn.pressed.connect(_on_pause_toggled)
	ctrl_row.add_child(_pause_btn)

	_speed_btn = Button.new()
	_speed_btn.text = "1x"
	_speed_btn.custom_minimum_size = Vector2(44, 44)
	_speed_btn.add_theme_font_size_override("font_size", 14)
	_apply_button_style(_speed_btn, _style_btn_green)
	_speed_btn.pressed.connect(_on_speed_toggled)
	ctrl_row.add_child(_speed_btn)


# ==============================================================================
# 2. BARRA INFERIOR CLASICA 2000s (MENU azul + 4 circulos + Ticker + Contadores)
# ==============================================================================

func _build_bottom_arcade_dock() -> void:
	# Fondo rojo/dorado estilo consola de restaurante clasico
	var bg_panel := PanelContainer.new()
	bg_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg_st := StyleBoxFlat.new()
	bg_st.bg_color = Color(0.84, 0.09, 0.09, 1.0)
	bg_st.border_color = Color(0.98, 0.84, 0.18)
	bg_st.border_width_top = 3
	bg_st.content_margin_left = 8
	bg_st.content_margin_right = 8
	bg_st.content_margin_top = 6
	bg_st.content_margin_bottom = 14
	bg_panel.add_theme_stylebox_override("panel", bg_st)
	_bottom_dock_host.add_child(bg_panel)

	var dock_vb := VBoxContainer.new()
	dock_vb.add_theme_constant_override("separation", 4)
	bg_panel.add_child(dock_vb)

	# Fila 1: Boton azul MENU + 4 botones circulares de estaciones
	var nav_row := HBoxContainer.new()
	nav_row.custom_minimum_size = Vector2(0, 62)
	nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_row.add_theme_constant_override("separation", 8)
	dock_vb.add_child(nav_row)

	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	menu_btn.custom_minimum_size = Vector2(72, 54)
	menu_btn.add_theme_font_size_override("font_size", 14)
	_apply_button_style(menu_btn, _style_btn_blue)
	menu_btn.pressed.connect(_open_menu_sheet)
	nav_row.add_child(menu_btn)

	var specs := [
		{"icon": "farm", "label": "Granja", "bg": Color(0.24, 0.62, 0.24), "tint": Color(0.98, 0.98, 0.92)},
		{"icon": "cow", "label": "Planta", "bg": Color(0.68, 0.48, 0.24), "tint": Color(1.0, 0.98, 0.94)},
		{"icon": "burger", "label": "Local", "bg": Color(0.90, 0.56, 0.14), "tint": Color(1.0, 0.98, 0.90)},
		{"icon": "corp", "label": "Corp", "bg": Color(0.14, 0.14, 0.18), "tint": Color(0.98, 0.84, 0.18)},
	]
	for i in range(specs.size()):
		var spec: Dictionary = specs[i]
		var circle_btn := CircleStationButton.new()
		circle_btn.icon_key = str(spec["icon"])
		circle_btn.label_text = str(spec["label"])
		circle_btn.fill_color = spec["bg"]
		circle_btn.icon_tint = spec["tint"]
		var idx: int = i
		circle_btn.pressed.connect(func() -> void: _select_tab(idx))
		nav_row.add_child(circle_btn)
		_nav_buttons.append(circle_btn)

	# Fila 2: Franja roja de aviso contextual (como "Go to the headquarters")
	_ticker_label = Label.new()
	_ticker_label.custom_minimum_size = Vector2(0, 20)
	_ticker_label.text = "BurgerCorp listo. Toca cualquier puesto en pantalla."
	_ticker_label.add_theme_font_size_override("font_size", 11)
	_ticker_label.modulate = Color(1.0, 0.95, 0.72)
	_ticker_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	dock_vb.add_child(_ticker_label)

	# Fila 3: Barra carmesi inferior ($ Dinero | Estacion | Contadores en vivo)
	var strip_panel := PanelContainer.new()
	var sp_st := StyleBoxFlat.new()
	sp_st.bg_color = Color(0.50, 0.04, 0.04, 1.0)
	sp_st.set_corner_radius_all(8)
	sp_st.content_margin_left = 8
	sp_st.content_margin_right = 8
	sp_st.content_margin_top = 4
	sp_st.content_margin_bottom = 4
	strip_panel.add_theme_stylebox_override("panel", sp_st)
	dock_vb.add_child(strip_panel)

	var strip_row := HBoxContainer.new()
	strip_row.add_theme_constant_override("separation", 8)
	strip_panel.add_child(strip_row)

	var coin := IconBadge.new()
	coin.custom_minimum_size = Vector2(22, 22)
	coin.icon_name = "money"
	strip_row.add_child(coin)

	_money_label = Label.new()
	_money_label.add_theme_font_size_override("font_size", 16)
	_money_label.modulate = Color(1.0, 0.92, 0.36)
	strip_row.add_child(_money_label)

	_net_label = Label.new()
	_net_label.add_theme_font_size_override("font_size", 12)
	strip_row.add_child(_net_label)

	_station_name_label = Label.new()
	_station_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_station_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_station_name_label.add_theme_font_size_override("font_size", 12)
	_station_name_label.modulate = Color(1.0, 0.96, 0.88)
	strip_row.add_child(_station_name_label)

	_stat_a_label = Label.new()
	_stat_a_label.add_theme_font_size_override("font_size", 12)
	_stat_a_label.modulate = Color(1.0, 0.90, 0.45)
	strip_row.add_child(_stat_a_label)

	_stat_b_label = Label.new()
	_stat_b_label.add_theme_font_size_override("font_size", 12)
	_stat_b_label.modulate = Color(1.0, 0.90, 0.45)
	strip_row.add_child(_stat_b_label)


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
		view.set_anchors_preset(Control.PRESET_FULL_RECT)
		_station_root.add_child(view)


func _select_tab(tab_idx: int) -> void:
	_active_tab = tab_idx
	if _bottom_sheet != null:
		_bottom_sheet.close_sheet()
	for i in range(_station_views.size()):
		_station_views[i].visible = (i == _active_tab)
	_refresh_bottom_counters(SimulationEngine.state)
	_refresh_nav_badges(SimulationEngine.state)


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
		_pause_icon.icon_color = Color(0.98, 0.96, 0.56)
		_apply_button_style(_pause_btn, _style_btn_dark_red)
		_apply_button_style(_speed_btn, _style_btn_blue)
	else:
		_last_play_speed = mult
		_pause_icon.icon_name = "pause"
		_pause_icon.icon_color = Color.WHITE
		_speed_btn.text = "%dx" % mult
		_apply_button_style(_pause_btn, _style_btn_blue)
		_apply_button_style(_speed_btn, _style_btn_green)


func _open_menu_sheet() -> void:
	var s: GameState = SimulationEngine.state
	var ach_txt: String = ""
	if is_instance_valid(AchievementManager):
		ach_txt = "Logros: %d / %d" % [
			AchievementManager.get_unlocked_count(),
			AchievementManager.get_total_count()
		]
	var actions: Array = [
		{
			"icon": "mission",
			"icon_color": Color(0.98, 0.82, 0.24),
			"title": s.mission_title,
			"effect": "%s | %s" % [s.mission_goal_text, ach_txt],
			"cost_text": "Dia %d/%d" % [s.day, s.max_days],
			"accent": Color(0.76, 0.56, 0.14),
			"disabled": false,
			"callback": func() -> void: pass,
		},
		{
			"icon": "pause" if SimulationEngine.speed_multiplier > 0 else "play",
			"icon_color": Color(0.42, 0.80, 0.98),
			"title": "Pausar simulacion" if SimulationEngine.speed_multiplier > 0 else "Reanudar simulacion",
			"effect": "Congela o continua el reloj y los personajes",
			"cost_text": "1x / ||",
			"accent": Color(0.18, 0.48, 0.80),
			"disabled": false,
			"callback": func() -> void: _on_pause_toggled(),
		},
		{
			"icon": "warning",
			"icon_color": Color(0.98, 0.48, 0.34),
			"title": "Reiniciar partida",
			"effect": "Vuelve al Dia 1 con caja y estaciones iniciales",
			"cost_text": "Reset",
			"accent": Color(0.74, 0.20, 0.18),
			"disabled": false,
			"callback": func() -> void: _on_restart_pressed(),
		},
	]
	_bottom_sheet.open_actions(
		"Menu BurgerCorp v%s" % SimConfig.APP_VERSION,
		"Caja: $%d | Rep: %.0f%% | Riesgo: %.0f%%" % [int(roundf(s.money)), s.reputation, s.sanitary_risk],
		actions
	)


func _on_sheet_requested(title: String, subtitle: String, actions: Array) -> void:
	_bottom_sheet.open_actions(title, subtitle, actions)


func _on_state_changed(s: GameState) -> void:
	_day_label.text = "Dia %d / %d" % [s.day, s.max_days]
	_money_label.text = "$%d" % int(roundf(s.money))
	_money_label.modulate = Color(1.0, 0.42, 0.42) if s.money < 0.0 else Color(1.0, 0.92, 0.36)

	var net_sign: String = "+" if s.last_net >= 0.0 else "-"
	_net_label.text = "%s$%d" % [net_sign, int(absf(s.last_net))]
	_net_label.modulate = Color(0.44, 0.98, 0.56) if s.last_net >= 0.0 else Color(1.0, 0.54, 0.48)

	# Reputacion dinamica
	_rep_value_label.text = "%.0f%%" % s.reputation
	_rep_bar.value = s.reputation
	if s.reputation >= 65.0:
		_rep_fill_style.bg_color = Color(0.24, 0.84, 0.42)
	elif s.reputation >= 35.0:
		_rep_fill_style.bg_color = Color(0.98, 0.78, 0.20)
	else:
		_rep_fill_style.bg_color = Color(0.98, 0.26, 0.24)

	# Riesgo dinamico
	_risk_value_label.text = "%.0f%%" % s.sanitary_risk
	_risk_bar.value = s.sanitary_risk
	if s.sanitary_risk < 35.0:
		_risk_fill_style.bg_color = Color(0.24, 0.82, 0.62)
	elif s.sanitary_risk < 65.0:
		_risk_fill_style.bg_color = Color(0.98, 0.70, 0.18)
	else:
		_risk_fill_style.bg_color = Color(0.98, 0.24, 0.22)

	_ticker_label.text = s.last_log

	_farm_station.refresh(s)
	_plant_station.refresh(s)
	_restaurant_station.refresh(s)
	_corporate_station.refresh(s)
	_refresh_bottom_counters(s)
	_refresh_nav_badges(s)


func _refresh_bottom_counters(s: GameState) -> void:
	match _active_tab:
		StationTab.FARM:
			_station_name_label.text = "Granja"
			_stat_a_label.text = "Alim: %.0f" % s.feed_stock
			_stat_b_label.text = "Suelo: %.0f%%" % s.soil_health
		StationTab.PLANT:
			_station_name_label.text = "Planta"
			_stat_a_label.text = "Combos: %.0f" % s.processed_units
			_stat_b_label.text = "Malos: %d" % s.count_sick_slots()
		StationTab.RESTAURANT:
			_station_name_label.text = "Local"
			_stat_a_label.text = "Combos: %.0f" % s.processed_units
			_stat_b_label.text = "Ventas: %d" % s.last_sales
		StationTab.CORPORATE:
			_station_name_label.text = "Corp HQ"
			_stat_a_label.text = "Rep: %.0f%%" % s.reputation
			_stat_b_label.text = "Insp: %.0f%%" % s.inspection_heat


func _refresh_nav_badges(s: GameState) -> void:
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
		var tab: CircleStationButton = _nav_buttons[i]
		tab.is_selected = (i == _active_tab)
		tab.has_alert = flags[i]
		tab.queue_redraw()


func _on_dilemma_triggered(dilemma: DilemmaData) -> void:
	# Desactivado en v1.9 por solicitud del usuario (se retomara en una version futura)
	if not SimConfig.ENABLE_DILEMMAS:
		return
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
		var btn := Button.new()
		btn.text = "%s (%s)" % [str(choice.get("label", "Opcion")), str(choice.get("hint", ""))]
		btn.custom_minimum_size = Vector2(0, 52)
		_apply_button_style(btn, _style_btn_green if i == 0 else _style_btn_dark_red)
		var idx: int = i
		btn.pressed.connect(func() -> void:
			_dilemma_overlay.visible = false
			SimulationEngine.resolve_dilemma(idx)
		)
		_choices_box.add_child(btn)

	_dilemma_overlay.visible = true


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
	_end_title.modulate = Color(0.35, 0.92, 0.52) if victory else Color(0.98, 0.35, 0.35)
	_end_reason.text = reason


func _on_restart_pressed() -> void:
	_end_overlay.visible = false
	_dilemma_overlay.visible = false
	_bottom_sheet.close_sheet()
	SimulationEngine.restart_current_mission()


func _create_compact_meter(icon_key: String, icon_col: Color, title_text: String) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)

	var ico := IconBadge.new()
	ico.custom_minimum_size = Vector2(15, 15)
	ico.icon_name = icon_key
	ico.icon_color = icon_col
	row.add_child(ico)

	var lbl := Label.new()
	lbl.text = title_text
	lbl.custom_minimum_size = Vector2(36, 0)
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.modulate = Color(1.0, 0.95, 0.84)
	row.add_child(lbl)

	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(58, 10)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.28, 0.04, 0.04, 1.0)
	bg.set_corner_radius_all(5)
	var fill := StyleBoxFlat.new()
	fill.bg_color = icon_col
	fill.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)

	var val := Label.new()
	val.custom_minimum_size = Vector2(32, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.add_theme_font_size_override("font_size", 10)
	val.modulate = Color(1.0, 0.95, 0.84)
	row.add_child(val)

	return {"root": row, "value": val, "bar": bar, "fill": fill}


func _apply_button_style(btn: Button, style: StyleBoxFlat) -> void:
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)


class CircleStationButton extends Button:
	var icon_key: String = "farm"
	var label_text: String = "Granja"
	var fill_color: Color = Color(0.24, 0.62, 0.24)
	var icon_tint: Color = Color.WHITE
	var is_selected: bool = false
	var has_alert: bool = false
	var _icon: IconBadge

	func _ready() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(62, 60)
		flat = true

		_icon = IconBadge.new()
		_icon.custom_minimum_size = Vector2(28, 28)
		_icon.icon_name = icon_key
		_icon.icon_color = icon_tint
		_icon.anchor_left = 0.5
		_icon.anchor_right = 0.5
		_icon.anchor_top = 0.40
		_icon.anchor_bottom = 0.40
		_icon.offset_left = -14
		_icon.offset_right = 14
		_icon.offset_top = -14
		_icon.offset_bottom = 14
		add_child(_icon)

	func _draw() -> void:
		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.40
		var r: float = minf(size.x, size.y) * 0.42

		# Sombra + circulo estilo boton arcade 2000s con anillo dorado/rojo
		draw_circle(Vector2(cx, cy + 2.0), r + 3.0, Color(0.20, 0.02, 0.02, 0.55))
		var ring_col: Color = Color(1.0, 0.92, 0.24) if is_selected else Color(0.62, 0.06, 0.06)
		draw_circle(Vector2(cx, cy), r + 3.0, ring_col)
		draw_circle(Vector2(cx, cy), r, fill_color.lightened(0.12) if is_selected else fill_color)

		var font: Font = ThemeDB.fallback_font
		var txt_col: Color = Color(1.0, 0.96, 0.42) if is_selected else Color(1.0, 0.94, 0.88)
		draw_string(font, Vector2(2, size.y - 2), label_text, HORIZONTAL_ALIGNMENT_CENTER, size.x - 4, 10, txt_col)

		if has_alert:
			var bx: float = cx + r * 0.78
			var by: float = cy - r * 0.72
			draw_circle(Vector2(bx, by), 9.5, Color(1.0, 0.92, 0.22))
			draw_circle(Vector2(bx, by), 8.0, Color(0.92, 0.12, 0.12))
			draw_string(font, Vector2(bx - 4.5, by + 4.5), "!", HORIZONTAL_ALIGNMENT_CENTER, 9.0, 12, Color.WHITE)
