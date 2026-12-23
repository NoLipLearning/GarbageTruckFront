# NET: local-only
class_name SliceHud
extends CanvasLayer
## On-screen display: payload and pay, what to do next, the fork line-up view, pop-up
## text, the end card, and touch buttons on phones.

signal touch_input(action: StringName, pressed: bool)

const GREEN := Color(0.36, 0.86, 0.42)
const AMBER := Color(1.0, 0.76, 0.16)
const RED := Color(1.0, 0.36, 0.28)
const INK := Color(0.05, 0.07, 0.06, 0.82)

var font: Font = load("res://assets/slice/fonts/LilitaOne-Regular.ttf")
var root := Control.new()
var pounds := 0.0
var dollars := 0.0
var _pounds_shown := 0.0
var _dollars_shown := 0.0
var _weight: Label
var _money: Label
var _stop: Label
var _tip: Label
var _keys: Label
var _aim_view: AimView
var _card: PanelContainer
var _card_text: Label
var _pop_lane := 0


## Top-down picture of the forks and the dumpster pockets.
class AimView:
	extends Control
	var aim: FrontLoader.Aim
	var font: Font

	func _draw() -> void:
		if aim == null or aim.dumpster == null:
			return
		var middle := Vector2(size.x / 2, size.y - 34)
		var zoom := 26.0
		var good := aim.straight
		var color := GREEN if good else AMBER
		draw_style_box(_back(), Rect2(Vector2.ZERO, size))
		draw_set_transform(middle, 0.0, Vector2.ONE)
		draw_rect(Rect2(-1.25 * zoom, 4, 2.5 * zoom, 22), Color(0.1, 0.42, 0.24))
		for side: float in [-1.0, 1.0]:
			var x := side * 0.925 * zoom
			draw_line(Vector2(x, 6), Vector2(x, -1.5 * zoom), Color(0.85, 0.88, 0.86), 5.0)
			draw_dashed_line(Vector2(x, -1.5 * zoom), Vector2(x, -size.y + 44), Color(color, 0.55), 2.0, 6.0)
		var at := Vector2(aim.lateral * zoom, -minf(aim.gap + 0.75, 4.6) * zoom)
		draw_set_transform(middle + at, -aim.yaw, Vector2.ONE)
		draw_rect(Rect2(-0.83 * zoom, -0.68 * zoom, 1.66 * zoom, 1.36 * zoom), Color(0.16, 0.36, 0.6))
		for side: float in [-1.0, 1.0]:
			draw_rect(Rect2(side * 0.925 * zoom - 5, -0.6 * zoom, 10, 1.2 * zoom), color)
		draw_set_transform(Vector2.ZERO)

	func _back() -> StyleBoxFlat:
		var box := StyleBoxFlat.new()
		box.bg_color = INK
		box.set_corner_radius_all(12)
		return box


func _ready() -> void:
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var panel := _panel(Vector2(20, 18), Vector2(250, 104))
	_weight = _label(panel, 34, Color.WHITE, Vector2(16, 8))
	_money = _label(panel, 34, GREEN, Vector2(16, 52))
	_stop = _label(root, 24, Color(1, 1, 1), Vector2(24, 128))
	_stop.add_theme_constant_override("outline_size", 8)
	_tip = _label(root, 30, Color.WHITE, Vector2.ZERO)
	_tip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_tip.offset_top = -120
	_tip.offset_bottom = -70
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.add_theme_constant_override("outline_size", 10)
	_keys = _label(root, 18, Color(1, 1, 1, 0.85), Vector2.ZERO)
	_keys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_keys.offset_top = -40
	_keys.offset_bottom = -12
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_keys.add_theme_constant_override("outline_size", 6)
	_keys.text = "W A S D  drive     UP / DOWN  arms     SPACE  brake     C  front view     H  horn     R  start over"
	_aim_view = AimView.new()
	_aim_view.font = font
	_aim_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aim_view.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_aim_view.offset_left = -190
	_aim_view.offset_right = -20
	_aim_view.offset_top = 18
	_aim_view.offset_bottom = 218
	root.add_child(_aim_view)
	_build_card()
	if DisplayServer.is_touchscreen_available():
		_build_touch()


func _panel(at: Vector2, size: Vector2) -> Panel:
	var panel := Panel.new()
	var box := StyleBoxFlat.new()
	box.bg_color = INK
	box.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", box)
	panel.position = at
	panel.size = size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	return panel


func _label(parent: Control, size: int, color: Color, at: Vector2) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	label.position = at
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _build_card() -> void:
	_card = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.04, 0.07, 0.055, 0.92)
	box.set_corner_radius_all(20)
	box.set_content_margin_all(34)
	_card.add_theme_stylebox_override("panel", box)
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_text = Label.new()
	_card_text.add_theme_font_override("font", font)
	_card_text.add_theme_font_size_override("font_size", 34)
	_card_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.add_child(_card_text)
	_card.visible = false
	root.add_child(_card)


func _build_touch() -> void:
	_keys.visible = false
	# action, text, horizontal anchor, offset from the bottom corner, size
	var buttons := [
		[&"steer_left", "<", 0.0, Vector2(20, -130), Vector2(105, 110)],
		[&"steer_right", ">", 0.0, Vector2(135, -130), Vector2(105, 110)],
		[&"arm_up", "LIFT", 0.0, Vector2(20, -300), Vector2(105, 75)],
		[&"arm_down", "LOWER", 0.0, Vector2(135, -300), Vector2(105, 75)],
		[&"gas", "GO", 1.0, Vector2(-125, -130), Vector2(105, 110)],
		[&"reverse", "BACK", 1.0, Vector2(-240, -130), Vector2(105, 110)],
		[&"camera", "VIEW", 1.0, Vector2(-125, -215), Vector2(105, 70)],
		[&"restart", "AGAIN", 1.0, Vector2(-240, -215), Vector2(105, 70)],
	]
	for entry: Array in buttons:
		var pad := TouchPad.new()
		pad.text = entry[1]
		pad.font = font
		pad.anchor_left = entry[2]
		pad.anchor_right = entry[2]
		pad.anchor_top = 1.0
		pad.anchor_bottom = 1.0
		var at: Vector2 = entry[3]
		var size: Vector2 = entry[4]
		pad.offset_left = at.x
		pad.offset_top = at.y
		pad.offset_right = at.x + size.x
		pad.offset_bottom = at.y + size.y
		var action: StringName = entry[0]
		pad.changed.connect(func(down: bool) -> void: touch_input.emit(action, down))
		root.add_child(pad)


## A button that tracks its own finger, so steering and lifting work at the same time.
class TouchPad:
	extends Control
	signal changed(down: bool)
	var text := ""
	var font: Font
	var _finger := -1

	func _input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var touch := event as InputEventScreenTouch
			if touch.pressed and _finger < 0 and get_global_rect().has_point(touch.position):
				_finger = touch.index
				changed.emit(true)
				queue_redraw()
			elif not touch.pressed and touch.index == _finger:
				_finger = -1
				changed.emit(false)
				queue_redraw()

	func _draw() -> void:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.04, 0.14, 0.09, 0.9 if _finger >= 0 else 0.6)
		box.border_color = Color(1, 1, 1, 0.6)
		box.set_border_width_all(2)
		box.set_corner_radius_all(16)
		draw_style_box(box, Rect2(Vector2.ZERO, size))
		draw_string(font, Vector2(0, size.y / 2 + 10), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 26)


func show_aim(aim: FrontLoader.Aim) -> void:
	_aim_view.aim = aim
	_aim_view.visible = aim != null and aim.dumpster != null and aim.gap < 11.0
	_aim_view.queue_redraw()


func set_stop(text: String) -> void:
	_stop.text = text


func set_tip(text: String, color := Color.WHITE) -> void:
	_tip.text = text
	_tip.add_theme_color_override("font_color", color)


## Big text that jumps up and fades.
func pop(text: String, color := Color.WHITE, size := 64) -> void:
	var label := _label(root, size, color, Vector2.ZERO)
	label.text = text
	label.add_theme_constant_override("outline_size", 14)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.offset_top = 130 + _pop_lane * 62
	_pop_lane = (_pop_lane + 1) % 3
	label.pivot_offset = Vector2(root.size.x / 2, 30)
	label.scale = Vector2.ONE * 0.4
	var show_it := label.create_tween()
	show_it.tween_property(label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	show_it.tween_interval(1.0)
	show_it.tween_property(label, "modulate:a", 0.0, 0.35)
	show_it.parallel().tween_property(label, "offset_top", label.offset_top - 40, 0.35)
	show_it.tween_callback(label.queue_free)


func show_card(text: String) -> void:
	_card_text.text = text
	_card.visible = true


func hide_card() -> void:
	_card.visible = false


func _process(delta: float) -> void:
	_pounds_shown = lerpf(_pounds_shown, pounds, 1.0 - exp(-7.0 * delta))
	_dollars_shown = lerpf(_dollars_shown, dollars, 1.0 - exp(-7.0 * delta))
	_weight.text = "%s lb" % _commas(roundi(_pounds_shown))
	_money.text = "$%d" % roundi(_dollars_shown)


static func _commas(value: int) -> String:
	var text := str(value)
	return text if value < 1000 else text.left(-3) + "," + text.right(3)
