extends Control
## Controlador de UI prototipo de BurgerCorp (v1.2).
## Solo lee GameState / eventos y envia comandos a SimulationEngine.

enum StationTab { FARM, PLANT, RESTAURANT, CORPORATE }

@onready var _top_hud_panel: PanelContainer = $SafeAreaContainer/RootVBox/TopHUD
@onready var _hud_vbox: VBoxContainer = $SafeAreaContainer/RootVBox/TopHUD/HudVBox
@onready var _station_panel: PanelContainer = $SafeAreaContainer/RootVBox/StationViewport
@onready var _station_root: VBoxContainer = $SafeAreaContainer/RootVBox/StationViewport/StationScroll/StationRoot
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
var _station_containers: Array[VBoxContainer] = []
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

# Referencias Granja
var _farm_feed_label: Label
var _farm_cattle_label: Label
var _farm_raw_out_label: Label
var _farm_soil_label: Label
var _farm_soil_bar: ProgressBar
var _growth_buttons: Array[Button] = []

# Referencias Planta
var _plant_raw_label: Label
var _plant_proc_label: Label
var _plant_cap_label: Label
var _speed_line_buttons: Array[Button] = []
var _qc_buttons: Array[Button] = []

# Referencias Restaurante
var _rest_stock_label: Label
var _rest_sales_label: Label
var _rest_price_label: Label
var _rest_sat_label: Label
var _rest_sat_bar: ProgressBar
var _staff_buttons: Array[Button] = []

# Referencias Corporativo
var _corp_rev_label: Label
var _corp_opex_label: Label
var _corp_heat_label: Label
var _corp_heat_bar: ProgressBar
var _mkt_buttons: Array[Button] = []
var _pr_buttons: Array[Button] = []
var _audit_btn: Button

# Estilos reutilizables
var _style_panel: StyleBoxFlat
var _style_card: StyleBoxFlat
var _style_btn_normal: StyleBoxFlat
var _style_btn_active: StyleBoxFlat
var _style_btn_danger: StyleBoxFlat


func _ready() -> void:
	_init_styles()
	_apply_panel_styles()
	_build_top_hud()
	_build_station_views()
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
	_style_panel.set_content_margin_all(12)
	_style_panel.border_color = Color(0.20, 0.24, 0.32, 1.0)
	_style_panel.set_border_width_all(1)

	_style_card = StyleBoxFlat.new()
	_style_card.bg_color = Color(0.15, 0.18, 0.24, 1.0)
	_style_card.set_corner_radius_all(10)
	_style_card.set_content_margin_all(10)

	_style_btn_normal = StyleBoxFlat.new()
	_style_btn_normal.bg_color = Color(0.20, 0.24, 0.32, 1.0)
	_style_btn_normal.set_corner_radius_all(8)
	_style_btn_normal.set_content_margin_all(8)

	_style_btn_active = StyleBoxFlat.new()
	_style_btn_active.bg_color = Color(0.18, 0.52, 0.85, 1.0)
	_style_btn_active.set_corner_radius_all(8)
	_style_btn_active.set_content_margin_all(8)

	_style_btn_danger = StyleBoxFlat.new()
	_style_btn_danger.bg_color = Color(0.72, 0.22, 0.22, 1.0)
	_style_btn_danger.set_corner_radius_all(8)
	_style_btn_danger.set_content_margin_all(8)


func _apply_panel_styles() -> void:
	_top_hud_panel.add_theme_stylebox_override("panel", _style_panel)
	_station_panel.add_theme_stylebox_override("panel", _style_panel)
	_ticker_panel.add_theme_stylebox_override("panel", _style_panel)
	_dilemma_card.add_theme_stylebox_override("panel", _style_panel)
	_end_card.add_theme_stylebox_override("panel", _style_panel)
	_ticker_label.add_theme_font_size_override("font_size", 13)
	_ticker_label.modulate = Color(0.90, 0.93, 0.98)


# ==============================================================================
# CONSTRUCCION DE UI PROTOTIPO
# ==============================================================================

func _build_top_hud() -> void:
	# Fila 1: Marca + Dia + Controles de velocidad
	var row_top := HBoxContainer.new()
	row_top.add_theme_constant_override("separation", 6)
	_hud_vbox.add_child(row_top)

	var brand := Label.new()
	brand.text = "%s v%s" % [SimConfig.APP_NAME, SimConfig.APP_VERSION]
	brand.add_theme_font_size_override("font_size", 14)
	brand.modulate = Color(0.65, 0.78, 0.95)
	row_top.add_child(brand)

	_day_label = Label.new()
	_day_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_day_label.add_theme_font_size_override("font_size", 15)
	row_top.add_child(_day_label)

	var speed_specs := [["||", 0], ["1x", 1], ["2x", 2]]
	for spec in speed_specs:
		var btn := Button.new()
		btn.text = spec[0]
		btn.custom_minimum_size = Vector2(38, 34)
		var mult: int = spec[1]
		btn.pressed.connect(func() -> void: SimulationEngine.set_speed(mult))
		_apply_button_style(btn, _style_btn_normal)
		row_top.add_child(btn)
		_speed_buttons.append(btn)

	var step_btn := Button.new()
	step_btn.text = "+1d"
	step_btn.custom_minimum_size = Vector2(44, 34)
	step_btn.pressed.connect(func() -> void: SimulationEngine.step_one_day())
	_apply_button_style(step_btn, _style_btn_normal)
	row_top.add_child(step_btn)

	# Fila 2: Mision activa + Contador ligero de logros
	var row_mission := HBoxContainer.new()
	row_mission.add_theme_constant_override("separation", 8)
	_hud_vbox.add_child(row_mission)

	_mission_label = Label.new()
	_mission_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mission_label.add_theme_font_size_override("font_size", 12)
	_mission_label.modulate = Color(0.96, 0.84, 0.45)
	_mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row_mission.add_child(_mission_label)

	_ach_label = Label.new()
	_ach_label.add_theme_font_size_override("font_size", 12)
	_ach_label.modulate = Color(0.68, 0.86, 0.98)
	_ach_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row_mission.add_child(_ach_label)

	# Fila 3: Dinero y Flujo Neto
	var row_money := HBoxContainer.new()
	_hud_vbox.add_child(row_money)

	_money_label = Label.new()
	_money_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_money_label.add_theme_font_size_override("font_size", 24)
	row_money.add_child(_money_label)

	_net_label = Label.new()
	_net_label.add_theme_font_size_override("font_size", 15)
	_net_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row_money.add_child(_net_label)

	# Fila 4: Barras de Reputacion y Riesgo Sanitario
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


func _build_station_views() -> void:
	_station_containers.append(_build_farm_view())
	_station_containers.append(_build_plant_view())
	_station_containers.append(_build_restaurant_view())
	_station_containers.append(_build_corporate_view())

	for view in _station_containers:
		_station_root.add_child(view)


func _build_farm_view() -> VBoxContainer:
	var root := _create_station_root("1. GRANJA - Alimento y Ganado")

	var metrics_card := _create_card(root)
	_farm_feed_label = _add_metric_row(metrics_card, "Stock de Alimento:")
	_farm_cattle_label = _add_metric_row(metrics_card, "Cabezas de Ganado:")
	_farm_raw_out_label = _add_metric_row(metrics_card, "Produccion diaria a Planta:")

	var soil_meter := _create_meter("Salud del Suelo", Color(0.55, 0.78, 0.32))
	metrics_card.add_child(soil_meter["root"])
	_farm_soil_label = soil_meter["value"]
	_farm_soil_bar = soil_meter["bar"]

	var actions_card := _create_card(root)
	_add_section_title(actions_card, "Gestion de Inventario")
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	actions_card.add_child(btn_row)

	var buy_cattle_btn := _create_action_btn("+1 Ganado\n-$%d" % int(SimConfig.CATTLE_BUY_COST))
	buy_cattle_btn.pressed.connect(func() -> void: SimulationEngine.buy_cattle())
	btn_row.add_child(buy_cattle_btn)

	var sell_cattle_btn := _create_action_btn("-1 Ganado\n+$%d" % int(SimConfig.CATTLE_SELL_VALUE))
	sell_cattle_btn.pressed.connect(func() -> void: SimulationEngine.sell_cattle())
	btn_row.add_child(sell_cattle_btn)

	var buy_feed_btn := _create_action_btn("+%d Alim.\n-$%d" % [
		int(SimConfig.FEED_PACK_AMOUNT), int(SimConfig.FEED_PACK_COST)
	])
	buy_feed_btn.pressed.connect(func() -> void: SimulationEngine.buy_feed())
	btn_row.add_child(buy_feed_btn)

	var intensity_card := _create_card(root)
	_add_section_title(intensity_card, "Intensidad de Engorde (Produccion vs Suelo/Riesgo)")
	_growth_buttons = _add_selector_row(
		intensity_card,
		SimConfig.GROWTH_LABELS,
		func(idx: int) -> void: SimulationEngine.set_growth_intensity(idx + 1)
	)
	return root


func _build_plant_view() -> VBoxContainer:
	var root := _create_station_root("2. PLANTA - Procesamiento")

	var metrics_card := _create_card(root)
	_plant_raw_label = _add_metric_row(metrics_card, "Materia Prima en espera:")
	_plant_proc_label = _add_metric_row(metrics_card, "Producto Listo en bodega:")
	_plant_cap_label = _add_metric_row(metrics_card, "Capacidad / Salida ultimo dia:")

	var speed_card := _create_card(root)
	_add_section_title(speed_card, "Velocidad de Linea (Volumen vs Merma y Riesgo)")
	_speed_line_buttons = _add_selector_row(
		speed_card,
		SimConfig.PLANT_SPEED_LABELS,
		func(idx: int) -> void: SimulationEngine.set_line_speed(idx + 1)
	)

	var qc_card := _create_card(root)
	_add_section_title(qc_card, "Control de Calidad (Costo diario vs Mitigacion)")
	_qc_buttons = _add_selector_row(
		qc_card,
		SimConfig.QC_LABELS,
		func(idx: int) -> void: SimulationEngine.set_qc_level(idx)
	)
	return root


func _build_restaurant_view() -> VBoxContainer:
	var root := _create_station_root("3. RESTAURANTE - Ventas y Servicio")

	var metrics_card := _create_card(root)
	_rest_stock_label = _add_metric_row(metrics_card, "Producto disponible:")
	_rest_sales_label = _add_metric_row(metrics_card, "Ventas / Demanda / Sin atender:")

	var sat_meter := _create_meter("Satisfaccion Clientes", Color(0.95, 0.72, 0.22))
	metrics_card.add_child(sat_meter["root"])
	_rest_sat_label = sat_meter["value"]
	_rest_sat_bar = sat_meter["bar"]

	var price_card := _create_card(root)
	_add_section_title(price_card, "Precio del Combo (Margen vs Demanda)")
	var price_row := HBoxContainer.new()
	price_row.add_theme_constant_override("separation", 8)
	price_card.add_child(price_row)

	var dec_btn := _create_action_btn("-$0.50")
	dec_btn.pressed.connect(func() -> void: SimulationEngine.adjust_menu_price(-SimConfig.PRICE_STEP))
	price_row.add_child(dec_btn)

	_rest_price_label = Label.new()
	_rest_price_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rest_price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rest_price_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rest_price_label.add_theme_font_size_override("font_size", 22)
	price_row.add_child(_rest_price_label)

	var inc_btn := _create_action_btn("+$0.50")
	inc_btn.pressed.connect(func() -> void: SimulationEngine.adjust_menu_price(SimConfig.PRICE_STEP))
	price_row.add_child(inc_btn)

	var staff_card := _create_card(root)
	_add_section_title(staff_card, "Personal de Turno (Capacidad diaria)")
	_staff_buttons = _add_selector_row(
		staff_card,
		SimConfig.STAFF_LABELS,
		func(idx: int) -> void: SimulationEngine.set_staff_level(idx + 1)
	)
	return root


func _build_corporate_view() -> VBoxContainer:
	var root := _create_station_root("4. CORPORATIVO - PR e Inspecciones")

	var metrics_card := _create_card(root)
	_corp_rev_label = _add_metric_row(metrics_card, "Ingresos ultimo dia:")
	_corp_opex_label = _add_metric_row(metrics_card, "Costos operativos (OPEX):")

	var heat_meter := _create_meter("Presion de Inspeccion", Color(0.92, 0.48, 0.18))
	metrics_card.add_child(heat_meter["root"])
	_corp_heat_label = heat_meter["value"]
	_corp_heat_bar = heat_meter["bar"]

	var mkt_card := _create_card(root)
	_add_section_title(mkt_card, "Marketing (Impulsa demanda diaria)")
	_mkt_buttons = _add_selector_row(
		mkt_card,
		SimConfig.MARKETING_LABELS,
		func(idx: int) -> void: SimulationEngine.set_marketing_level(idx)
	)

	var pr_card := _create_card(root)
	_add_section_title(pr_card, "Relaciones Publicas / Lobby (Escudo reputacional)")
	_pr_buttons = _add_selector_row(
		pr_card,
		SimConfig.PR_LABELS,
		func(idx: int) -> void: SimulationEngine.set_pr_level(idx)
	)

	var audit_card := _create_card(root)
	_add_section_title(audit_card, "Contencion de Emergencia")
	_audit_btn = _create_action_btn("Auditoria y Limpieza (-$%d | -%.0f Riesgo)" % [
		int(SimConfig.SANITARY_AUDIT_COST), SimConfig.SANITARY_AUDIT_REDUCTION
	])
	_audit_btn.pressed.connect(func() -> void: SimulationEngine.run_sanitary_audit())
	_apply_button_style(_audit_btn, _style_btn_danger)
	audit_card.add_child(_audit_btn)

	return root


func _build_bottom_nav() -> void:
	var titles := ["Granja", "Planta", "Local", "Corp"]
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


# ==============================================================================
# ACTUALIZACION REACTIVA DESDE SIMULATION ENGINE Y ACHIEVEMENT MANAGER
# ==============================================================================

func _select_tab(tab_idx: int) -> void:
	_active_tab = tab_idx
	for i in range(_station_containers.size()):
		_station_containers[i].visible = (i == _active_tab)
		_apply_button_style(_nav_buttons[i], _style_btn_active if i == _active_tab else _style_btn_normal)


func _on_speed_changed(mult: int) -> void:
	for i in range(_speed_buttons.size()):
		_apply_button_style(_speed_buttons[i], _style_btn_active if i == mult else _style_btn_normal)


func _on_state_changed(s: GameState) -> void:
	_day_label.text = "Dia %d / %d" % [s.day, s.max_days]
	_mission_label.text = "%s | %s" % [s.mission_title, s.mission_goal_text]

	_money_label.text = "$%d" % int(roundf(s.money))
	_money_label.modulate = Color(0.95, 0.35, 0.35) if s.money < 0.0 else Color(0.95, 0.97, 1.0)

	var net_sign: String = "+" if s.last_net >= 0.0 else "-"
	_net_label.text = "%s$%d / dia" % [net_sign, int(absf(s.last_net))]
	_net_label.modulate = Color(0.35, 0.85, 0.50) if s.last_net >= 0.0 else Color(0.95, 0.42, 0.38)

	_rep_value_label.text = "%.0f%%" % s.reputation
	_rep_bar.value = s.reputation
	_risk_value_label.text = "%.0f%%" % s.sanitary_risk
	_risk_bar.value = s.sanitary_risk

	_ticker_label.text = s.last_log

	# Granja
	_farm_feed_label.text = "%.1f u (+%.1f/d)" % [s.feed_stock, s.last_feed_prod]
	_farm_cattle_label.text = "%d / %d" % [s.cattle_count, SimConfig.MAX_CATTLE]
	_farm_raw_out_label.text = "%.1f u/dia" % s.last_raw_out
	_farm_soil_label.text = "%.0f%%" % s.soil_health
	_farm_soil_bar.value = s.soil_health
	_highlight_selector(_growth_buttons, s.growth_intensity - 1)

	# Planta
	_plant_raw_label.text = "%.1f u" % s.raw_meat_stock
	_plant_proc_label.text = "%.1f u" % s.processed_units
	var cap: float = SimConfig.PLANT_CAPACITIES[s.line_speed - 1]
	_plant_cap_label.text = "%.0f cap | %.1f proc" % [cap, s.last_processed_out]
	_highlight_selector(_speed_line_buttons, s.line_speed - 1)
	_highlight_selector(_qc_buttons, s.qc_level)

	# Restaurante
	_rest_stock_label.text = "%.1f combos" % s.processed_units
	_rest_sales_label.text = "%d / %d / %d" % [s.last_sales, s.last_demand, s.last_unserved]
	_rest_price_label.text = "$%.2f" % s.menu_price
	_rest_sat_label.text = "%.0f%%" % s.satisfaction
	_rest_sat_bar.value = s.satisfaction
	_highlight_selector(_staff_buttons, s.staff_level - 1)

	# Corporativo
	_corp_rev_label.text = "$%d" % int(roundf(s.last_revenue))
	_corp_opex_label.text = "$%d" % int(roundf(s.last_opex))
	_corp_heat_label.text = "%.0f%%" % s.inspection_heat
	_corp_heat_bar.value = s.inspection_heat
	_highlight_selector(_mkt_buttons, s.marketing_level)
	_highlight_selector(_pr_buttons, s.pr_level)
	_audit_btn.disabled = s.money < SimConfig.SANITARY_AUDIT_COST

	var base_names := ["Granja", "Planta", "Local", "Corp"]
	var warn_flags := [
		s.soil_health < 35.0 or s.feed_stock < 10.0,
		s.raw_meat_stock > SimConfig.RAW_SAFE_BUFFER,
		s.last_unserved > 5 or s.satisfaction < 40.0,
		s.sanitary_risk > 60.0 or s.inspection_heat > 75.0,
	]
	for i in range(4):
		_nav_buttons[i].text = ("%s !" % base_names[i]) if warn_flags[i] else base_names[i]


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
		var btn := _create_action_btn("%s\n(%s)" % [label_text, hint_text] if not hint_text.is_empty() else label_text)
		btn.custom_minimum_size = Vector2(0, 56)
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


# ==============================================================================
# HELPERS DE INTERFAZ
# ==============================================================================

func _create_station_root(title_text: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)

	var header := Label.new()
	header.text = title_text
	header.add_theme_font_size_override("font_size", 17)
	header.modulate = Color(0.82, 0.90, 1.0)
	box.add_child(header)
	return box


func _create_card(parent: Control) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(panel)

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	panel.add_child(inner)
	return inner


func _add_section_title(parent: Control, text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.modulate = Color(0.72, 0.78, 0.88)
	parent.add_child(lbl)


func _add_metric_row(parent: Control, key_text: String) -> Label:
	var row := HBoxContainer.new()
	parent.add_child(row)

	var key_lbl := Label.new()
	key_lbl.text = key_text
	key_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	key_lbl.add_theme_font_size_override("font_size", 14)
	key_lbl.modulate = Color(0.78, 0.82, 0.90)
	row.add_child(key_lbl)

	var val_lbl := Label.new()
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_size_override("font_size", 14)
	row.add_child(val_lbl)
	return val_lbl


func _create_meter(title_text: String, fill_color: Color) -> Dictionary:
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 3)

	var header := HBoxContainer.new()
	root.add_child(header)

	var lbl := Label.new()
	lbl.text = title_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.modulate = Color(0.78, 0.82, 0.90)
	header.add_child(lbl)

	var val := Label.new()
	val.add_theme_font_size_override("font_size", 12)
	header.add_child(val)

	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 12)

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


func _create_action_btn(text: String) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 50)
	btn.add_theme_font_size_override("font_size", 13)
	_apply_button_style(btn, _style_btn_normal)
	return btn


func _add_selector_row(parent: Control, labels: PackedStringArray, callback: Callable) -> Array[Button]:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)

	var buttons: Array[Button] = []
	for i in range(labels.size()):
		var btn := _create_action_btn(labels[i])
		var idx: int = i
		btn.pressed.connect(func() -> void: callback.call(idx))
		row.add_child(btn)
		buttons.append(btn)
	return buttons


func _highlight_selector(buttons: Array[Button], active_idx: int) -> void:
	for i in range(buttons.size()):
		_apply_button_style(buttons[i], _style_btn_active if i == active_idx else _style_btn_normal)


func _apply_button_style(btn: Button, style: StyleBoxFlat) -> void:
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)
