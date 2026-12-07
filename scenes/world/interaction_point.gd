class_name InteractionPoint
extends Area2D
## Punto de interaccion reutilizable dentro de escenarios 2D (v1.8 - Fase 1).
## Define estado objetivo, direccion de mirada, duracion, bloqueo de movimiento y ocupacion.

signal interaction_started(actor: Node, point: InteractionPoint)
signal interaction_completed(actor: Node, point: InteractionPoint)

@export var point_id: String = "point"
@export var display_label: String = "Interactuar"
@export var interaction_state: int = CharacterStateMachine.State.INTERACT
@export var facing_direction: int = CharacterStateMachine.Facing.UP
@export var interaction_duration: float = 1.2
@export var locks_movement: bool = true
@export var uninterruptible: bool = true
@export var gives_carry_item: String = ""
@export var consumes_carry_item: bool = false
@export var stand_offset: Vector2 = Vector2.ZERO
@export var radius: float = 20.0
@export var marker_color: Color = Color(0.98, 0.80, 0.24, 0.72)
@export var show_marker: bool = true

var occupied_by: Node = null
var _shape_node: CollisionShape2D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 2
	monitoring = true
	monitorable = true

	_shape_node = CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	_shape_node.shape = circle
	add_child(_shape_node)
	queue_redraw()


func get_stand_position() -> Vector2:
	return position + stand_offset


func is_available(actor: Node = null) -> bool:
	return occupied_by == null or occupied_by == actor or not is_instance_valid(occupied_by)


func reserve(actor: Node) -> bool:
	if not is_available(actor):
		return false
	occupied_by = actor
	queue_redraw()
	return true


func release(actor: Node) -> void:
	if occupied_by == actor:
		occupied_by = null
		queue_redraw()


func notify_started(actor: Node) -> void:
	interaction_started.emit(actor, self)
	queue_redraw()


func notify_completed(actor: Node) -> void:
	interaction_completed.emit(actor, self)
	release(actor)


func _draw() -> void:
	if not show_marker:
		return
	var is_busy: bool = (occupied_by != null and is_instance_valid(occupied_by))
	var ring_col: Color = Color(0.32, 0.90, 0.52, 0.85) if is_busy else marker_color
	var pts := PackedVector2Array()
	var rx: float = radius * 0.78
	var ry: float = radius * 0.34
	for i in range(18):
		var a: float = float(i) * TAU / 18.0
		pts.append(stand_offset + Vector2(cos(a) * rx, sin(a) * ry))
	pts.append(pts[0])
	draw_polyline(pts, ring_col, 2.0, true)
	draw_circle(stand_offset, 3.0, ring_col)
