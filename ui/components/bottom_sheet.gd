class_name BottomSheet
extends Control
## Tarjeta deslizable desde abajo estilo iOS (Bottom Sheet) con botones tactiles >= 58px.

var _backdrop: Button
var _sheet_panel: PanelContainer
var _title_label: Label
var _subtitle_label: Label
var _items_box: VBoxContainer
var _close_btn: Button
var _tween: Tween


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

	# Fondo semitransparente tocable para cerrar
	_backdrop = Button.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.flat = true
	var bd_style := StyleBoxFlat.new()
	bd_style.bg_color = Color(0.02, 0.03, 0.05, 0.68)
	_backdrop.add_theme_stylebox_override("normal", bd_style)
	_backdrop.add_theme_stylebox_override("hover", bd_style)
	_backdrop.add_theme_stylebox_override("pressed", bd_style)
	_backdrop.pressed.connect(close_sheet)
	add_child(_backdrop)

	# Panel inferior anclado abajo
	_sheet_panel = PanelContainer.new()
	_sheet_panel.anchor_left = 0.0
	_sheet_panel.anchor_right = 1.0
	_sheet_panel.anchor_top = 1.0
	_sheet_panel.anchor_bottom = 1.0
	_sheet_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var sheet_style := StyleBoxFlat.new()
	sheet_style.bg_color = Color(0.11, 0.13, 0.19, 0.99)
	sheet_style.corner_radius_top_left = 20
	sheet_style.corner_radius_top_right = 20
	sheet_style.corner_radius_bottom_left = 0
	sheet_style.corner_radius_bottom_right = 0
	sheet_style.border_color = Color(0.26, 0.32, 0.44, 1.0)
	sheet_style.border_width_top = 2
	sheet_style.content_margin_left = 16
	sheet_style.content_margin_right = 16
	sheet_style.content_margin_top = 12
	sheet_style.content_margin_bottom = 26
	_sheet_panel.add_theme_stylebox_override("panel", sheet_style)
	add_child(_sheet_panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	_sheet_panel.add_child(root_vbox)

	# Barra "handle" superior estilo iOS
	var handle_center := CenterContainer.new()
	root_vbox.add_child(handle_center)
	var handle := ColorRect.new()
	handle.custom_minimum_size = Vector2(46, 5)
	handle.color = Color(0.38, 0.44, 0.56, 0.9)
	handle_center.add_child(handle)

	# Encabezado + boton cerrar (>= 44x44)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root_vbox.add_child(header)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	header.add_child(title_box)

	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 18)
	title_box.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.add_theme_font_size_override("font_size", 12)
	_subtitle_label.modulate = Color(0.72, 0.78, 0.88)
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_box.add_child(_subtitle_label)

	_close_btn = Button.new()
	_close_btn.text = "X"
	_close_btn.custom_minimum_size = Vector2(44, 44)
	_close_btn.add_theme_font_size_override("font_size", 15)
	var c_st := StyleBoxFlat.new()
	c_st.bg_color = Color(0.20, 0.24, 0.32)
	c_st.set_corner_radius_all(22)
	_close_btn.add_theme_stylebox_override("normal", c_st)
	_close_btn.add_theme_stylebox_override("hover", c_st)
	_close_btn.add_theme_stylebox_override("pressed", c_st)
	_close_btn.pressed.connect(close_sheet)
	header.add_child(_close_btn)

	# Contenedor de acciones
	_items_box = VBoxContainer.new()
	_items_box.add_theme_constant_override("separation", 8)
	root_vbox.add_child(_items_box)


func open_actions(title: String, subtitle: String, actions: Array) -> void:
	_title_label.text = title
	_subtitle_label.text = subtitle
	_subtitle_label.visible = not subtitle.is_empty()

	for child in _items_box.get_children():
		child.queue_free()

	for item in actions:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = item
		_items_box.add_child(_create_action_row(d))

	_animate_open()


func open_info(title: String, subtitle: String, lines: Array) -> void:
	_title_label.text = title
	_subtitle_label.text = subtitle
	_subtitle_label.visible = not subtitle.is_empty()

	for child in _items_box.get_children():
		child.queue_free()

	for line in lines:
		var card := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.16, 0.19, 0.26)
		st.set_corner_radius_all(10)
		st.set_content_margin_all(10)
		card.add_theme_stylebox_override("panel", st)

		var lbl := Label.new()
		lbl.text = str(line)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 13)
		card.add_child(lbl)
		_items_box.add_child(card)

	var ok_btn := Button.new()
	ok_btn.text = "Entendido"
	ok_btn.custom_minimum_size = Vector2(0, 48)
	ok_btn.add_theme_font_size_override("font_size", 14)
	var ok_st := StyleBoxFlat.new()
	ok_st.bg_color = Color(0.18, 0.52, 0.85)
	ok_st.set_corner_radius_all(10)
	ok_btn.add_theme_stylebox_override("normal", ok_st)
	ok_btn.add_theme_stylebox_override("hover", ok_st)
	ok_btn.add_theme_stylebox_override("pressed", ok_st)
	ok_btn.pressed.connect(close_sheet)
	_items_box.add_child(ok_btn)

	_animate_open()


func close_sheet() -> void:
	if not visible:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = false


func _animate_open() -> void:
	visible = true
	_sheet_panel.modulate.a = 0.0
	_sheet_panel.offset_top = 80.0
	_sheet_panel.offset_bottom = 80.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_sheet_panel, "modulate:a", 1.0, 0.16)
	_tween.tween_property(_sheet_panel, "offset_bottom", 0.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_sheet_panel, "offset_top", 0.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _create_action_row(d: Dictionary) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 62)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var is_disabled: bool = bool(d.get("disabled", false))
	btn.disabled = is_disabled

	var accent: Color = d.get("accent", Color(0.22, 0.30, 0.44))
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.13, 0.15, 0.20) if is_disabled else accent.darkened(0.45)
	st.border_color = Color(0.22, 0.25, 0.32) if is_disabled else accent
	st.set_border_width_all(1)
	st.set_corner_radius_all(12)
	st.set_content_margin_all(10)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("pressed", st)
	btn.add_theme_stylebox_override("disabled", st)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	btn.add_child(margin)
	margin.add_child(row)

	var icon := IconBadge.new()
	icon.custom_minimum_size = Vector2(36, 36)
	icon.icon_name = str(d.get("icon", "star"))
	icon.icon_color = Color(0.45, 0.48, 0.54) if is_disabled else d.get("icon_color", accent)
	icon.show_bg = true
	icon.bg_color = Color(0.10, 0.12, 0.16)
	row.add_child(icon)

	var txt_col := VBoxContainer.new()
	txt_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt_col.alignment = BoxContainer.ALIGNMENT_CENTER
	txt_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt_col.add_theme_constant_override("separation", 2)
	row.add_child(txt_col)

	var name_lbl := Label.new()
	name_lbl.text = str(d.get("title", "Accion"))
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.modulate = Color(0.52, 0.56, 0.62) if is_disabled else Color(0.97, 0.98, 1.0)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt_col.add_child(name_lbl)

	var eff_lbl := Label.new()
	eff_lbl.text = str(d.get("effect", ""))
	eff_lbl.add_theme_font_size_override("font_size", 11)
	eff_lbl.modulate = Color(0.45, 0.48, 0.54) if is_disabled else Color(0.76, 0.84, 0.94)
	eff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eff_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt_col.add_child(eff_lbl)

	var cost_lbl := Label.new()
	cost_lbl.text = str(d.get("cost_text", ""))
	cost_lbl.add_theme_font_size_override("font_size", 13)
	cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cost_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cost_lbl.modulate = Color(0.50, 0.52, 0.58) if is_disabled else Color(0.98, 0.86, 0.36)
	cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(cost_lbl)

	var cb: Variant = d.get("callback", null)
	var keep_open: bool = bool(d.get("keep_open", false))
	btn.pressed.connect(func() -> void:
		if cb is Callable:
			cb.call()
		if not keep_open:
			close_sheet()
	)
	return btn
