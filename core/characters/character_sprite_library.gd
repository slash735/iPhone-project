class_name CharacterSpriteLibrary
extends RefCounted
## Construye y cachea SpriteFrames usando los assets existentes en ArtAssets
## sin renombrar, reemplazar ni eliminar ningun archivo de res://assets/.

static var _frames_cache: Dictionary = {}
static var _ref_height_cache: Dictionary = {}


static func get_sprite_frames(profile_id: String) -> SpriteFrames:
	if _frames_cache.has(profile_id):
		return _frames_cache[profile_id]

	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	var clip_map: Dictionary = _get_profile_clips(profile_id)
	var first_height: float = 0.0

	for anim_name in clip_map.keys():
		var spec: Dictionary = clip_map[anim_name]
		var keys: Array = spec.get("frames", [])
		var fps: float = float(spec.get("fps", 6.0))
		var loop: bool = bool(spec.get("loop", true))

		sf.add_animation(str(anim_name))
		sf.set_animation_speed(str(anim_name), fps)
		sf.set_animation_loop(str(anim_name), loop)

		for tex_key in keys:
			var tex: Texture2D = ArtAssets.get_tex(str(tex_key))
			if tex != null:
				sf.add_frame(str(anim_name), tex)
				if first_height <= 0.0:
					first_height = tex.get_size().y

	if first_height <= 0.0:
		first_height = 170.0

	_frames_cache[profile_id] = sf
	_ref_height_cache[profile_id] = first_height
	return sf


static func get_reference_height(profile_id: String) -> float:
	if not _ref_height_cache.has(profile_id):
		get_sprite_frames(profile_id)
	return float(_ref_height_cache.get(profile_id, 170.0))


static func _get_profile_clips(profile_id: String) -> Dictionary:
	match profile_id:
		"worker":
			return {
				"idle": {"frames": ["worker_happy"], "fps": 4.0, "loop": true},
				"walk": {"frames": ["worker_happy"], "fps": 8.0, "loop": true},
				"work": {"frames": ["worker_happy", "worker_star"], "fps": 3.5, "loop": true},
				"interact": {"frames": ["worker_happy"], "fps": 6.0, "loop": true},
				"carry": {"frames": ["worker_happy"], "fps": 8.0, "loop": true},
				"alert": {"frames": ["worker_tired", "worker_happy"], "fps": 6.0, "loop": true},
				"disabled": {"frames": ["worker_tired"], "fps": 2.0, "loop": true},
			}
		"worker_star":
			return {
				"idle": {"frames": ["worker_star"], "fps": 4.0, "loop": true},
				"walk": {"frames": ["worker_star"], "fps": 8.0, "loop": true},
				"work": {"frames": ["worker_star", "worker_happy"], "fps": 4.0, "loop": true},
				"interact": {"frames": ["worker_star"], "fps": 6.0, "loop": true},
				"carry": {"frames": ["worker_happy"], "fps": 8.0, "loop": true},
				"alert": {"frames": ["worker_tired", "worker_star"], "fps": 6.0, "loop": true},
				"disabled": {"frames": ["worker_tired"], "fps": 2.0, "loop": true},
			}
		"operator":
			return {
				"idle": {"frames": ["operator_normal"], "fps": 4.0, "loop": true},
				"walk": {"frames": ["operator_normal"], "fps": 8.0, "loop": true},
				"work": {"frames": ["operator_normal"], "fps": 6.0, "loop": true},
				"interact": {"frames": ["operator_normal"], "fps": 6.0, "loop": true},
				"carry": {"frames": ["operator_normal"], "fps": 8.0, "loop": true},
				"alert": {"frames": ["operator_alert"], "fps": 7.0, "loop": true},
				"disabled": {"frames": ["operator_alert"], "fps": 2.0, "loop": true},
			}
		"customer_1":
			return {
				"idle": {"frames": ["customer_happy_1"], "fps": 4.0, "loop": true},
				"walk": {"frames": ["customer_waiting_1"], "fps": 7.0, "loop": true},
				"work": {"frames": ["customer_waiting_1"], "fps": 4.0, "loop": true},
				"interact": {"frames": ["customer_happy_1"], "fps": 5.0, "loop": true},
				"carry": {"frames": ["customer_happy_1"], "fps": 7.0, "loop": true},
				"alert": {"frames": ["customer_angry_1"], "fps": 6.0, "loop": true},
				"disabled": {"frames": ["customer_waiting_1"], "fps": 2.0, "loop": true},
			}
		"customer_2":
			return {
				"idle": {"frames": ["customer_happy_2"], "fps": 4.0, "loop": true},
				"walk": {"frames": ["customer_waiting_2"], "fps": 7.0, "loop": true},
				"work": {"frames": ["customer_waiting_2"], "fps": 4.0, "loop": true},
				"interact": {"frames": ["customer_happy_2"], "fps": 5.0, "loop": true},
				"carry": {"frames": ["customer_happy_2"], "fps": 7.0, "loop": true},
				"alert": {"frames": ["customer_angry_2"], "fps": 6.0, "loop": true},
				"disabled": {"frames": ["customer_waiting_2"], "fps": 2.0, "loop": true},
			}
		"cow_1":
			return {
				"idle": {"frames": ["cow_healthy_1"], "fps": 3.0, "loop": true},
				"walk": {"frames": ["cow_healthy_1", "cow_healthy_2"], "fps": 5.0, "loop": true},
				"work": {"frames": ["cow_healthy_2"], "fps": 3.0, "loop": true},
				"interact": {"frames": ["cow_healthy_2"], "fps": 3.0, "loop": true},
				"carry": {"frames": ["cow_healthy_1"], "fps": 3.0, "loop": true},
				"alert": {"frames": ["cow_sick_1"], "fps": 5.0, "loop": true},
				"disabled": {"frames": ["cow_sick_2"], "fps": 2.0, "loop": true},
			}
		_:
			return {
				"idle": {"frames": ["worker_happy"], "fps": 4.0, "loop": true},
				"walk": {"frames": ["worker_happy"], "fps": 8.0, "loop": true},
				"work": {"frames": ["worker_happy"], "fps": 5.0, "loop": true},
				"interact": {"frames": ["worker_happy"], "fps": 5.0, "loop": true},
				"carry": {"frames": ["worker_happy"], "fps": 8.0, "loop": true},
				"alert": {"frames": ["worker_tired"], "fps": 5.0, "loop": true},
				"disabled": {"frames": ["worker_tired"], "fps": 2.0, "loop": true},
			}
