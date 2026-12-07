class_name CharacterAnimator
extends Node2D
## Controlador visual 2D para personajes caricaturescos estilo anos 2000 (v1.8).
## - Mantiene el pivote exacto en los pies (y = 0) para Y-sorting limpio.
## - Normaliza la escala segun target_height_px.
## - Cambia animacion por estado+direccion SIN reiniciar el frame innecesariamente.

@export var profile_id: String = "worker"
@export var target_height_px: float = SimConfig.CHAR_TARGET_HEIGHT

var _sprite: AnimatedSprite2D
var _shadow: GroundShadow
var _fx_overlay: CartoonEmoteOverlay

var _base_scale: Vector2 = Vector2.ONE
var _current_state: int = CharacterStateMachine.State.IDLE
var _current_facing: int = CharacterStateMachine.Facing.DOWN
var _is_moving: bool = false
var _carrying_item: String = ""
var _time_scale: float = 1.0

var _anim_clock: float = 0.0
var _pop_timer: float = 0.0


func _ready() -> void:
	_shadow = GroundShadow.new()
	add_child(_shadow)

	_sprite = AnimatedSprite2D.new()
	_sprite.centered = true
	_sprite.frame_changed.connect(_align_foot_pivot)
	add_child(_sprite)

	_fx_overlay = CartoonEmoteOverlay.new()
	add_child(_fx_overlay)

	set_profile(profile_id, target_height_px)


func set_profile(new_profile_id: String, height_px: float = -1.0) -> void:
	var changed: bool = (new_profile_id != profile_id) or (_sprite != null and _sprite.sprite_frames == null)
	profile_id = new_profile_id
	if height_px > 0.0:
		target_height_px = height_px

	if _sprite == null:
		return

	var sf: SpriteFrames = CharacterSpriteLibrary.get_sprite_frames(profile_id)
	var prev_anim: StringName = _sprite.animation
	var prev_frame: int = _sprite.frame
	var prev_prog: float = _sprite.frame_progress

	if changed or _sprite.sprite_frames != sf:
		_sprite.sprite_frames = sf
		var ref_h: float = maxf(1.0, CharacterSpriteLibrary.get_reference_height(profile_id))
		var s: float = target_height_px / ref_h
		_base_scale = Vector2(s, s)
		_sprite.scale = _base_scale
		_shadow.radius_x = target_height_px * 0.24
		_shadow.radius_y = target_height_px * 0.08
		_shadow.queue_redraw()
		_fx_overlay.head_y = -target_height_px - 8.0

		if prev_anim != &"" and sf.has_animation(prev_anim):
			_sprite.play(prev_anim)
			var fcount: int = maxi(1, sf.get_frame_count(prev_anim))
			_sprite.set_frame_and_progress(prev_frame % fcount, prev_prog)
		else:
			sync_animation(_current_state, _current_facing, _is_moving, _carrying_item)
		_align_foot_pivot()


func set_time_scale(scale_val: float) -> void:
	_time_scale = maxf(0.0, scale_val)
	if _sprite != null:
		_sprite.speed_scale = _time_scale


func sync_animation(state: int, facing: int, is_moving: bool = false, carrying_item: String = "") -> void:
	var state_changed: bool = (state != _current_state)
	_current_state = state
	_current_facing = facing
	_is_moving = is_moving
	_carrying_item = carrying_item

	if _fx_overlay != null:
		_fx_overlay.state = state
		_fx_overlay.carrying_item = carrying_item
		_fx_overlay.facing = facing
		_fx_overlay.queue_redraw()

	if _sprite == null or _sprite.sprite_frames == null:
		return

	var sf: SpriteFrames = _sprite.sprite_frames
	var resolved: String = _resolve_clip_name(sf, state, facing, is_moving)
	var use_flip_h: bool = (facing == CharacterStateMachine.Facing.LEFT) and (not resolved.ends_with("_left"))
	_sprite.flip_h = use_flip_h

	# Transicion limpia: si ya reproduce el clip exacto, no reiniciar el frame
	if String(_sprite.animation) == resolved and _sprite.is_playing():
		if state_changed:
			_pop_timer = 1.0
		_align_foot_pivot()
		return

	if (not state_changed) and _sprite.is_playing() and sf.has_animation(resolved):
		# Mismo estado, distinta direccion: preservar frame y progreso
		var prev_frame: int = _sprite.frame
		var prev_prog: float = _sprite.frame_progress
		_sprite.play(resolved)
		var count: int = maxi(1, sf.get_frame_count(resolved))
		_sprite.set_frame_and_progress(prev_frame % count, prev_prog)
	elif sf.has_animation(resolved):
		_sprite.play(resolved)
		if state_changed:
			_pop_timer = 1.0

	_align_foot_pivot()


func _resolve_clip_name(sf: SpriteFrames, state: int, facing: int, is_moving: bool) -> String:
	var st_name: String = CharacterStateMachine.state_to_name(state)
	var dir_name: String = CharacterStateMachine.facing_to_name(facing)
	var is_side: bool = (facing == CharacterStateMachine.Facing.LEFT or facing == CharacterStateMachine.Facing.RIGHT)

	var candidates: Array = []
	if state == CharacterStateMachine.State.CARRY and is_moving:
		candidates.append("carry_walk_%s" % dir_name)
		if is_side:
			candidates.append("carry_walk_side")
		candidates.append("carry_walk")

	candidates.append("%s_%s" % [st_name, dir_name])
	if is_side:
		candidates.append("%s_side" % st_name)
	candidates.append(st_name)
	candidates.append("idle")

	for cand in candidates:
		if sf.has_animation(str(cand)):
			return str(cand)
	return "idle"


func _align_foot_pivot() -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	var anim: StringName = _sprite.animation
	if anim == &"" or not _sprite.sprite_frames.has_animation(anim):
		return
	if _sprite.sprite_frames.get_frame_count(anim) <= 0:
		return
	var tex: Texture2D = _sprite.sprite_frames.get_frame_texture(anim, _sprite.frame)
	if tex == null:
		return
	var ts: Vector2 = tex.get_size()
	if ts.y > 0.0:
		var s: float = target_height_px / ts.y
		_base_scale = Vector2(s, s)
		_sprite.offset = Vector2(0.0, -ts.y * 0.5)


func _process(delta: float) -> void:
	if _sprite == null:
		return
	if _time_scale <= 0.0:
		return

	var dt: float = delta * _time_scale
	_anim_clock += dt
	if _pop_timer > 0.0:
		_pop_timer = maxf(0.0, _pop_timer - dt * 6.5)

	var sx: float = 1.0
	var sy: float = 1.0
	var offset_y: float = 0.0
	var offset_x: float = 0.0
	var rot: float = 0.0

	match _current_state:
		CharacterStateMachine.State.IDLE:
			var breath: float = sin(_anim_clock * 3.0) * 0.025
			sx = 1.0 - breath * 0.5
			sy = 1.0 + breath
		CharacterStateMachine.State.WALK:
			var step: float = sin(_anim_clock * 11.0)
			offset_y = -absf(step) * 4.5
			rot = step * (0.055 if (_current_facing == CharacterStateMachine.Facing.LEFT or _current_facing == CharacterStateMachine.Facing.RIGHT) else 0.04)
			sx = 1.0 + absf(step) * 0.04
			sy = 1.0 - absf(step) * 0.035
		CharacterStateMachine.State.CARRY:
			if _is_moving:
				var cstep: float = sin(_anim_clock * 9.5)
				offset_y = -absf(cstep) * 3.5
				rot = cstep * 0.04
				sx = 1.0 + absf(cstep) * 0.03
				sy = 1.0 - absf(cstep) * 0.03
			else:
				var cbreath: float = sin(_anim_clock * 3.2) * 0.02
				sy = 1.0 + cbreath
		CharacterStateMachine.State.WORK:
			var pulse: float = sin(_anim_clock * 9.0)
			sx = 1.0 + pulse * 0.06
			sy = 1.0 - pulse * 0.05
			offset_y = -maxf(0.0, pulse) * 2.5
		CharacterStateMachine.State.INTERACT:
			var act: float = sin(_anim_clock * 8.0)
			sx = 1.0 - act * 0.05
			sy = 1.0 + act * 0.05
			rot = act * 0.045
		CharacterStateMachine.State.ALERT:
			offset_x = sin(_anim_clock * 28.0) * 2.2
			offset_y = -absf(sin(_anim_clock * 14.0)) * 3.5
			sx = 1.05
			sy = 0.96
		CharacterStateMachine.State.DISABLED:
			rot = 0.08 + sin(_anim_clock * 1.8) * 0.025
			sy = 0.95 + sin(_anim_clock * 2.0) * 0.02

	# Squash & stretch pop estilo animacion Flash 2000s al cambiar de estado
	if _pop_timer > 0.0:
		var pop: float = sin(_pop_timer * PI) * 0.12
		sx += pop
		sy -= pop * 0.8

	_sprite.scale = Vector2(_base_scale.x * sx, _base_scale.y * sy)
	_sprite.position = Vector2(offset_x, offset_y)
	_sprite.rotation = rot

	if _fx_overlay != null:
		_fx_overlay.anim_clock = _anim_clock
		if _current_state == CharacterStateMachine.State.ALERT or _current_state == CharacterStateMachine.State.DISABLED or _current_state == CharacterStateMachine.State.WORK or _current_state == CharacterStateMachine.State.INTERACT or not _carrying_item.is_empty():
			_fx_overlay.queue_redraw()


class GroundShadow extends Node2D:
	var radius_x: float = 16.0
	var radius_y: float = 5.5

	func _draw() -> void:
		var pts := PackedVector2Array()
		for i in range(16):
			var a: float = float(i) * TAU / 16.0
			pts.append(Vector2(cos(a) * radius_x, sin(a) * radius_y))
		draw_colored_polygon(pts, Color(0.02, 0.03, 0.05, 0.42))


class CartoonEmoteOverlay extends Node2D:
	var state: int = CharacterStateMachine.State.IDLE
	var facing: int = CharacterStateMachine.Facing.DOWN
	var carrying_item: String = ""
	var head_y: float = -76.0
	var anim_clock: float = 0.0

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		var bob: float = sin(anim_clock * 4.5) * 2.5

		# Emote sobre la cabeza segun estado
		if state == CharacterStateMachine.State.ALERT:
			var pos := Vector2(0.0, head_y - 4.0 + bob)
			draw_circle(pos, 10.0, Color(0.95, 0.22, 0.18))
			draw_circle(pos, 10.0, Color(0.10, 0.06, 0.06), false, 1.5)
			draw_string(font, Vector2(pos.x - 5.0, pos.y + 5.0), "!", HORIZONTAL_ALIGNMENT_CENTER, 10.0, 14, Color.WHITE)
		elif state == CharacterStateMachine.State.DISABLED:
			var zpos := Vector2(10.0, head_y + 2.0 + bob)
			draw_string(font, zpos, "Zzz", HORIZONTAL_ALIGNMENT_LEFT, 36.0, 11, Color(1.0, 0.88, 0.34))
		elif state == CharacterStateMachine.State.WORK or state == CharacterStateMachine.State.INTERACT:
			var wpos := Vector2(0.0, head_y + bob * 0.6)
			draw_rect(Rect2(wpos.x - 14.0, wpos.y - 7.0, 28.0, 12.0), Color(0.08, 0.10, 0.14, 0.85))
			var fill_t: float = 0.5 + 0.5 * sin(anim_clock * 6.0)
			var bar_col: Color = Color(0.96, 0.76, 0.20) if state == CharacterStateMachine.State.INTERACT else Color(0.30, 0.82, 0.48)
			draw_rect(Rect2(wpos.x - 12.0, wpos.y - 5.0, 24.0 * fill_t, 8.0), bar_col)

		# Indicador visual del objeto transportado en estado CARRY
		if not carrying_item.is_empty():
			var side_x: float = -16.0 if facing == CharacterStateMachine.Facing.LEFT else 16.0
			var tray_y: float = head_y * 0.48 + bob * 0.4
			draw_rect(Rect2(side_x - 10.0, tray_y, 20.0, 4.0), Color(0.76, 0.80, 0.86))
			draw_rect(Rect2(side_x - 7.0, tray_y - 6.0, 14.0, 6.0), Color(0.92, 0.66, 0.22))
			draw_rect(Rect2(side_x - 7.0, tray_y - 3.0, 14.0, 2.0), Color(0.48, 0.22, 0.12))
