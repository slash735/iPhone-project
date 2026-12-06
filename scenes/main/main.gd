extends Control
## Shell principal de BurgerCorp (v1.5).
## Orquesta el TopHUD compacto, las 4 estaciones 2D modulares y los modales.

enum StationTab { FARM, PLANT, RESTAURANT, CORPORATE }

@onready var _top_hud_panel: PanelContainer = $SafeAreaContainer/RootVBox/TopHUD
@onready var _hud_vbox: VBoxContainer = $SafeAreaContainer/RootVBox/TopHUD/HudVBox
@onready var _station_panel: PanelContainer = $SafeAreaContainer/RootVBox/StationViewport
@onready var _station_root: VBoxContainer = $SafeAreaContainer/RootVBox/StationViewport/StationRoot
@onready var _ticker_panel: PanelContainer = $SafeAreaContainer/RootVBox/TickerPanel
@onready var _ticker_label: Label = $SafeAreaContainer/RootVBox/TickerPanel/TickerLabel
@onready var _bottom_nav: HBoxContainer = $SafeAreaContainer/RootVBox/BottomNav

@onready var _dilemma_overlay: ColorRect = $DilemmaOverlay
@onready var _dilemma_card: PanelContainer = $DilemmaOverlay/Center/DilemmaCard
@onready var _advisor_label: Label = $DilemmaOverlay/Center/DilemmaCard/DilemmaVBox/AdvisorLabel
@onready var _dilemma_title: Label = $DilemmaOverlay/Center/DilemmaCard/DilemmaVBox/DilemmaTitle
@onready var _dilemma_desc: Label = $DilemmaOverlay/Center/DilemmaCard/DilemmaVBox/DilemmaDesc
@onready var _choices_box: VBoxContainer = $DilemmaOverlay/Center/DilemmaCard/DilemmaVBox/ChoicesBox

@onready var _end_overlay: ColorRect = $EndOverlay
@onready var _end_card: PanelContainer = $EndOverlay/Center/EndCard
@onready var _end_title: Label = $EndOverlay/Center/EndCard/EndVBox/EndTitle
@onready var _end_reason: Label = $EndOverlay/Center/EndCard/EndVBox/EndReason
@onready var _restart_btn: Button = $EndOverlay/Center/EndCard/EndVBox/RestartButton

var _active_tab: int = StationTab.FARM
var _farm_station: FarmStation
var _plant_station: PlantStation
var _restaurant_station: RestaurantStation
var _corporate_station: CorporateStation
var _station_views: Array[Control] = []
var _nav_buttons: Array[Button] = []

# Referencias HUD
var _mission_label: Label
var _ach_label: Label
var _day_label: Label
var _money_label: Label
var _net_label: Label
var _rep_value_label: Label
var _rep_bar: ProgressBar
var _risk_value_label: Label
var _risk_bar: ProgressBar
var _speed_buttons: Array[Button] = []

# Estilos base
var _style_panel: StyleBoxFlat
var _style_btn_normal: StyleBoxFlat
var _style_btn_active: StyleBoxFlat
var _style_btn_alert: StyleBoxFlat


func _ready() -> void:
	_init_styles()
	_apply_panel_styles()
	_build_top_hud()
	_build_stations()
	_build_bottom_nav()

	_restart_btn.pressed.connect(_on_restart_pressed)
	_apply_button_style(_restart_btn, _style_btn_active)
	_end_title.add_theme_font_size_override("font_size", 24)
	_end_reason.add_theme_font_size_override("font_size", 15)

	_advisor_label.add_theme_font_size_override("font_size", 13)
	_advisor_label.modulate = Color(0.95, 0.78, 0.32)
	_dilemma_title.add_theme_font_size_override("font_size", 20)
	_dilemma_desc.add_theme_font_size_override("font_size", 14)
	_dilemma_desc.modulate = Color(0.86, 0.90, 0.96)

	SimulationEngine.state_changed.connect(_on_state_changed)
	SimulationEngine.speed_changed.connect(_on_speed_changed)
	SimulationEngine.dilemma_triggered.connect(_on_dilemma_triggered)
	SimulationEngine.game_ended.connect(_on_game_ended)

	if is_instance_valid(AchievementManager):
		AchievementManager.achievement_unlocked.connect(_on_achievement_unlocked)

	_select_tab(StationTab.FARM)
	_on_state_changed(SimulationEngine.state)
	_on_speed_changed(SimulationEngine.speed_multiplier)
	_refresh_achievement_counter()

	if SimulationEngine.active_dilemma != null:
		_on_dilemma_triggered(SimulationEngine.active_dilemma)


func _init_styles() -> void:
	_style_panel = StyleBoxFlat.new()
	_style_panel.bg_color = Color(0.11, 0.13, 0.18, 1.0)
	_style_panel.set_corner_radius_all(12)
	_style_panel.set_content_margin_all(10)
	_style_panel.border_color = Color(0.20, 0.24, 0.32, 1.0)
	_style_panel.set_border_width_all(1)

	_style_btn_normal = StyleBoxFlat.new()
	_style_btn_normal.bg_color = Color(0.20, 0.24, 0.32, 1.0)
	_style_btn_normal.set_corner_radius_all(8)
	_style_btn_normal.set_content_margin_all(6)

	_style_btn_active = StyleBoxFlat.new()
	_style_btn_active.bg_color = Color(0.18, 0.52, 0.85, 1.0)
	_style_btn_active.set_corner_radius_all(8)
	_style_btn_active.set_content_margin_all(6)

	_style_btn_alert = StyleBoxFlat.new()
	_style_btn_alert.bg_color = Color(0.76, 0.24, 0.20, 1.0)
	_style_btn_alert.set_corner_radius_all(8)
	_style_btn_alert.set_content_margin_all(6)


func _apply_panel_styles() -> void:
	_top_hud_panel.add_theme_stylebox_override("panel", _style_panel)
	_station_panel.add_theme_stylebox_override("panel", _style_panel)
	_ticker_panel.add_theme_stylebox_override("panel", _style_panel)
	_dilemma_card.add_theme_stylebox_override("panel", _style_panel)
	_end_card.add_theme_stylebox_override("panel", _style_panel)
	_ticker_label.add_theme_font_size_override("font_size", 12)
	_ticker_label.modulate = Color(0.90, 0.93, 0.98)


func _build_top_hud() -> void:
	# Fila 1: Marca + Dia + Velocidad
	var row_top := HBoxContainer.new()
	row_top.add_theme_constant_override("separation", 6)
	_hud_vbox.add_child(row_top)

	var brand := Label.new()
	brand.text = "%s v%s" % [SimConfig.APP_NAME, SimConfig.APP_VERSION]
	brand.add_theme_font_size_override("font_size", 13)
	brand.modulate = Color(0.65, 0.78, 0.95)
	row_top.add_child(brand)

	_day_label = Label.new()
	_day_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_day_label.add_theme_font_size_override("font_size", 14)
	row_top.add_child(_day_label)

	var speed_specs := [["||", 0], ["1x", 1], ["2x", 2]]
	for spec in speed_specs:
		var btn := Button.new()
		btn.text = str(spec[0])
		btn.custom_minimum_size = Vector2(36, 32)
		var mult: int = int(spec[1])
		btn.pressed.connect(func() -> void: SimulationEngine.set_speed(mult))
		_apply_button_style(btn, _style_btn_normal)
		row_top.add_child(btn)
		_speed_buttons.append(btn)

	var step_btn := Button.new()
	step_btn.text = "+1d"
	step_btn.custom_minimum_size = Vector2(42, 32)
	step_btn.pressed.connect(func() -> void: SimulationEngine.step_one_day())
	_apply_button_style(step_btn, _style_btn_normal)
	row_top.add_child(step_btn)

	# Fila 2: Dinero + Neto + Logros
	var row_money := HBoxContainer.new()
	row_money.add_theme_constant_override("separation", 8)
	_hud_vbox.add_child(row_money)

	_money_label = Label.new()
	_money_label.add_theme_font_size_override("font_size", 22)
	row_money.add_child(_money_label)

	_net_label = Label.new()
	_net_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_net_label.add_theme_font_size_override("font_size", 14)
	row_money.add_child(_net_label)

	_ach_label = Label.new()
	_ach_label.add_theme_font_size_override("font_size", 12)
	_ach_label.modulate = Color(0.68, 0.86, 0.98)
	row_money.add_child(_ach_label)

	# Fila 3: Meta compacta
	_mission_label = Label.new()
	_mission_label.add_theme_font_size_override("font_size", 11)
	_mission_label.modulate = Color(0.96, 0.84, 0.45)
	_hud_vbox.add_child(_mission_label)

	# Fila 4: Barras de Reputacion y Riesgo
	var row_bars := HBoxContainer.new()
	row_bars.add_theme_constant_override("separation", 12)
	_hud_vbox.add_child(row_bars)

	var rep_box := _create_meter("Reputacion", Color(0.22, 0.72, 0.45))
	row_bars.add_child(rep_box["root"])
	_rep_value_label = rep_box["value"]
	_rep_bar = rep_box["bar"]

	var risk_box := _create_meter("Riesgo Sanitario", Color(0.86, 0.30, 0.25))
	row_bars.add_child(risk_box["root"])
	_risk_value_label = risk_box["value"]
	_risk_bar = risk_box["bar"]


func _build_stations() -> void:
	_farm_station = FarmStation.new()
	_plant_station = PlantStation.new()
	_restaurant_station = RestaurantStation.new()
	_corporate_station = CorporateStation.new()

	_station_views = [_farm_station, _plant_station, _restaurant_station, _corporate_station]
	for view in _station_views:
		_station_root.add_child(view)


func _build_bottom_nav() -> void:
	var titles := ["Granja", "Planta", "Local", "Oficina"]
	for i in range(titles.size()):
		var btn := Button.new()
		btn.text = titles[i]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 15)
		var tab_idx: int = i
		btn.pressed.connect(func() -> void: _select_tab(tab_idx))
		_bottom_nav.add_child(btn)
		_nav_buttons.append(btn)


func _select_tab(tab_idx: int) -> void:
	_active_tab = tab_idx
	for i in range(_station_views.size()):
		_station_views[i].visible = (i == _active_tab)
	_refresh_nav_styles(SimulationEngine.state)


func _on_speed_changed(mult: int) -> void:
	for i in range(_speed_buttons.size()):
		_apply_button_style(_speed_buttons[i], _style_btn_active if i == mult else _style_btn_normal)


func _on_state_changed(s: GameState) -> void:
	_day_label.text = "Dia %d/%d" % [s.day, s.max_days]
	_mission_label.text = "%s  |  %s" % [s.mission_title, s.mission_goal_text]

	_money_label.text = "$%d" % int(roundf(s.money))
	_money_label.modulate = Color(0.95, 0.35, 0.35) if s.money < 0.0 else Color(0.95, 0.97, 1.0)

	var net_sign: String = "+" if s.last_net >= 0.0 else "-"
	_net_label.text = " (%s$%d/d)" % [net_sign, int(absf(s.last_net))]
	_net_label.modulate = Color(0.35, 0.85, 0.50) if s.last_net >= 0.0 else Color(0.95, 0.42, 0.38)

	_rep_value_label.text = "%.0f%%" % s.reputation
	_rep_bar.value = s.reputation
	_risk_value_label.text = "%.0f%%" % s.sanitary_risk
	_risk_bar.value = s.sanitary_risk
	_ticker_label.text = s.last_log

	_farm_station.refresh(s)
	_plant_station.refresh(s)
	_restaurant_station.refresh(s)
	_corporate_station.refresh(s)
	_refresh_nav_styles(s)


func _refresh_nav_styles(s: GameState) -> void:
	var base_names := ["Granja", "Planta", "Local", "Oficina"]
	var warn_flags := [
		s.soil_health < 40.0 or s.feed_stock < 10.0,
		s.count_sick_slots() > 0,
		s.count_slacking_workers() > 0 or s.last_unserved > 5,
		s.sanitary_risk > 60.0 or s.inspection_heat > 75.0,
	]
	for i in range(4):
		_nav_buttons[i].text = ("%s !" % base_names[i]) if warn_flags[i] else base_names[i]
		if i == _active_tab:
			_apply_button_style(_nav_buttons[i], _style_btn_active)
		elif warn_flags[i]:
			_apply_button_style(_nav_buttons[i], _style_btn_alert)
		else:
			_apply_button_style(_nav_buttons[i], _style_btn_normal)


func _on_dilemma_triggered(dilemma: DilemmaData) -> void:
	_advisor_label.text = "%s — %s" % [dilemma.advisor_name.to_upper(), dilemma.advisor_role]
	_dilemma_title.text = dilemma.title
	_dilemma_desc.text = dilemma.description

	for child in _choices_box.get_children():
		child.queue_free()

	for i in range(dilemma.choices.size()):
		var choice: Dictionary = dilemma.choices[i]
		var label_text: String = str(choice.get("label", "Opcion"))
		var hint_text: String = str(choice.get("hint", ""))
		var btn := Button.new()
		btn.text = "%s\n(%s)" % [label_text, hint_text] if not hint_text.is_empty() else label_text
		btn.custom_minimum_size = Vector2(0, 56)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 13)
		_apply_button_style(btn, _style_btn_active if i == 0 else _style_btn_normal)
		var idx: int = i
		btn.pressed.connect(func() -> void:
			_dilemma_overlay.visible = false
			SimulationEngine.resolve_dilemma(idx)
		)
		_choices_box.add_child(btn)

	_dilemma_overlay.visible = true


func _on_achievement_unlocked(achievement: Dictionary) -> void:
	_refresh_achievement_counter()
	_ticker_label.text = "[LOGRO] %s: %s" % [
		str(achievement.get("title", "")),
		str(achievement.get("description", ""))
	]


func _refresh_achievement_counter() -> void:
	if is_instance_valid(AchievementManager):
		_ach_label.text = "Logros %d/%d" % [
			AchievementManager.get_unlocked_count(),
			AchievementManager.get_total_count()
		]


func _on_game_ended(victory: bool, reason: String) -> void:
	_dilemma_overlay.visible = false
	_end_overlay.visible = true
	_end_title.text = "MISION CUMPLIDA" if victory else "MISION FALLIDA"
	_end_title.modulate = Color(0.35, 0.88, 0.52) if victory else Color(0.95, 0.35, 0.35)
	_end_reason.text = reason


func _on_restart_pressed() -> void:
	_end_overlay.visible = false
	_dilemma_overlay.visible = false
	SimulationEngine.restart_current_mission()


func _create_meter(title_text: String, fill_color: Color) -> Dictionary:
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 2)

	var header := HBoxContainer.new()
	root.add_child(header)

	var lbl := Label.new()
	lbl.text = title_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.modulate = Color(0.78, 0.82, 0.90)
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
	bg.bg_color = Color(0.08, 0.10, 0.14, 1.0)
	bg.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	root.add_child(bar)

	return {"root": root, "value": val, "bar": bar}


func _apply_button_style(btn: Button, style: StyleBoxFlat) -> void:
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)
