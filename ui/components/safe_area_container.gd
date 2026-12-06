class_name SafeAreaContainer
extends MarginContainer
## Adapta los margenes al Safe Area de iPhone (Notch / Dynamic Island y Home Indicator).
## En escritorio puede simular los margenes de iOS para previsualizar el layout real.

@export var simulate_iphone_in_editor: bool = true
@export var simulated_top_inset: int = 40
@export var simulated_bottom_inset: int = 24
@export var horizontal_padding: int = 12


func _ready() -> void:
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()


func _apply_safe_area() -> void:
	var top_margin: int = 8
	var bottom_margin: int = 8
	var left_margin: int = horizontal_padding
	var right_margin: int = horizontal_padding

	if OS.has_feature("web"):
		top_margin = 10
		bottom_margin = 14
	elif OS.has_feature("mobile"):
		var safe_rect: Rect2i = DisplayServer.get_display_safe_area()
		var screen_size: Vector2i = DisplayServer.screen_get_size()
		var viewport_size: Vector2 = get_viewport_rect().size

		if screen_size.x > 0 and screen_size.y > 0:
			var scale_x: float = viewport_size.x / float(screen_size.x)
			var scale_y: float = viewport_size.y / float(screen_size.y)

			top_margin = maxi(8, int(roundf(float(safe_rect.position.y) * scale_y)))
			var raw_bottom: int = screen_size.y - (safe_rect.position.y + safe_rect.size.y)
			bottom_margin = maxi(8, int(roundf(float(raw_bottom) * scale_y)))
			left_margin = maxi(horizontal_padding, int(roundf(float(safe_rect.position.x) * scale_x)))
			var raw_right: int = screen_size.x - (safe_rect.position.x + safe_rect.size.x)
			right_margin = maxi(horizontal_padding, int(roundf(float(raw_right) * scale_x)))
	elif simulate_iphone_in_editor:
		top_margin = simulated_top_inset
		bottom_margin = simulated_bottom_inset

	add_theme_constant_override("margin_top", top_margin)
	add_theme_constant_override("margin_bottom", bottom_margin)
	add_theme_constant_override("margin_left", left_margin)
	add_theme_constant_override("margin_right", right_margin)
