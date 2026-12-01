class_name UI
extends RefCounted
## ابزارهای ساخت رابط کاربری با کد

const KINDS := {"green": "#22c55e", "blue": "#3b82f6", "purple": "#8b5cf6", "orange": "#f59e0b", "dark": "#2b3342", "red": "#ef4444", "cyan": "#0ea5e9"}

static func label(text: String = "", size: int = 16, color: Color = Color.WHITE, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func box(kind: String) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(KINDS.get(kind, kind))
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

static func style(b: Button, kind: String) -> void:
	var n := box(kind)
	var p := box(kind)
	p.bg_color = n.bg_color.darkened(0.25)
	var d := box(kind)
	d.bg_color = n.bg_color
	d.bg_color.a = 0.4
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", n)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("focus", n)
	b.add_theme_stylebox_override("disabled", d)

static func button(text: String, kind: String = "blue", size: int = 16) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.6))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	style(b, kind)
	return b

static func set_kind(b: Button, kind: String) -> void:
	style(b, kind)

static func vbox(sep: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func hbox(sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

static func fill(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c

static func stretch(c: Control, ratio: float) -> Control:
	fill(c)
	c.size_flags_stretch_ratio = ratio
	return c

## قرار دادن کنترل با کسرهای صفحه (عرض/ارتفاع والد)
static func place(c: Control, fx: float, fy: float, fw: float, fh: float) -> void:
	c.anchor_left = fx
	c.anchor_top = fy
	c.anchor_right = fx + fw
	c.anchor_bottom = fy + fh
	c.offset_left = 0
	c.offset_top = 0
	c.offset_right = 0
	c.offset_bottom = 0

static func full(c: Control) -> void:
	place(c, 0, 0, 1, 1)

static func margin(c: Control, m: int) -> MarginContainer:
	var mc := MarginContainer.new()
	mc.add_theme_constant_override("margin_left", m)
	mc.add_theme_constant_override("margin_right", m)
	mc.add_theme_constant_override("margin_top", m)
	mc.add_theme_constant_override("margin_bottom", m)
	mc.add_child(c)
	fill(mc)
	return mc
