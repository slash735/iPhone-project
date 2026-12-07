class_name RestaurantStation
extends Control
## Estacion 3 (v1.9): Restaurante a pantalla completa con personajes 2D interactivos
## y acceso rapido flotante a Precio y Acciones del Local.

signal sheet_requested(title: String, subtitle: String, actions: Array)

var _world: RestaurantWorld2D
var _price_pill: Button
var _manage_pill: Button


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true

	_world = RestaurantWorld2D.new()
	_world.set_anchors_preset(Control.PRESET_FULL_RECT)
	_world.worker_tapped.connect(func(idx: int) -> void: _open_local_sheet(idx))
	_world.hire_spot_tapped.connect(func(idx: int) -> void: _open_local_sheet(idx))
	_world.counter_tapped.connect(_open_price_sheet)
	_world.clean_tapped.connect(func() -> void: _open_local_sheet(-1))
	add_child(_world)

	# Pastillas flotantes compactas en la esquina inferior (zona del pulgar, >= 44px)
	var quick_row := HBoxContainer.new()
	quick_row.anchor_left = 0.0
	quick_row.anchor_right = 1.0
	quick_row.anchor_top = 1.0
	quick_row.anchor_bottom = 1.0
	quick_row.offset_left = 10
	quick_row.offset_right = -10
	quick_row.offset_top = -54
	quick_row.offset_bottom = -8
	quick_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quick_row.add_theme_constant_override("separation", 8)
	add_child(quick_row)

	_price_pill = _make_pill("Precio: $6.50", Color(0.84, 0.14, 0.12, 0.94))
	_price_pill.pressed.connect(_open_price_sheet)
	quick_row.add_child(_price_pill)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quick_row.add_child(spacer)

	_manage_pill = _make_pill("Gestion Local", Color(0.14, 0.52, 0.86, 0.94))
	_manage_pill.pressed.connect(func() -> void: _open_local_sheet(-1))
	quick_row.add_child(_manage_pill)


func refresh(s: GameState) -> void:
	_world.sync_from_state(s)
	_price_pill.text = "Precio: $%.2f" % s.menu_price


func _open_price_sheet() -> void:
	var s: GameState = SimulationEngine.state
	var actions: Array = [
		{
			"icon": "tag",
			"icon_color": Color(0.35, 0.85, 0.52),
			"title": "Bajar precio (-$0.50)",
			"effect": "Sube demanda y satisfaccion | baja margen por combo",
			"cost_text": "$%.2f" % maxf(SimConfig.MIN_MENU_PRICE, s.menu_price - SimConfig.PRICE_STEP),
			"accent": Color(0.20, 0.54, 0.38),
			"disabled": s.menu_price <= SimConfig.MIN_MENU_PRICE,
			"callback": func() -> void: SimulationEngine.adjust_menu_price(-SimConfig.PRICE_STEP),
		},
		{
			"icon": "tag",
			"icon_color": Color(0.95, 0.72, 0.22),
			"title": "Subir precio (+$0.50)",
			"effect": "Sube margen inmediato | baja demanda y satisfaccion",
			"cost_text": "$%.2f" % minf(SimConfig.MAX_MENU_PRICE, s.menu_price + SimConfig.PRICE_STEP),
			"accent": Color(0.72, 0.44, 0.16),
			"disabled": s.menu_price >= SimConfig.MAX_MENU_PRICE,
			"callback": func() -> void: SimulationEngine.adjust_menu_price(SimConfig.PRICE_STEP),
		},
	]
	sheet_requested.emit(
		"Ajustar Precio del Combo",
		"Precio actual: $%.2f | Ventas: %d/%d | Satisfaccion: %.0f%%" % [
			s.menu_price, s.last_sales, s.last_demand, s.satisfaction
		],
		actions
	)


func _open_local_sheet(worker_idx: int) -> void:
	var s: GameState = SimulationEngine.state
	var actions: Array = []

	var free_idx: int = -1
	if worker_idx >= 0 and worker_idx < s.workers.size() and not bool(s.workers[worker_idx]["hired"]):
		free_idx = worker_idx
	else:
		for i in range(s.workers.size()):
			if not bool(s.workers[i]["hired"]):
				free_idx = i
				break

	if free_idx >= 0:
		var target_hire: int = free_idx
		actions.append({
			"icon": "chef",
			"icon_color": Color(0.96, 0.86, 0.42),
			"title": "Contratar personal (Puesto %d)" % (target_hire + 1),
			"effect": "+%d clientes/dia | +$%d/dia gasto fijo" % [
				SimConfig.WORKER_ACTIVE_CAPACITY, int(SimConfig.WORKER_DAILY_OPEX)
			],
			"cost_text": "-$%d" % int(SimConfig.WORKER_HIRE_COST),
			"accent": Color(0.22, 0.52, 0.78),
			"disabled": s.money < SimConfig.WORKER_HIRE_COST,
			"callback": func() -> void: SimulationEngine.restaurant_hire_worker(target_hire),
		})

	if worker_idx >= 0 and worker_idx < s.workers.size() and bool(s.workers[worker_idx]["hired"]):
		var target_w: int = worker_idx
		actions.append({
			"icon": "warning",
			"icon_color": Color(0.96, 0.44, 0.28),
			"title": "Reganar Empleado %d" % (target_w + 1),
			"effect": "+45%% energia al instante | -1.5%% reputacion",
			"cost_text": "Gratis",
			"accent": Color(0.72, 0.28, 0.20),
			"disabled": false,
			"callback": func() -> void: SimulationEngine.restaurant_scold_worker(target_w),
		})

	actions.append({
		"icon": "trophy",
		"icon_color": Color(0.96, 0.78, 0.22),
		"title": "Motivar equipo",
		"effect": "Energia 100%% a todo el personal | +8%% satisfaccion",
		"cost_text": "-$%d" % int(SimConfig.RESTAURANT_MOTIVATE_COST),
		"accent": Color(0.68, 0.50, 0.16),
		"disabled": s.money < SimConfig.RESTAURANT_MOTIVATE_COST,
		"callback": func() -> void: SimulationEngine.restaurant_motivate_team(),
	})

	actions.append({
		"icon": "broom",
		"icon_color": Color(0.32, 0.84, 0.68),
		"title": "Limpiar local",
		"effect": "+%.0f%% satisfaccion clientes | -%.0f%% riesgo sanitario" % [
			SimConfig.RESTAURANT_CLEAN_SAT_GAIN, SimConfig.RESTAURANT_CLEAN_RISK_RELIEF
		],
		"cost_text": "-$%d" % int(SimConfig.RESTAURANT_CLEAN_COST),
		"accent": Color(0.18, 0.56, 0.46),
		"disabled": s.money < SimConfig.RESTAURANT_CLEAN_COST,
		"callback": func() -> void: SimulationEngine.restaurant_clean_store(),
	})

	actions.append({
		"icon": "tag",
		"icon_color": Color(0.65, 0.78, 0.96),
		"title": "Ajustar precio ($%.2f)" % s.menu_price,
		"effect": "Subir o bajar precio del combo en $0.50",
		"cost_text": "Abrir",
		"accent": Color(0.28, 0.38, 0.56),
		"disabled": false,
		"keep_open": true,
		"callback": func() -> void: _open_price_sheet(),
	})

	sheet_requested.emit(
		"Restaurante - Gestion del Local",
		"Satisfaccion: %.0f%% | Combos listos: %.0f | Fila: %d" % [s.satisfaction, s.processed_units, s.queue_count],
		actions
	)


func _make_pill(txt: String, bg: Color) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(138, 46)
	btn.add_theme_font_size_override("font_size", 13)
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = Color(0.98, 0.84, 0.22)
	st.set_border_width_all(2)
	st.set_corner_radius_all(14)
	st.set_content_margin_all(8)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("pressed", st)
	return btn
