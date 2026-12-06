class_name UITheme
extends RefCounted
## The look of every button and panel: dark teal panels, sunrise-gold accents.
## Change the colours here and the whole game's menus change with them.

const TEAL_DARK := Color("#0f2a33")
const TEAL := Color("#184450")
const TEAL_LIGHT := Color("#23606e")
const GOLD := Color("#f2b33d")
const SUNRISE := Color("#ff7b3a")
const CREAM := Color("#fbf1dc")
const GLOOM := Color("#2a1f4a")

static var _theme: Theme
static var _title_font: Font


static func title_font() -> Font:
	if _title_font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Arial Black", "Segoe UI Black", "Impact", "Helvetica Neue", "Verdana", "DejaVu Sans"])
		f.font_weight = 900
		_title_font = f
	return _title_font


static func get_theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font_size = 20

	var panel := _box(Color(TEAL_DARK, 0.92), GOLD.darkened(0.35), 2, 14)
	panel.content_margin_left = 18
	panel.content_margin_right = 18
	panel.content_margin_top = 14
	panel.content_margin_bottom = 14
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)

	t.set_stylebox("normal", "Button", _box(TEAL, TEAL_LIGHT, 2, 10, 10))
	t.set_stylebox("hover", "Button", _box(TEAL_LIGHT, GOLD, 2, 10, 10))
	t.set_stylebox("pressed", "Button", _box(GOLD.darkened(0.25), GOLD, 2, 10, 10))
	t.set_stylebox("disabled", "Button", _box(Color(TEAL_DARK, 0.7), Color(TEAL, 0.6), 2, 10, 10))
	t.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), GOLD, 2, 10, 10))
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", TEAL_DARK)
	t.set_color("font_disabled_color", "Button", Color(CREAM, 0.35))
	t.set_font_size("font_size", "Button", 22)

	for type in ["OptionButton", "LineEdit", "SpinBox"]:
		t.set_stylebox("normal", type, _box(Color("#0b1f26"), TEAL_LIGHT, 2, 8, 8))
		t.set_stylebox("focus", type, _box(Color(0, 0, 0, 0), GOLD, 2, 8, 8))
	t.set_stylebox("hover", "OptionButton", _box(TEAL, GOLD, 2, 8, 8))
	t.set_stylebox("pressed", "OptionButton", _box(TEAL, GOLD, 2, 8, 8))
	t.set_color("font_color", "LineEdit", CREAM)
	t.set_color("font_color", "OptionButton", CREAM)
	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_color", "CheckBox", CREAM)
	t.set_stylebox("panel", "PopupMenu", _box(TEAL_DARK, GOLD.darkened(0.3), 2, 8, 6))
	t.set_color("font_color", "PopupMenu", CREAM)
	t.set_stylebox("hover", "PopupMenu", _box(TEAL_LIGHT, TEAL_LIGHT, 0, 4, 4))
	t.set_stylebox("slider", "HSlider", _box(Color("#0b1f26"), TEAL_LIGHT, 1, 4, 0))
	t.set_stylebox("grabber_area", "HSlider", _box(GOLD.darkened(0.2), GOLD, 1, 4, 0))
	t.set_stylebox("grabber_area_highlight", "HSlider", _box(GOLD, GOLD, 1, 4, 0))
	_theme = t
	return t


static func _box(bg: Color, border: Color, border_w: int, radius: int, pad: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	if pad > 0:
		s.content_margin_left = pad + 6
		s.content_margin_right = pad + 6
		s.content_margin_top = pad * 0.6
		s.content_margin_bottom = pad * 0.6
	s.shadow_color = Color(0, 0, 0, 0.25)
	s.shadow_size = 3
	return s


## Helper: a big heading label.
static func heading(text: String, size: int = 34) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", title_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", GOLD)
	l.add_theme_color_override("font_outline_color", TEAL_DARK)
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func label(text: String, size: int = 20, color: Color = CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func button(text: String, callback: Callable, min_width: float = 280.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 50)
	b.pressed.connect(callback)
	return b
