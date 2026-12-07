class_name CharacterController2D
extends CharacterBody2D
## Controlador 2D reutilizable para personajes (empleados, operarios, clientes) (v1.8).
## - Movimiento en 4 direcciones (manual por teclado o navegacion por destino/waypoints).
## - Cambio automatico de animacion por estado+direccion sin reiniciar frames.
## - Bloqueo de movimiento durante interacciones importantes y estado DISABLED.
## - Pivote en los pies para Y-sort limpio dentro de escenarios Node2D.

signal reached_destination(actor: CharacterController2D)
signal interaction_finished(actor: CharacterController2D, point: InteractionPoint)

@export var actor_id: String = "character"
@export var profile_id: String = "worker"
@export var move_speed: float = SimConfig.CHAR_DEFAULT_SPEED
@export var target_height_px: float = SimConfig.CHAR_TARGET_HEIGHT
@export var player_controlled: bool = false
@export var arrival_radius: float = 7.0
@export var foot_radius: float = 8.0

var state_machine: CharacterStateMachine = CharacterStateMachine.new()
var animator: CharacterAnimator

var _col_shape: CollisionShape2D
var _waypoints: Array = []
var _pending_interaction: InteractionPoint = null
var _active_interaction: InteractionPoint = null
var _interaction_timer: float = 0.0
var _stuck_timer: float = 0.0
var _last_pos: Vector2 = Vector2.ZERO
var _preferred_axis_x: bool = true
var _time_scale: float = 1.0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1

	_ensure_input_actions()

	_col_shape = CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = foot_radius
	_col_shape.shape = circle
	_col_shape.position = Vector2.ZERO
	add_child(_col_shape)

	animator = CharacterAnimator.new()
	animator.profile_id = profile_id
	animator.target_height_px = target_height_px
	add_child(animator)

	state_machine.state_changed.connect(_on_state_changed)
	state_machine.facing_changed.connect(_on_facing_changed)
	_sync_animator(false)
	_last_pos = position


func set_profile(new_profile: String, new_height: float = -1.0) -> void:
	profile_id = new_profile
	if new_height > 0.0:
		target_height_px = new_height
	if animator != null:
		animator.set_profile(profile_id, target_height_px)


func set_disabled(is_disabled: bool) -> void:
	if is_disabled:
		cancel_navigation()
		if _active_interaction != null:
			_active_interaction.release(self)
			_active_interaction = null
			_interaction_timer = 0.0
	state_machine.set_disabled(is_disabled)


func set_alert(is_alert: bool) -> void:
	if state_machine.current_state == CharacterStateMachine.State.DISABLED:
		return
	if is_alert:
		state_machine.transition_to(CharacterStateMachine.State.ALERT, false, false, false)
	elif state_machine.current_state == CharacterStateMachine.State.ALERT:
		var back: int = CharacterStateMachine.State.CARRY if state_machine.is_carrying() else CharacterStateMachine.State.IDLE
		state_machine.transition_to(back, false, false, true)


func is_busy() -> bool:
	return _active_interaction != null or _pending_interaction != null or not _waypoints.is_empty()


func move_to_position(target_pos: Vector2) -> void:
	move_along_path([target_pos], null)


func move_to_interaction(point: InteractionPoint, via_waypoints: Array = []) -> bool:
	if point == null or state_machine.current_state == CharacterStateMachine.State.DISABLED:
		return false
	if state_machine.is_movement_locked():
		return false
	if not point.reserve(self):
		return false
	var path: Array = via_waypoints.duplicate()
	path.append(point.get_stand_position())
	move_along_path(path, point)
	return true


func move_along_path(waypoints: Array, interaction_point: InteractionPoint = null) -> void:
	if state_machine.is_movement_locked():
		if interaction_point != null:
			interaction_point.release(self)
		return
	if _pending_interaction != null and _pending_interaction != interaction_point:
		_pending_interaction.release(self)
	_pending_interaction = interaction_point
	_waypoints = waypoints.duplicate()
	_stuck_timer = 0.0


func cancel_navigation() -> void:
	_waypoints.clear()
	if _pending_interaction != null:
		_pending_interaction.release(self)
		_pending_interaction = null


func trigger_interaction_now(point: InteractionPoint) -> bool:
	if point == null or state_machine.current_state == CharacterStateMachine.State.DISABLED:
		return false
	if not point.reserve(self):
		return false
	cancel_navigation()
	_begin_interaction(point)
	return true


func _physics_process(delta: float) -> void:
	# Sincronizar pausa y velocidad global con SimulationEngine
	var sim_scale: float = 1.0
	if is_instance_valid(SimulationEngine):
		if SimulationEngine.speed_multiplier == 0 or SimulationEngine.active_dilemma != null or SimulationEngine.state.is_game_over:
			sim_scale = 0.0
		else:
			sim_scale = float(SimulationEngine.speed_multiplier)

	if not is_equal_approx(_time_scale, sim_scale):
		_time_scale = sim_scale
		if animator != null:
			animator.set_time_scale(_time_scale)

	if _time_scale <= 0.0:
		velocity = Vector2.ZERO
		return

	var dt: float = delta * _time_scale

	# 1. Interaccion activa (movimiento bloqueado si locks_movement = true)
	if _active_interaction != null:
		_interaction_timer -= dt
		if _interaction_timer <= 0.0:
			_finish_interaction()
		if state_machine.is_movement_locked():
			velocity = Vector2.ZERO
			_sync_animator(false)
			return

	# 2. Estado bloqueado (DISABLED / INTERACT)
	if state_machine.is_movement_locked():
		velocity = Vector2.ZERO
		_sync_animator(false)
		return

	# 3. Movimiento en 4 direcciones: manual (teclado) o navegacion por waypoints
	var move_dir: Vector2 = Vector2.ZERO
	if player_controlled and is_visible_in_tree():
		var manual_dir: Vector2 = _read_manual_cardinal_input()
		if manual_dir != Vector2.ZERO:
			cancel_navigation()
			move_dir = manual_dir
		elif InputMap.has_action("interact") and Input.is_action_just_pressed("interact"):
			_try_interact_nearest()

	if move_dir == Vector2.ZERO and not _waypoints.is_empty():
		move_dir = _steer_toward_waypoint(dt)

	# 4. Aplicar fisica y actualizar estado/animacion automaticamente
	if move_dir != Vector2.ZERO:
		velocity = move_dir * move_speed * _time_scale
		move_and_slide()
		state_machine.set_facing_from_vector(move_dir)
		var desired_move_state: int = CharacterStateMachine.State.CARRY if state_machine.is_carrying() else CharacterStateMachine.State.WALK
		if state_machine.current_state != desired_move_state and state_machine.current_state != CharacterStateMachine.State.ALERT:
			state_machine.transition_to(desired_move_state)
		_sync_animator(true)
	else:
		velocity = Vector2.ZERO
		if state_machine.current_state == CharacterStateMachine.State.WALK:
			var rest_state: int = CharacterStateMachine.State.CARRY if state_machine.is_carrying() else CharacterStateMachine.State.IDLE
			state_machine.transition_to(rest_state)
		_sync_animator(false)


func _read_manual_cardinal_input() -> Vector2:
	var x: float = 0.0
	var y: float = 0.0
	if InputMap.has_action("move_right") and Input.is_action_pressed("move_right"):
		x += 1.0
	if InputMap.has_action("move_left") and Input.is_action_pressed("move_left"):
		x -= 1.0
	if InputMap.has_action("move_down") and Input.is_action_pressed("move_down"):
		y += 1.0
	if InputMap.has_action("move_up") and Input.is_action_pressed("move_up"):
		y -= 1.0

	if x == 0.0 and y == 0.0:
		return Vector2.ZERO
	# Priorizar 4 direcciones cardinales limpias
	if x != 0.0 and y != 0.0:
		return Vector2(signf(x), 0.0) if _preferred_axis_x else Vector2(0.0, signf(y))
	_preferred_axis_x = (x != 0.0)
	return Vector2(signf(x), signf(y))


func _steer_toward_waypoint(dt: float) -> Vector2:
	var target: Vector2 = _waypoints[0]
	var diff: Vector2 = target - position
	if diff.length() <= arrival_radius:
		position = target
		_waypoints.pop_front()
		_stuck_timer = 0.0
		if _waypoints.is_empty():
			if _pending_interaction != null:
				var pt: InteractionPoint = _pending_interaction
				_pending_interaction = null
				_begin_interaction(pt)
			else:
				reached_destination.emit(self)
		return Vector2.ZERO

	# Detectar atasco contra un obstaculo y alternar eje cardinal
	if position.distance_to(_last_pos) < 0.35:
		_stuck_timer += dt
		if _stuck_timer > 0.25:
			_preferred_axis_x = not _preferred_axis_x
			_stuck_timer = 0.0
	else:
		_stuck_timer = 0.0
	_last_pos = position

	# Movimiento estricto en 4 direcciones hacia el waypoint
	if absf(diff.x) > 4.0 and absf(diff.y) > 4.0:
		if _preferred_axis_x:
			return Vector2(signf(diff.x), 0.0)
		return Vector2(0.0, signf(diff.y))
	elif absf(diff.x) >= absf(diff.y):
		_preferred_axis_x = true
		return Vector2(signf(diff.x), 0.0)
	else:
		_preferred_axis_x = false
		return Vector2(0.0, signf(diff.y))


func _begin_interaction(point: InteractionPoint) -> void:
	_active_interaction = point
	_interaction_timer = maxf(0.2, point.interaction_duration)
	position = point.get_stand_position()
	velocity = Vector2.ZERO
	state_machine.set_facing(point.facing_direction, true)
	state_machine.transition_to(
		point.interaction_state,
		point.locks_movement,
		point.uninterruptible,
		true
	)
	point.notify_started(self)
	_sync_animator(false)


func _finish_interaction() -> void:
	var finished_point: InteractionPoint = _active_interaction
	_active_interaction = null
	_interaction_timer = 0.0

	if finished_point != null:
		if finished_point.consumes_carry_item:
			state_machine.set_carrying("")
		if not finished_point.gives_carry_item.is_empty():
			state_machine.set_carrying(finished_point.gives_carry_item)
		finished_point.notify_completed(self)

	state_machine.unlock_interaction()
	_sync_animator(false)
	interaction_finished.emit(self, finished_point)


func _try_interact_nearest() -> void:
	if get_parent() == null:
		return
	var best: InteractionPoint = null
	var best_dist: float = 42.0
	for sibling in get_parent().get_children():
		if sibling is InteractionPoint:
			var pt: InteractionPoint = sibling as InteractionPoint
			if not pt.is_available(self):
				continue
			var d: float = position.distance_to(pt.get_stand_position())
			if d < best_dist:
				best_dist = d
				best = pt
	if best != null:
		trigger_interaction_now(best)


func _on_state_changed(_prev: int, _next: int) -> void:
	_sync_animator(velocity.length_squared() > 1.0)


func _on_facing_changed(_new_facing: int) -> void:
	_sync_animator(velocity.length_squared() > 1.0)


func _sync_animator(is_moving: bool) -> void:
	if animator == null:
		return
	animator.sync_animation(
		state_machine.current_state,
		state_machine.facing,
		is_moving,
		state_machine.carrying_item
	)


static func _ensure_input_actions() -> void:
	var bindings: Dictionary = {
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"interact": [KEY_E, KEY_SPACE],
	}
	for act_name in bindings.keys():
		if not InputMap.has_action(str(act_name)):
			InputMap.add_action(str(act_name))
			for key_code in bindings[act_name]:
				var ev := InputEventKey.new()
				ev.physical_keycode = int(key_code)
				InputMap.action_add_event(str(act_name), ev)
