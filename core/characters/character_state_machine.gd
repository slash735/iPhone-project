class_name CharacterStateMachine
extends RefCounted
## Maquina de estados 2D para personajes de gestion (v1.8 - Fase 1).
## Maneja los 7 estados (idle, walk, work, interact, carry, alert, disabled),
## direccion en 4 sentidos y bloqueo de movimiento en interacciones importantes.

enum State { IDLE, WALK, WORK, INTERACT, CARRY, ALERT, DISABLED }
enum Facing { DOWN, UP, LEFT, RIGHT }

signal state_changed(previous_state: int, new_state: int)
signal facing_changed(new_facing: int)
signal lock_changed(is_locked: bool)

var current_state: int = State.IDLE
var previous_state: int = State.IDLE
var facing: int = Facing.DOWN
var carrying_item: String = ""
var movement_locked: bool = false
var uninterruptible_lock: bool = false

var _queued_state: int = -1


static func state_to_name(state: int) -> String:
	match state:
		State.IDLE:
			return "idle"
		State.WALK:
			return "walk"
		State.WORK:
			return "work"
		State.INTERACT:
			return "interact"
		State.CARRY:
			return "carry"
		State.ALERT:
			return "alert"
		State.DISABLED:
			return "disabled"
		_:
			return "idle"


static func facing_to_name(dir: int) -> String:
	match dir:
		Facing.DOWN:
			return "down"
		Facing.UP:
			return "up"
		Facing.LEFT:
			return "left"
		Facing.RIGHT:
			return "right"
		_:
			return "down"


static func vector_to_facing(dir: Vector2, fallback: int = Facing.DOWN) -> int:
	if dir.length_squared() < 0.0001:
		return fallback
	if absf(dir.x) >= absf(dir.y):
		return Facing.RIGHT if dir.x >= 0.0 else Facing.LEFT
	return Facing.DOWN if dir.y >= 0.0 else Facing.UP


func is_movement_locked() -> bool:
	return movement_locked or current_state == State.INTERACT or current_state == State.DISABLED


func is_carrying() -> bool:
	return not carrying_item.is_empty()


func can_transition_to(next_state: int, force: bool = false) -> bool:
	if next_state == current_state:
		return false
	if force:
		return true
	if current_state == State.DISABLED:
		return false
	if uninterruptible_lock and next_state != State.DISABLED:
		if next_state == State.ALERT:
			_queued_state = State.ALERT
		return false
	return true


func transition_to(
	next_state: int,
	lock_movement: bool = false,
	uninterruptible: bool = false,
	force: bool = false
) -> bool:
	if not can_transition_to(next_state, force):
		return false

	var was_locked: bool = is_movement_locked()
	previous_state = current_state
	current_state = next_state
	movement_locked = lock_movement or (next_state == State.INTERACT) or (next_state == State.DISABLED)
	uninterruptible_lock = uninterruptible or (next_state == State.DISABLED)

	if next_state != State.INTERACT and next_state != State.WORK:
		_queued_state = -1

	state_changed.emit(previous_state, current_state)
	var now_locked: bool = is_movement_locked()
	if now_locked != was_locked:
		lock_changed.emit(now_locked)
	return true


func set_facing(new_facing: int, force: bool = false) -> bool:
	if new_facing == facing:
		return false
	if not force and (current_state == State.DISABLED or uninterruptible_lock):
		return false
	facing = new_facing
	facing_changed.emit(facing)
	return true


func set_facing_from_vector(dir: Vector2, force: bool = false) -> bool:
	return set_facing(vector_to_facing(dir, facing), force)


func set_carrying(item_id: String) -> void:
	carrying_item = item_id
	if not is_movement_locked():
		if is_carrying() and (current_state == State.IDLE or current_state == State.WALK):
			transition_to(State.CARRY, false, false, true)
		elif (not is_carrying()) and current_state == State.CARRY:
			transition_to(State.IDLE, false, false, true)


func set_disabled(enabled: bool) -> void:
	if enabled:
		transition_to(State.DISABLED, true, true, true)
	elif current_state == State.DISABLED:
		recover()


func recover() -> void:
	if current_state != State.DISABLED:
		return
	movement_locked = false
	uninterruptible_lock = false
	_queued_state = -1
	var target: int = State.CARRY if is_carrying() else State.IDLE
	transition_to(target, false, false, true)


func unlock_interaction(return_state: int = -1) -> void:
	if current_state == State.DISABLED:
		return
	var was_locked: bool = is_movement_locked()
	movement_locked = false
	uninterruptible_lock = false

	var next_state: int = return_state
	if _queued_state != -1:
		next_state = _queued_state
		_queued_state = -1
	elif next_state == -1:
		next_state = State.CARRY if is_carrying() else State.IDLE

	if next_state != current_state:
		previous_state = current_state
		current_state = next_state
		state_changed.emit(previous_state, current_state)

	var now_locked: bool = is_movement_locked()
	if now_locked != was_locked:
		lock_changed.emit(now_locked)
