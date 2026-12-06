class_name IconBadge
extends Control
## Icono vectorial 2D nitido para UI movil (evita cuadros faltantes de emojis en Web/Safari).

@export var icon_name: String = "money":
	set(value):
		icon_name = value
		queue_redraw()

@export var icon_color: Color = Color(0.95, 0.80, 0.28):
	set(value):
		icon_color = value
		queue_redraw()

@export var show_bg: bool = false:
	set(value):
		show_bg = value
		queue_redraw()

@export var bg_color: Color = Color(0.18, 0.22, 0.30, 1.0):
	set(value):
		bg_color = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(28, 28)


func _draw() -> void:
	var s: float = minf(size.x, size.y)
	if s <= 2.0:
		return
	var c := size * 0.5
	var r: float = s * 0.44

	if show_bg:
		draw_circle(c, s * 0.48, bg_color)

	var col: Color = icon_color
	var dark := Color(0.08, 0.10, 0.14)
	var light := Color(0.97, 0.98, 1.0)
	var font: Font = ThemeDB.fallback_font

	match icon_name:
		"money":
			draw_circle(c, r, Color(0.95, 0.76, 0.20))
			draw_circle(c, r * 0.78, Color(0.84, 0.62, 0.12))
			draw_string(font, Vector2(c.x - r * 0.5, c.y + r * 0.42), "$", HORIZONTAL_ALIGNMENT_CENTER, r, int(r * 1.25), dark)
		"star":
			var pts := PackedVector2Array()
			for i in range(10):
				var ang: float = -PI * 0.5 + float(i) * PI / 5.0
				var rad: float = r if (i % 2 == 0) else r * 0.44
				pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
			draw_colored_polygon(pts, col)
		"risk":
			# Matraz / indicador sanitario
			var flask := PackedVector2Array([
				c + Vector2(-r * 0.25, -r * 0.85),
				c + Vector2(r * 0.25, -r * 0.85),
				c + Vector2(r * 0.25, -r * 0.2),
				c + Vector2(r * 0.85, r * 0.8),
				c + Vector2(-r * 0.85, r * 0.8),
				c + Vector2(-r * 0.25, -r * 0.2),
			])
			draw_colored_polygon(flask, col)
			draw_circle(c + Vector2(0, r * 0.35), r * 0.22, light)
		"mission":
			draw_rect(Rect2(c.x - r * 0.65, c.y - r * 0.78, r * 1.3, r * 1.6), col)
			draw_rect(Rect2(c.x - r * 0.32, c.y - r * 0.95, r * 0.64, r * 0.34), light)
			draw_line(c + Vector2(-r * 0.38, -r * 0.15), c + Vector2(r * 0.38, -r * 0.15), dark, 2.0)
			draw_line(c + Vector2(-r * 0.38, r * 0.25), c + Vector2(r * 0.38, r * 0.25), dark, 2.0)
			draw_line(c + Vector2(-r * 0.38, r * 0.55), c + Vector2(r * 0.15, r * 0.55), dark, 2.0)
		"pause":
			draw_rect(Rect2(c.x - r * 0.55, c.y - r * 0.65, r * 0.38, r * 1.3), col)
			draw_rect(Rect2(c.x + r * 0.17, c.y - r * 0.65, r * 0.38, r * 1.3), col)
		"play":
			var tri := PackedVector2Array([
				c + Vector2(-r * 0.45, -r * 0.68),
				c + Vector2(r * 0.72, 0.0),
				c + Vector2(-r * 0.45, r * 0.68),
			])
			draw_colored_polygon(tri, col)
		"farm":
			# Tractor / Granja
			draw_rect(Rect2(c.x - r * 0.75, c.y - r * 0.25, r * 1.15, r * 0.65), col)
			draw_rect(Rect2(c.x - r * 0.15, c.y - r * 0.75, r * 0.58, r * 0.55), col.lightened(0.2))
			draw_circle(c + Vector2(r * 0.35, r * 0.48), r * 0.36, dark)
			draw_circle(c + Vector2(r * 0.35, r * 0.48), r * 0.16, light)
			draw_circle(c + Vector2(-r * 0.48, r * 0.56), r * 0.24, dark)
		"plant":
			# Fabrica con techo sierra
			draw_rect(Rect2(c.x - r * 0.8, c.y - r * 0.15, r * 1.6, r * 0.95), col)
			var roof := PackedVector2Array([
				c + Vector2(-r * 0.8, -r * 0.15),
				c + Vector2(-r * 0.3, -r * 0.65),
				c + Vector2(-r * 0.3, -r * 0.15),
				c + Vector2(r * 0.25, -r * 0.65),
				c + Vector2(r * 0.25, -r * 0.15),
			])
			draw_colored_polygon(roof, col.lightened(0.18))
			draw_rect(Rect2(c.x + r * 0.42, c.y - r * 0.88, r * 0.3, r * 0.78), col.darkened(0.15))
		"burger":
			draw_rect(Rect2(c.x - r * 0.8, c.y - r * 0.62, r * 1.6, r * 0.38), Color(0.92, 0.66, 0.24))
			draw_rect(Rect2(c.x - r * 0.84, c.y - r * 0.20, r * 1.68, r * 0.20), Color(0.32, 0.76, 0.36))
			draw_rect(Rect2(c.x - r * 0.80, c.y + r * 0.04, r * 1.60, r * 0.32), Color(0.54, 0.24, 0.14))
			draw_rect(Rect2(c.x - r * 0.76, c.y + r * 0.40, r * 1.52, r * 0.28), Color(0.92, 0.66, 0.24))
		"corp":
			draw_rect(Rect2(c.x - r * 0.62, c.y - r * 0.82, r * 1.24, r * 1.64), col)
			for row in range(3):
				for cl in range(2):
					draw_rect(Rect2(c.x - r * 0.38 + float(cl) * r * 0.48, c.y - r * 0.58 + float(row) * r * 0.42, r * 0.28, r * 0.24), light)
		"seed":
			draw_line(c + Vector2(0, r * 0.75), c + Vector2(0, -r * 0.65), col, 2.5)
			draw_circle(c + Vector2(-r * 0.32, -r * 0.25), r * 0.24, col)
			draw_circle(c + Vector2(r * 0.32, -r * 0.05), r * 0.24, col)
			draw_circle(c + Vector2(0, -r * 0.62), r * 0.24, col.lightened(0.2))
		"dna":
			draw_line(c + Vector2(-r * 0.55, -r * 0.7), c + Vector2(r * 0.55, r * 0.7), col, 3.0)
			draw_line(c + Vector2(r * 0.55, -r * 0.7), c + Vector2(-r * 0.55, r * 0.7), col.lightened(0.25), 3.0)
			draw_line(c + Vector2(-r * 0.4, -r * 0.35), c + Vector2(r * 0.4, -r * 0.35), light, 2.0)
			draw_line(c + Vector2(-r * 0.4, r * 0.35), c + Vector2(r * 0.4, r * 0.35), light, 2.0)
		"cow":
			draw_rect(Rect2(c.x - r * 0.68, c.y - r * 0.35, r * 1.12, r * 0.72), light)
			draw_rect(Rect2(c.x - r * 0.32, c.y - r * 0.25, r * 0.44, r * 0.34), dark)
			draw_circle(c + Vector2(r * 0.52, -r * 0.12), r * 0.32, Color(0.92, 0.82, 0.76))
		"truck":
			draw_rect(Rect2(c.x - r * 0.82, c.y - r * 0.42, r * 1.05, r * 0.78), col)
			draw_rect(Rect2(c.x + r * 0.24, c.y - r * 0.16, r * 0.56, r * 0.52), col.lightened(0.22))
			draw_circle(c + Vector2(-r * 0.42, r * 0.48), r * 0.24, dark)
			draw_circle(c + Vector2(r * 0.46, r * 0.48), r * 0.24, dark)
		"sprout":
			draw_line(c + Vector2(0, r * 0.72), c + Vector2(0, -r * 0.1), col, 2.5)
			draw_circle(c + Vector2(-r * 0.34, -r * 0.22), r * 0.32, col)
			draw_circle(c + Vector2(r * 0.34, -r * 0.38), r * 0.32, col.lightened(0.2))
		"axe":
			draw_line(c + Vector2(-r * 0.55, r * 0.68), c + Vector2(r * 0.55, -r * 0.68), Color(0.68, 0.46, 0.24), 3.2)
			draw_rect(Rect2(c.x + r * 0.05, c.y - r * 0.72, r * 0.62, r * 0.44), col)
		"bolt":
			var bolt := PackedVector2Array([
				c + Vector2(r * 0.15, -r * 0.85),
				c + Vector2(-r * 0.55, r * 0.08),
				c + Vector2(r * 0.05, r * 0.08),
				c + Vector2(-r * 0.18, r * 0.85),
				c + Vector2(r * 0.58, -r * 0.12),
				c + Vector2(-r * 0.02, -r * 0.12),
			])
			draw_colored_polygon(bolt, col)
		"soap":
			draw_circle(c, r * 0.82, col)
			draw_rect(Rect2(c.x - r * 0.18, c.y - r * 0.48, r * 0.36, r * 0.96), light)
			draw_rect(Rect2(c.x - r * 0.48, c.y - r * 0.18, r * 0.96, r * 0.36), light)
		"trash":
			draw_rect(Rect2(c.x - r * 0.55, c.y - r * 0.35, r * 1.1, r * 1.1), col)
			draw_rect(Rect2(c.x - r * 0.72, c.y - r * 0.58, r * 1.44, r * 0.20), col.lightened(0.2))
			draw_line(c + Vector2(-r * 0.2, -r * 0.15), c + Vector2(-r * 0.2, r * 0.55), dark, 2.0)
			draw_line(c + Vector2(r * 0.2, -r * 0.15), c + Vector2(r * 0.2, r * 0.55), dark, 2.0)
		"warning":
			var wt := PackedVector2Array([
				c + Vector2(0, -r * 0.85),
				c + Vector2(-r * 0.85, r * 0.72),
				c + Vector2(r * 0.85, r * 0.72),
			])
			draw_colored_polygon(wt, col)
			draw_string(font, Vector2(c.x - r * 0.4, c.y + r * 0.52), "!", HORIZONTAL_ALIGNMENT_CENTER, r * 0.8, int(r * 1.3), dark)
		"chef":
			draw_circle(c + Vector2(0, r * 0.24), r * 0.44, Color(0.95, 0.82, 0.68))
			draw_rect(Rect2(c.x - r * 0.52, c.y - r * 0.52, r * 1.04, r * 0.42), light)
			draw_circle(c + Vector2(-r * 0.34, -r * 0.46), r * 0.26, light)
			draw_circle(c + Vector2(0, -r * 0.56), r * 0.30, light)
			draw_circle(c + Vector2(r * 0.34, -r * 0.46), r * 0.26, light)
		"tag":
			var tag_poly := PackedVector2Array([
				c + Vector2(-r * 0.75, -r * 0.15),
				c + Vector2(r * 0.05, -r * 0.80),
				c + Vector2(r * 0.78, -r * 0.08),
				c + Vector2(0.0, r * 0.78),
			])
			draw_colored_polygon(tag_poly, col)
			draw_circle(c + Vector2(r * 0.22, -r * 0.35), r * 0.15, dark)
		"trophy":
			draw_rect(Rect2(c.x - r * 0.55, c.y - r * 0.72, r * 1.1, r * 0.78), col)
			draw_rect(Rect2(c.x - r * 0.16, c.y + r * 0.06, r * 0.32, r * 0.44), col)
			draw_rect(Rect2(c.x - r * 0.48, c.y + r * 0.48, r * 0.96, r * 0.24), col.darkened(0.15))
		"broom":
			draw_line(c + Vector2(-r * 0.55, -r * 0.72), c + Vector2(r * 0.25, r * 0.25), Color(0.72, 0.50, 0.24), 3.0)
			var br := PackedVector2Array([
				c + Vector2(0.0, r * 0.15),
				c + Vector2(r * 0.78, r * 0.42),
				c + Vector2(r * 0.35, r * 0.82),
				c + Vector2(-r * 0.18, r * 0.52),
			])
			draw_colored_polygon(br, col)
		"megaphone":
			var cone := PackedVector2Array([
				c + Vector2(-r * 0.72, -r * 0.15),
				c + Vector2(r * 0.65, -r * 0.68),
				c + Vector2(r * 0.65, r * 0.56),
				c + Vector2(-r * 0.72, r * 0.22),
			])
			draw_colored_polygon(cone, col)
			draw_rect(Rect2(c.x - r * 0.56, c.y + r * 0.20, r * 0.26, r * 0.52), col.darkened(0.2))
		"handshake":
			draw_circle(c + Vector2(-r * 0.30, 0.0), r * 0.45, col)
			draw_circle(c + Vector2(r * 0.30, 0.0), r * 0.45, col.lightened(0.22))
			draw_rect(Rect2(c.x - r * 0.35, c.y - r * 0.16, r * 0.70, r * 0.32), light)
		"briefcase":
			draw_rect(Rect2(c.x - r * 0.78, c.y - r * 0.42, r * 1.56, r * 1.12), col)
			draw_rect(Rect2(c.x - r * 0.34, c.y - r * 0.72, r * 0.68, r * 0.32), col, false, 2.5)
			draw_rect(Rect2(c.x - r * 0.16, c.y - r * 0.04, r * 0.32, r * 0.26), Color(0.96, 0.80, 0.24))
		"check":
			draw_circle(c, r * 0.86, Color(0.18, 0.68, 0.38))
			draw_line(c + Vector2(-r * 0.38, r * 0.02), c + Vector2(-r * 0.08, r * 0.36), light, 3.0)
			draw_line(c + Vector2(-r * 0.08, r * 0.36), c + Vector2(r * 0.44, -r * 0.34), light, 3.0)
		"cross":
			draw_circle(c, r * 0.86, Color(0.76, 0.22, 0.22))
			draw_line(c + Vector2(-r * 0.36, -r * 0.36), c + Vector2(r * 0.36, r * 0.36), light, 3.0)
			draw_line(c + Vector2(r * 0.36, -r * 0.36), c + Vector2(-r * 0.36, r * 0.36), light, 3.0)
		_:
			draw_circle(c, r * 0.7, col)
