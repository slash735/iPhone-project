class_name RestaurantWorld2D
extends Control
## Escenario 2D a pantalla completa del Restaurante (v1.9).
## - Y-sorting real con mostrador y barandal (DepthProp2D).
## - Personajes en 4 direcciones (CharacterController2D + FSM 7 estados).
## - Puestos tactiles directos en escena: Parrilla, Caja/Precio, Empleados, Contratar y Limpiar.

signal worker_tapped(worker_idx: int)
signal hire_spot_tapped(worker_idx: int)
signal counter_tapped()
signal clean_tapped()

const PASSAGE_X_RATIO: float = 0.87

var _world_root: Node2D
var _walls_body: StaticBody2D
var _counter_prop: DepthProp2D
var _rail_prop: DepthProp2D

var _points: Dictionary = {}
var _worker_actors: Array = []
var _worker_phases: Array = [0, 1, 2]
var _hire_spots: Array = []
var _customer_actors: Array = []

var _layout_ready: bool = false
var _last_state: GameState = null
var _tap_feedback_pos: Vector2 = Vector2.ZERO
var _tap_feedback_alpha: float = 0.0


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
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

	# Props con profundidad Y (personajes pasan detras y delante)
	_counter_prop = DepthProp2D.new()
	_counter_prop.configure("counter", 310.0, 36.0, 16.0, "PIDE AQUI")
	_world_root.add_child(_counter_prop)

	_rail_prop = DepthProp2D.new()
	_rail_prop.configure("rail", 210.0, 26.0, 10.0, "")
	_world_root.add_child(_rail_prop)

	# Puntos de interaccion
	_add_point("grill", "PARRILLA", CharacterStateMachine.State.WORK, CharacterStateMachine.Facing.UP, 1.3, true, true, "burger_tray", false, Color(0.98, 0.56, 0.20, 0.85))
	_add_point("register", "CAJA", CharacterStateMachine.State.INTERACT, CharacterStateMachine.Facing.DOWN, 1.1, true, true, "", true, Color(0.98, 0.84, 0.22, 0.85))
	_add_point("clean", "LIMPIAR", CharacterStateMachine.State.WORK, CharacterStateMachine.Facing.DOWN, 1.4, true, true, "", false, Color(0.30, 0.88, 0.72, 0.85))
	_add_point("pickup", "RECOGER", CharacterStateMachine.State.INTERACT, CharacterStateMachine.Facing.UP, 1.3, true, false, "burger_tray", false, Color(0.45, 0.86, 0.45, 0.65))
	_add_point("queue_0", "Fila 1", CharacterStateMachine.State.IDLE, CharacterStateMachine.Facing.UP, 1.6, false, false, "", false, Color(0.65, 0.75, 0.90, 0.40))
	_add_point("queue_1", "Fila 2", CharacterStateMachine.State.IDLE, CharacterStateMachine.Facing.UP, 1.6, false, false, "", false, Color(0.65, 0.75, 0.90, 0.40))
	_add_point("queue_2", "Fila 3", CharacterStateMachine.State.IDLE, CharacterStateMachine.Facing.UP, 1.6, false, false, "", false, Color(0.65, 0.75, 0.90, 0.40))

	# 3 Empleados animados + puestos de contratacion cuando estan libres
	var char_h: float = SimConfig.CHAR_TARGET_HEIGHT * 1.25
	for i in range(SimConfig.WORKER_COUNT):
		var actor := CharacterController2D.new()
		actor.actor_id = "worker_%d" % i
		actor.profile_id = "worker"
		actor.move_speed = SimConfig.CHAR_DEFAULT_SPEED * 1.15
		actor.target_height_px = char_h
		actor.player_controlled = (i == 0)
		actor.visible = false
		var w_idx: int = i
		actor.interaction_finished.connect(func(_a: CharacterController2D, pt: InteractionPoint) -> void:
			_on_worker_interaction_finished(w_idx, pt)
		)
		_world_root.add_child(actor)
		_worker_actors.append(actor)
		_hire_spots.append(Vector2.ZERO)

	# 4 Clientes animados en el salon
	for c in range(4):
		var cust := CharacterController2D.new()
		cust.actor_id = "customer_%d" % c
		cust.profile_id = "customer_1" if (c % 2 == 0) else "customer_2"
		cust.move_speed = SimConfig.CHAR_CUSTOMER_SPEED * 1.1
		cust.target_height_px = char_h * 0.95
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
	var w: float = maxf(360.0, size.x)
	var h: float = maxf(400.0, size.y)

	# Mostrador central con pasillo lateral derecho para rodearlo
	var counter_w: float = clampf(w * 0.62, 220.0, 340.0)
	_counter_prop.configure("counter", counter_w, 36.0, 16.0, "PIDE AQUI")
	_counter_prop.position = Vector2(w * 0.39, h * 0.56)

	# Barandal de fila en el salon
	var rail_w: float = clampf(w * 0.42, 150.0, 230.0)
	_rail_prop.configure("rail", rail_w, 26.0, 10.0, "")
	_rail_prop.position = Vector2(w * 0.44, h * 0.76)

	# Puntos de interaccion bien distribuidos en toda la altura de la escena
	_points["grill"].position = Vector2(w * 0.22, h * 0.40)
	_points["register"].position = Vector2(w * 0.48, h * 0.44)
	_points["pickup"].position = Vector2(w * 0.56, h * 0.65)
	_points["clean"].position = Vector2(w * 0.22, h * 0.85)
	_points["queue_0"].position = Vector2(w * 0.34, h * 0.66)
	_points["queue_1"].position = Vector2(w * 0.42, h * 0.86)
	_points["queue_2"].position = Vector2(w * 0.72, h * 0.84)

	_hire_spots = [
		Vector2(w * 0.22, h * 0.48),
		Vector2(w * 0.48, h * 0.48),
		Vector2(w * 0.72, h * 0.44),
	]

	_rebuild_bounds(w, h)

	if not _layout_ready:
		_layout_ready = true
		for i in range(_worker_actors.size()):
			var actor: CharacterController2D = _worker_actors[i]
			actor.position = _hire_spots[i]
		for c in range(_customer_actors.size()):
			var cust: CharacterController2D = _customer_actors[c]
			cust.position = Vector2(w * (0.28 + float(c) * 0.17), h * (0.66 if c % 2 == 0 else 0.86))
	else:
		for actor in _worker_actors:
			actor.position = Vector2(
				clampf(actor.position.x, 22.0, w - 22.0),
				clampf(actor.position.y, h * 0.28, h - 20.0)
			)
		for cust in _customer_actors:
			cust.position = Vector2(
				clampf(cust.position.x, 22.0, w - 22.0),
				clampf(cust.position.y, h * 0.62, h - 20.0)
			)

	queue_redraw()


func _rebuild_bounds(w: float, h: float) -> void:
	for child in _walls_body.get_children():
		child.queue_free()

	var thickness: float = 18.0
	var walls := [
		[Vector2(w * 0.5, h * 0.24 - thickness * 0.5), Vector2(w, thickness)],
		[Vector2(w * 0.5, h - 6.0 + thickness * 0.5), Vector2(w, thickness)],
		[Vector2(10.0 - thickness * 0.5, h * 0.5), Vector2(thickness, h)],
		[Vector2(w - 10.0 + thickness * 0.5, h * 0.5), Vector2(thickness, h)],
	]
	for spec in walls:
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = spec[1]
		cs.shape = rect
		cs.position = spec[0]
		_walls_body.add_child(cs)


func sync_from_state(s: GameState) -> void:
	_last_state = s
	var char_h: float = SimConfig.CHAR_TARGET_HEIGHT * 1.25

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

		actor.set_profile("worker_star" if energy >= 85.0 else "worker", char_h)
		actor.set_disabled(slacking)
		if (not slacking) and (not actor.is_busy()) and _layout_ready:
			_assign_next_worker_task(i)

	var active_custs: int = clampi(int(ceilf(float(s.queue_count) / 2.5)), 1, _customer_actors.size())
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
	var pick_id: String = target_ids[(c_idx + int(Time.get_ticks_msec() / 1600)) % target_ids.size()]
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
	var pass_x: float = size.x * PASSAGE_X_RATIO
	var before_y: float = counter_y - 34.0 if from_pos.y < counter_y else counter_y + 28.0
	var after_y: float = counter_y + 28.0 if from_pos.y < counter_y else counter_y - 34.0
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
		_handle_scene_tap(event.position)
		accept_event()


func _handle_scene_tap(tap_pos: Vector2) -> void:
	_tap_feedback_pos = tap_pos
	_tap_feedback_alpha = 1.0
	queue_redraw()

	# 1. Toco directamente a un empleado visible? -> abrir menu de ese empleado
	for i in range(_worker_actors.size()):
		var actor: CharacterController2D = _worker_actors[i]
		if not actor.visible:
			continue
		var body_center := actor.position + Vector2(0.0, -40.0)
		if tap_pos.distance_to(body_center) <= 44.0:
			worker_tapped.emit(i)
			return

	# 2. Toco un puesto libre de contratacion? -> contratar / abrir menu
	if _last_state != null:
		for i in range(mini(_hire_spots.size(), _last_state.workers.size())):
			if not bool(_last_state.workers[i]["hired"]):
				if tap_pos.distance_to(_hire_spots[i]) <= 46.0:
					hire_spot_tapped.emit(i)
					return

	# 3. Toco el mostrador / caja? -> menu de precio y caja
	var counter_rect := Rect2(
		_counter_prop.position.x - _counter_prop.prop_width * 0.5,
		_counter_prop.position.y - _counter_prop.prop_height - 14.0,
		_counter_prop.prop_width,
		_counter_prop.prop_height + 24.0
	)
	if counter_rect.has_point(tap_pos):
		counter_tapped.emit()
		return

	# 4. Toco el punto de limpieza? -> menu limpiar local
	if tap_pos.distance_to(_points["clean"].get_stand_position()) <= 36.0:
		clean_tapped.emit()
		return

	# 5. Toco cualquier otro punto del piso -> mover al primer empleado disponible en 4 direcciones
	var active_worker: CharacterController2D = null
	for actor in _worker_actors:
		if actor.visible and not actor.state_machine.is_movement_locked():
			active_worker = actor
			break
	if active_worker == null:
		return

	var clamped := Vector2(
		clampf(tap_pos.x, 22.0, maxf(26.0, size.x - 22.0)),
		clampf(tap_pos.y, size.y * 0.30, maxf(size.y * 0.34, size.y - 20.0))
	)
	var move_via: Array = _compute_counter_waypoints(active_worker.position, clamped)
	move_via.append(clamped)
	active_worker.move_along_path(move_via, null)


func _process(delta: float) -> void:
	if _tap_feedback_alpha > 0.0:
		_tap_feedback_alpha = maxf(0.0, _tap_feedback_alpha - delta * 2.6)
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var bg: Texture2D = ArtAssets.get_tex("restaurant_bg")
	if bg != null:
		ArtAssets.draw_tex_cover(self, bg, rect)
		draw_rect(rect, Color(0.04, 0.04, 0.06, 0.14))
	else:
		draw_rect(rect, Color(0.18, 0.15, 0.14))

	var font: Font = ThemeDB.fallback_font

	# Etiquetas sutiles sobre los puntos interactivos en escena
	for pt_id in ["grill", "register", "clean"]:
		if not _points.has(pt_id):
			continue
		var pt: InteractionPoint = _points[pt_id]
		var p: Vector2 = pt.position + Vector2(0.0, 18.0)
		draw_rect(Rect2(p.x - 32.0, p.y - 9.0, 64.0, 15.0), Color(0.54, 0.06, 0.06, 0.82))
		draw_string(font, Vector2(p.x - 32.0, p.y + 2.0), pt.display_label, HORIZONTAL_ALIGNMENT_CENTER, 64.0, 9, Color(1.0, 0.94, 0.72))

	# Puestos vacios "+ Contratar" directo en la cocina (estilo clasico)
	if _last_state != null:
		for i in range(mini(_hire_spots.size(), _last_state.workers.size())):
			if not bool(_last_state.workers[i]["hired"]):
				var sp: Vector2 = _hire_spots[i]
				var box := Rect2(sp.x - 42.0, sp.y - 26.0, 84.0, 36.0)
				draw_rect(box, Color(0.10, 0.36, 0.62, 0.88))
				draw_rect(box, Color(1.0, 0.88, 0.24), false, 2.0)
				draw_string(font, Vector2(box.position.x, box.position.y + 15.0), "+ CONTRATAR", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 10, Color.WHITE)
				draw_string(font, Vector2(box.position.x, box.position.y + 29.0), "-$%d" % int(SimConfig.WORKER_HIRE_COST), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 10, Color(0.98, 0.90, 0.36))

	# Anillo feedback al tocar el piso
	if _tap_feedback_alpha > 0.0:
		var r: float = 10.0 + (1.0 - _tap_feedback_alpha) * 18.0
		draw_arc(_tap_feedback_pos, r, 0.0, TAU, 20, Color(1.0, 0.88, 0.24, _tap_feedback_alpha), 2.5)
