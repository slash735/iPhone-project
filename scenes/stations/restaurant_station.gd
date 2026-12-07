class_name RestaurantStation
extends VBoxContainer
## Estacion 3 (v1.8): Escenario 2D con Y-sorting, puntos de interaccion y personajes animados en 4 direcciones.

signal sheet_requested(title: String, subtitle: String, actions: Array)

var _world: RestaurantWorld2D
var _worker_tiles: Array = []
var _price_btn: Button
var _actions_btn: Button


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)

	_world = RestaurantWorld2D.new()
	add_child(_world)

	var staff_row := HBoxContainer.new()
	staff_row.add_theme_constant_override("separation", 8)
	staff_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(staff_row)

	for i in range(SimConfig.WORKER_COUNT):
		var tile := WorkerTile.new()
		tile.worker_index = i
		var idx: int = i
		tile.pressed.connect(func() -> void: _open_local_sheet(idx))
		staff_row.add_child(tile)
		_worker_tiles.append(tile)

	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 8)
	bottom_row.custom_minimum_size = Vector2(0, 52)
	add_child(bottom_row)

	_price_btn = _make_btn("Precio: $6.50", Color(0.30, 0.36, 0.50))
	_price_btn.pressed.connect(_open_price_sheet)
	bottom_row.add_child(_price_btn)

	_actions_btn = _make_btn("Acciones Local", Color(0.74, 0.24, 0.18))
	_actions_btn.pressed.connect(func() -> void: _open_local_sheet(-1))
	bottom_row.add_child(_actions_btn)


func refresh(s: GameState) -> void:
	_world.sync_from_state(s)

	_price_btn.text = "Precio: $%.2f" % s.menu_price

	for i in range(mini(_worker_tiles.size(), s.workers.size())):
		var tile: WorkerTile = _worker_tiles[i]
		var w: Dictionary = s.workers[i]
		tile.hired = bool(w["hired"])
		tile.energy = float(w["energy"])
		tile.slacking = bool(w["slacking"])
		tile.queue_redraw()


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
		"Precio actual: $%.2f | Ventas ultimo dia: %d/%d" % [s.menu_price, s.last_sales, s.last_demand],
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
			"title": "Reganar Puesto %d" % (target_w + 1),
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


func _make_btn(txt: String, bg: Color) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 14)
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_corner_radius_all(10)
	st.set_content_margin_all(8)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("pressed", st)
	return btn


class WorkerTile extends Button:
	var worker_index: int = 0
	var hired: bool = false
	var energy: float = 100.0
	var slacking: bool = false
	var _t: float = 0.0

	func _ready() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, 122)
		flat = true

	func _process(delta: float) -> void:
		_t += delta * 4.0
		if slacking:
			queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var font: Font = ThemeDB.fallback_font

		if not hired:
			draw_rect(rect, Color(0.12, 0.14, 0.20, 0.92))
			draw_rect(rect.grow(-4), Color(0.30, 0.36, 0.48), false, 2.0)
			draw_string(font, Vector2(6, size.y * 0.45), "+ CONTRATAR", HORIZONTAL_ALIGNMENT_CENTER, size.x - 12, 13, Color(0.76, 0.90, 1.0))
			draw_string(font, Vector2(6, size.y * 0.62), "-$%d" % int(SimConfig.WORKER_HIRE_COST), HORIZONTAL_ALIGNMENT_CENTER, size.x - 12, 12, Color(0.55, 0.86, 0.62))
			return

		var bg: Color = Color(0.36, 0.18, 0.12) if slacking else (Color(0.18, 0.28, 0.22) if energy >= 85.0 else Color(0.15, 0.20, 0.28))
		draw_rect(rect, bg)

		var w_key: String = "worker_tired" if slacking else ("worker_star" if energy >= 85.0 else "worker_happy")
		var bob: float = sin(_t) * 2.0 if slacking else 0.0
		ArtAssets.draw_tex_fit(self, ArtAssets.get_tex(w_key), Rect2(8, 6 + bob, size.x - 16, size.y - 36))

		if slacking:
			draw_string(font, Vector2(size.x - 40, 22 + bob), "Zzz!", HORIZONTAL_ALIGNMENT_LEFT, 36, 13, Color(1.0, 0.86, 0.28))

		var e_t: float = clampf(energy / 100.0, 0.0, 1.0)
		draw_rect(Rect2(8, size.y - 24, size.x - 16, 6), Color(0.08, 0.10, 0.12))
		var e_col: Color = Color(0.95, 0.35, 0.25) if slacking else Color(0.32, 0.84, 0.48)
		draw_rect(Rect2(8, size.y - 24, (size.x - 16) * e_t, 6), e_col)

		var status_txt: String = "AGOTADO!" if slacking else "Puesto %d (%.0f%%)" % [worker_index + 1, energy]
		draw_string(font, Vector2(6, size.y - 6), status_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x - 12, 11, Color(0.96, 0.96, 0.98))

		var bcol: Color = Color(0.98, 0.54, 0.18) if slacking else Color(0.28, 0.34, 0.44)
		draw_rect(rect.grow(-1.5), bcol, false, 3.0 if slacking else 1.5)
