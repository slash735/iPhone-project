class_name RestaurantWorld2D
extends Control
## Escenario piloto 2D con Y-sorting real, colisiones, puntos de interaccion
## y personajes animados en 4 direcciones (v1.8 - Fase 1).

signal point_tapped(point_id: String)

const PASSAGE_X_RATIO: float = 0.87

var _world_root: Node2D
var _walls_body: StaticBody2D
var _counter_prop: DepthProp2D
var _rail_prop: DepthProp2D

var _points: Dictionary = {} # point_id -> InteractionPoint
var _worker_actors: Array = [] # 3 slots sincronizados con GameState.workers
var _worker_phases: Array = [0, 1, 2]
var _customer_actors: Array = []

var _burgers_ready: int = 20
var _last_sales: int = 0
var _last_demand: int = 0
var _satisfaction: float = 70.0
var _layout_ready: bool = false

var _tap_feedback_pos: Vector2 = Vector2.ZERO
var _tap_feedback_alpha: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(0, 212)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP

	_world_root = Node2D.new()
	_world_root.y_sort_enabled = true
	add_child(_world_root)

	_build_world_objects()
	resized.connect(_layout_world)
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			call_deferred("_layout_world")
	)
	call_deferred("_layout_world")


func _build_world_objects() -> void:
	_walls_body = StaticBody2D.new()
	_walls_body.collision_layer = 1
	_walls_body.collision_mask = 0
	_world_root.add_child(_walls_body)

	# Props con profundidad Y (los personajes pasan detras y delante de ambos)
	_counter_prop = DepthProp2D.new()
	_counter_prop.configure("counter", 290.0, 26.0, 14.0, "PIDE AQUI")
	_world_root.add_child(_counter_prop)

	_rail_prop = DepthProp2D.new()
	_rail_prop.configure("rail", 180.0, 20.0, 8.0, "")
	_world_root.add_child(_rail_prop)

	# Puntos de interaccion del escenario
	_add_point("grill", "Parrilla", CharacterStateMachine.State.WORK, CharacterStateMachine.Facing.UP, 1.3, true, true, "burger_tray", false, Color(0.98, 0.56, 0.22, 0.78))
	_add_point("register", "Caja", CharacterStateMachine.State.INTERACT, CharacterStateMachine.Facing.DOWN, 1.1, true, true, "", true, Color(0.98, 0.84, 0.24, 0.78))
	_add_point("clean", "Limpiar", CharacterStateMachine.State.WORK, CharacterStateMachine.Facing.DOWN, 1.4, true, true, "", false, Color(0.32, 0.86, 0.72, 0.78))
	_add_point("pickup", "Recoger", CharacterStateMachine.State.INTERACT, CharacterStateMachine.Facing.UP, 1.3, true, false, "burger_tray", false, Color(0.45, 0.84, 0.45, 0.65))
	_add_point("queue_0", "Fila 1", CharacterStateMachine.State.IDLE, CharacterStateMachine.Facing.UP, 1.5, false, false, "", false, Color(0.65, 0.75, 0.90, 0.45))
	_add_point("queue_1", "Fila 2", CharacterStateMachine.State.IDLE, CharacterStateMachine.Facing.UP, 1.5, false, false, "", false, Color(0.65, 0.75, 0.90, 0.45))
	_add_point("queue_2", "Fila 3", CharacterStateMachine.State.IDLE, CharacterStateMachine.Facing.UP, 1.5, false, false, "", false, Color(0.65, 0.75, 0.90, 0.45))

	# 3 Empleados (Worker 1 habilita tambien teclado WASD/flechas en escritorio)
	for i in range(SimConfig.WORKER_COUNT):
		var actor := CharacterController2D.new()
		actor.actor_id = "worker_%d" % i
		actor.profile_id = "worker"
		actor.move_speed = SimConfig.CHAR_DEFAULT_SPEED
		actor.target_height_px = SimConfig.CHAR_TARGET_HEIGHT
		actor.player_controlled = (i == 0)
		actor.visible = false
		var w_idx: int = i
		actor.interaction_finished.connect(func(_a: CharacterController2D, pt: InteractionPoint) -> void:
			_on_worker_interaction_finished(w_idx, pt)
		)
		_world_root.add_child(actor)
		_worker_actors.append(actor)

	# 3 Clientes dinamicos en la zona frontal
	for c in range(3):
		var cust := CharacterController2D.new()
		cust.actor_id = "customer_%d" % c
		cust.profile_id = "customer_1" if (c % 2 == 0) else "customer_2"
		cust.move_speed = SimConfig.CHAR_CUSTOMER_SPEED
		cust.target_height_px = SimConfig.CHAR_TARGET_HEIGHT * 0.96
		cust.visible = false
		var c_idx: int = c
		cust.interaction_finished.connect(func(_a: CharacterController2D, pt: InteractionPoint) -> void:
			_on_customer_interaction_finished(c_idx, pt)
		)
		_world_root.add_child(cust)
		_customer_actors.append(cust)


func _add_point(
	id: String,
	label: String,
	st: int,
	dir: int,
	dur: float,
	locks: bool,
	unint: bool,
	gives_item: String,
	consumes_item: bool,
	col: Color
) -> void:
	var pt := InteractionPoint.new()
	pt.point_id = id
	pt.display_label = label
	pt.interaction_state = st
	pt.facing_direction = dir
	pt.interaction_duration = dur
	pt.locks_movement = locks
	pt.uninterruptible = unint
	pt.gives_carry_item = gives_item
	pt.consumes_carry_item = consumes_item
	pt.marker_color = col
	pt.show_marker = not id.begins_with("queue_")
	_world_root.add_child(pt)
	_points[id] = pt


func _layout_world() -> void:
	var w: float = maxf(320.0, size.x)
	var h: float = maxf(180.0, size.y)

	# Mostrador central (Y = 0.56*h) con pasillo libre a la derecha (x > 0.78*w)
	var counter_w: float = clampf(w * 0.58, 180.0, 310.0)
	_counter_prop.configure("counter", counter_w, 24.0, 14.0, "PIDE AQUI")
	_counter_prop.position = Vector2(w * 0.40, h * 0.58)

	# Barandal de fila en el salon (Y = 0.80*h)
	var rail_w: float = clampf(w * 0.36, 120.0, 195.0)
	_rail_prop.configure("rail", rail_w, 18.0, 8.0, "")
	_rail_prop.position = Vector2(w * 0.45, h * 0.81)

	# Posiciones de los puntos de interaccion
	_points["grill"].position = Vector2(w * 0.22, h * 0.43)
	_points["register"].position = Vector2(w * 0.46, h * 0.45)
	_points["pickup"].position = Vector2(w * 0.55, h * 0.67)
	_points["clean"].position = Vector2(w * 0.20, h * 0.88)
	_points["queue_0"].position = Vector2(w * 0.36, h * 0.68)
	_points["queue_1"].position = Vector2(w * 0.44, h * 0.90)
	_points["queue_2"].position = Vector2(w * 0.68, h * 0.88)

	_rebuild_bounds(w, h)

	if not _layout_ready:
		_layout_ready = true
		var spawn_positions := [
			Vector2(w * 0.28, h * 0.46),
			Vector2(w * 0.54, h * 0.46),
			Vector2(w * 0.72, h * 0.48),
		]
		for i in range(_worker_actors.size()):
			var actor: CharacterController2D = _worker_actors[i]
			actor.position = spawn_positions[i]
		for c in range(_customer_actors.size()):
			var cust: CharacterController2D = _customer_actors[c]
			cust.position = Vector2(w * (0.36 + float(c) * 0.18), h * (0.68 if c == 0 else 0.90))
	else:
		for actor in _worker_actors:
			actor.position = Vector2(
				clampf(actor.position.x, 18.0, w - 18.0),
				clampf(actor.position.y, h * 0.34, h - 10.0)
			)
		for cust in _customer_actors:
			cust.position = Vector2(
				clampf(cust.position.x, 18.0, w - 18.0),
				clampf(cust.position.y, h * 0.64, h - 10.0)
			)

	queue_redraw()


func _rebuild_bounds(w: float, h: float) -> void:
	for child in _walls_body.get_children():
		child.queue_free()

	var thickness: float = 16.0
	var walls := [
		[Vector2(w * 0.5, h * 0.30 - thickness * 0.5), Vector2(w, thickness)], # Techo cocina
		[Vector2(w * 0.5, h - 2.0 + thickness * 0.5), Vector2(w, thickness)], # Borde inferior
		[Vector2(6.0 - thickness * 0.5, h * 0.5), Vector2(thickness, h)], # Pared izquierda
		[Vector2(w - 6.0 + thickness * 0.5, h * 0.5), Vector2(thickness, h)], # Pared derecha
	]
	for spec in walls:
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = spec[1]
		cs.shape = rect
		cs.position = spec[0]
		_walls_body.add_child(cs)


func sync_from_state(s: GameState) -> void:
	_burgers_ready = int(floorf(s.processed_units))
	_last_sales = s.last_sales
	_last_demand = s.last_demand
	_satisfaction = s.satisfaction

	# 1. Sincronizar empleados contratados y estados (star / normal / disabled)
	for i in range(mini(_worker_actors.size(), s.workers.size())):
		var actor: CharacterController2D = _worker_actors[i]
		var w_data: Dictionary = s.workers[i]
		var hired: bool = bool(w_data["hired"])
		var energy: float = float(w_data["energy"])
		var slacking: bool = bool(w_data["slacking"])

		actor.visible = hired
		if not hired:
			actor.cancel_navigation()
			continue

		actor.set_profile("worker_star" if energy >= 85.0 else "worker", SimConfig.CHAR_TARGET_HEIGHT)
		actor.set_disabled(slacking)
		if (not slacking) and (not actor.is_busy()) and _layout_ready:
			_assign_next_worker_task(i)

	# 2. Sincronizar clientes visibles segun fila y satisfaccion
	var active_custs: int = clampi(int(ceilf(float(s.queue_count) / 3.0)), 1, _customer_actors.size())
	var angry: bool = s.satisfaction < 38.0
	for c in range(_customer_actors.size()):
		var cust: CharacterController2D = _customer_actors[c]
		cust.visible = (c < active_custs)
		if not cust.visible:
			cust.cancel_navigation()
			continue
		cust.set_alert(angry)
		if (not angry) and (not cust.is_busy()) and _layout_ready:
			_assign_next_customer_task(c)

	queue_redraw()


func _assign_next_worker_task(w_idx: int) -> void:
	var actor: CharacterController2D = _worker_actors[w_idx]
	if actor.state_machine.is_movement_locked():
		return

	var phase: int = int(_worker_phases[w_idx]) % 3
	var target_id: String = "grill"
	if actor.state_machine.is_carrying():
		target_id = "register"
	elif phase == 2:
		target_id = "clean"
	elif phase == 1:
		target_id = "register"
	else:
		target_id = "grill"

	var pt: InteractionPoint = _points.get(target_id, null)
	if pt == null or not pt.is_available(actor):
		# Buscar alternativa libre
		for alt_id in ["grill", "register", "clean"]:
			var alt_pt: InteractionPoint = _points[alt_id]
			if alt_pt.is_available(actor):
				pt = alt_pt
				break
	if pt != null:
		var via: Array = _compute_counter_waypoints(actor.position, pt.get_stand_position())
		actor.move_to_interaction(pt, via)


func _on_worker_interaction_finished(w_idx: int, _pt: InteractionPoint) -> void:
	_worker_phases[w_idx] = (int(_worker_phases[w_idx]) + 1) % 3
	if w_idx < _worker_actors.size() and _worker_actors[w_idx].visible:
		_assign_next_worker_task(w_idx)


func _assign_next_customer_task(c_idx: int) -> void:
	var cust: CharacterController2D = _customer_actors[c_idx]
	if cust.state_machine.is_movement_locked():
		return
	var target_ids := ["pickup", "queue_0", "queue_1", "queue_2"]
	var pick_id: String = target_ids[(c_idx + int(Time.get_ticks_msec() / 1500)) % target_ids.size()]
	var pt: InteractionPoint = _points.get(pick_id, null)
	if pt != null and pt.is_available(cust):
		var via: Array = _compute_rail_waypoints(cust.position, pt.get_stand_position())
		cust.move_to_interaction(pt, via)


func _on_customer_interaction_finished(c_idx: int, _pt: InteractionPoint) -> void:
	if c_idx < _customer_actors.size() and _customer_actors[c_idx].visible:
		_assign_next_customer_task(c_idx)


func _compute_counter_waypoints(from_pos: Vector2, to_pos: Vector2) -> Array:
	var counter_y: float = _counter_prop.position.y
	var crossing_counter: bool = (from_pos.y < counter_y and to_pos.y > counter_y) or (from_pos.y > counter_y and to_pos.y < counter_y)
	if not crossing_counter:
		return []
	# Rodea el mostrador por el pasillo derecho para evitar colision frontal y lucir el Y-sort
	var pass_x: float = size.x * PASSAGE_X_RATIO
	var before_y: float = counter_y - 24.0 if from_pos.y < counter_y else counter_y + 22.0
	var after_y: float = counter_y + 22.0 if from_pos.y < counter_y else counter_y - 24.0
	return [Vector2(pass_x, before_y), Vector2(pass_x, after_y)]


func _compute_rail_waypoints(from_pos: Vector2, to_pos: Vector2) -> Array:
	var rail_y: float = _rail_prop.position.y
	var crossing_rail: bool = (from_pos.y < rail_y and to_pos.y > rail_y) or (from_pos.y > rail_y and to_pos.y < rail_y)
	if not crossing_rail:
		return []
	var side_x: float = size.x * 0.80
	return [Vector2(side_x, from_pos.y), Vector2(side_x, to_pos.y)]


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var tap_pos: Vector2 = event.position
		_handle_floor_tap(tap_pos)
		accept_event()


func _handle_floor_tap(tap_pos: Vector2) -> void:
	_tap_feedback_pos = tap_pos
	_tap_feedback_alpha = 1.0
	queue_redraw()

	# Buscar el primer empleado contratado y disponible para obedecer el toque
	var active_worker: CharacterController2D = null
	for actor in _worker_actors:
		if actor.visible and not actor.state_machine.is_movement_locked():
			active_worker = actor
			break
	if active_worker == null:
		return

	# Comprobar si el usuario toco cerca de un punto de interaccion
	var clamped := Vector2(
		clampf(tap_pos.x, 20.0, maxf(24.0, size.x - 20.0)),
		clampf(tap_pos.y, size.y * 0.36, maxf(size.y * 0.40, size.y - 12.0))
	)
	for pt_id in ["grill", "register", "clean"]:
		var pt: InteractionPoint = _points[pt_id]
		if tap_pos.distance_to(pt.get_stand_position()) <= 34.0 and pt.is_available(active_worker):
			var via: Array = _compute_counter_waypoints(active_worker.position, pt.get_stand_position())
			active_worker.move_to_interaction(pt, via)
			point_tapped.emit(pt_id)
			return

	var move_via: Array = _compute_counter_waypoints(active_worker.position, clamped)
	move_via.append(clamped)
	active_worker.move_along_path(move_via, null)


func _process(delta: float) -> void:
	if _tap_feedback_alpha > 0.0:
		_tap_feedback_alpha = maxf(0.0, _tap_feedback_alpha - delta * 2.5)
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var bg: Texture2D = ArtAssets.get_tex("restaurant_bg")
	if bg != null:
		ArtAssets.draw_tex_cover(self, bg, rect)
		draw_rect(rect, Color(0.05, 0.06, 0.09, 0.24))
	else:
		draw_rect(rect, Color(0.16, 0.14, 0.18))

	# Anillo sutil en el piso cuando el jugador toca para mover al empleado
	if _tap_feedback_alpha > 0.0:
		var r: float = 8.0 + (1.0 - _tap_feedback_alpha) * 14.0
		draw_arc(_tap_feedback_pos, r, 0.0, TAU, 20, Color(0.98, 0.84, 0.28, _tap_feedback_alpha), 2.0)

	# Cinta superior oscura legible con resumen en vivo
	draw_rect(Rect2(0, 0, size.x, 26), Color(0.06, 0.08, 0.12, 0.84))
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(10, 18), "Combos: %d | Ventas: %d/%d | Satisf: %.0f%% | Toca piso/puesto" % [
		_burgers_ready, _last_sales, _last_demand, _satisfaction
	], HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 11, Color(0.98, 0.96, 0.90))
	draw_rect(rect.grow(-1), Color(0.26, 0.30, 0.38), false, 1.5)
