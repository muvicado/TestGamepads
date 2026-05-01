extends Control

# Test Gamepads
# A compact Godot 4.x gamepad explorer.
# It detects connected joypads, draws a simple visual for each one, and lights up
# D-pad + face buttons A/B/X/Y when pressed. It also shows all pressed buttons
# and live axis values so you can identify mappings on unfamiliar controllers.

const FACE_BUTTONS := {
	"A": JOY_BUTTON_A,
	"B": JOY_BUTTON_B,
	"X": JOY_BUTTON_X,
	"Y": JOY_BUTTON_Y,
}

const DPAD_BUTTONS := {
	"Up": JOY_BUTTON_DPAD_UP,
	"Down": JOY_BUTTON_DPAD_DOWN,
	"Left": JOY_BUTTON_DPAD_LEFT,
	"Right": JOY_BUTTON_DPAD_RIGHT,
}

const KNOWN_BUTTONS := [
	"A", "B", "X", "Y",
	"Back", "Guide", "Start",
	"Left Stick", "Right Stick",
	"Left Shoulder", "Right Shoulder",
	"D-pad Up", "D-pad Down", "D-pad Left", "D-pad Right",
	"Misc 1", "Paddle 1", "Paddle 2", "Paddle 3", "Paddle 4",
	"Touchpad"
]

const KNOWN_AXES := [
	"Left X", "Left Y", "Right X", "Right Y", "Trigger L2", "Trigger R2"
]

var connected_ids: Array[int] = []
var status_message := ""

func _ready() -> void:
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_refresh_gamepads()
	set_process(true)

func _process(_delta: float) -> void:
	# Redraw continuously so button and axis state feels immediate.
	queue_redraw()

func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	_refresh_gamepads()

func _refresh_gamepads() -> void:
	connected_ids = Input.get_connected_joypads()
	connected_ids.sort()
	if connected_ids.is_empty():
		status_message = "No gamepads detected. Connect a USB or Bluetooth controller, then press a button."
	else:
		status_message = "Connected gamepads: %d" % connected_ids.size()
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	# Any joypad activity triggers a redraw, and helps wake up some OS/controller combos.
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		queue_redraw()

func _draw() -> void:
	_draw_background()
	_draw_title()

	if connected_ids.is_empty():
		_draw_empty_state()
		return

	var cols := 2
	var margin := 28.0
	var gap := 24.0
	var top := 110.0
	var available_w := size.x - margin * 2.0 - gap
	var card_w := available_w / cols
	var card_h := 265.0

	for i in connected_ids.size():
		var device_id := connected_ids[i]
		var col := i % cols
		var row := i / cols
		var x := margin + col * (card_w + gap)
		var y := top + row * (card_h + gap)
		_draw_gamepad_card(Rect2(Vector2(x, y), Vector2(card_w, card_h)), device_id)

func _draw_background() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.09, 0.11))

func _draw_title() -> void:
	var font := ThemeDB.fallback_font
	var title_size := 30
	var body_size := 16
	draw_string(font, Vector2(28, 44), "Test Gamepads", HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, Color(0.95, 0.97, 1.0))
	draw_string(font, Vector2(28, 74), status_message, HORIZONTAL_ALIGNMENT_LEFT, -1, body_size, Color(0.70, 0.76, 0.84))
	draw_string(font, Vector2(28, size.y - 24), "Tip: press buttons and move sticks. D-pad and A/B/X/Y light up; raw pressed buttons and axes are listed below each controller.", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.55, 0.60, 0.68))

func _draw_empty_state() -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(Vector2(120, 170), Vector2(size.x - 240, 240))
	draw_rect(r, Color(0.12, 0.14, 0.17), true, 18)
	draw_rect(r, Color(0.22, 0.25, 0.30), false, 3)
	draw_string(font, r.position + Vector2(36, 78), "No controllers are visible to Godot yet.", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	draw_string(font, r.position + Vector2(36, 120), "Try USB first, then Bluetooth. On macOS, make sure the controller appears in System Settings.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.75, 0.80, 0.88))
	draw_string(font, r.position + Vector2(36, 150), "If a controller works in the OS but not here, test another renderer or Godot version.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.75, 0.80, 0.88))

func _draw_gamepad_card(card: Rect2, device_id: int) -> void:
	var font := ThemeDB.fallback_font
	var name := Input.get_joy_name(device_id)
	if name.is_empty():
		name = "Unknown controller"

	draw_rect(card, Color(0.12, 0.135, 0.16), true, 16)
	draw_rect(card, Color(0.25, 0.29, 0.35), false, 2)

	draw_string(font, card.position + Vector2(18, 30), "Device %d — %s" % [device_id, name], HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 36, 18, Color(0.95, 0.97, 1.0))

	var cx := card.position.x + card.size.x * 0.50
	var cy := card.position.y + 104.0
	_draw_controller_body(Vector2(cx, cy), card.size.x * 0.74, device_id)
	_draw_raw_state(card, device_id)

func _draw_controller_body(center: Vector2, width: float, device_id: int) -> void:
	var body_color := Color(0.80, 0.84, 0.90)
	var outline_color := Color(0.02, 0.025, 0.035)
	var active_color := Color(0.20, 0.62, 1.00)
	var inactive_color := Color(0.16, 0.18, 0.22)
	var label_color := Color.WHITE

	var body := Rect2(center - Vector2(width * 0.50, 44), Vector2(width, 88))
	draw_rect(body, body_color, true, 28)
	draw_rect(body, outline_color, false, 3)

	# D-pad
	var dpad_center := center + Vector2(-width * 0.27, 0)
	var arm := 17.0
	_draw_dpad_button(dpad_center + Vector2(0, -arm), "U", Input.is_joy_button_pressed(device_id, JOY_BUTTON_DPAD_UP), active_color, inactive_color, label_color)
	_draw_dpad_button(dpad_center + Vector2(0, arm), "D", Input.is_joy_button_pressed(device_id, JOY_BUTTON_DPAD_DOWN), active_color, inactive_color, label_color)
	_draw_dpad_button(dpad_center + Vector2(-arm, 0), "L", Input.is_joy_button_pressed(device_id, JOY_BUTTON_DPAD_LEFT), active_color, inactive_color, label_color)
	_draw_dpad_button(dpad_center + Vector2(arm, 0), "R", Input.is_joy_button_pressed(device_id, JOY_BUTTON_DPAD_RIGHT), active_color, inactive_color, label_color)

	# Face buttons, Xbox/Nintendo-style diamond labels.
	var face_center := center + Vector2(width * 0.28, 0)
	_draw_face_button(face_center + Vector2(0, 18), "A", Input.is_joy_button_pressed(device_id, JOY_BUTTON_A), active_color)
	_draw_face_button(face_center + Vector2(22, 0), "B", Input.is_joy_button_pressed(device_id, JOY_BUTTON_B), active_color)
	_draw_face_button(face_center + Vector2(-22, 0), "X", Input.is_joy_button_pressed(device_id, JOY_BUTTON_X), active_color)
	_draw_face_button(face_center + Vector2(0, -18), "Y", Input.is_joy_button_pressed(device_id, JOY_BUTTON_Y), active_color)

	# Analog stick dots for a bit more live feedback.
	_draw_stick(center + Vector2(-width * 0.10, 22), device_id, JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	_draw_stick(center + Vector2(width * 0.10, 22), device_id, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)

func _draw_dpad_button(pos: Vector2, label: String, active: bool, active_color: Color, inactive_color: Color, label_color: Color) -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(pos - Vector2(12, 12), Vector2(24, 24))
	draw_rect(r, active_color if active else inactive_color, true, 5)
	draw_string(font, pos + Vector2(-5, 5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, label_color)

func _draw_face_button(pos: Vector2, label: String, active: bool, active_color: Color) -> void:
	var font := ThemeDB.fallback_font
	var fill := active_color if active else Color(0.19, 0.21, 0.25)
	draw_circle(pos, 13, fill)
	draw_arc(pos, 13, 0, TAU, 32, Color(0.03, 0.035, 0.045), 2)
	draw_string(font, pos + Vector2(-5, 5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)

func _draw_stick(pos: Vector2, device_id: int, axis_x: JoyAxis, axis_y: JoyAxis) -> void:
	var x := Input.get_joy_axis(device_id, axis_x)
	var y := Input.get_joy_axis(device_id, axis_y)
	draw_circle(pos, 16, Color(0.10, 0.11, 0.14))
	draw_arc(pos, 16, 0, TAU, 32, Color(0.34, 0.38, 0.46), 2)
	draw_circle(pos + Vector2(x, y) * 12.0, 5, Color(0.95, 0.97, 1.0))

func _draw_raw_state(card: Rect2, device_id: int) -> void:
	var font := ThemeDB.fallback_font
	var y := card.position.y + 175
	var x := card.position.x + 18
	var pressed := _pressed_button_names(device_id)
	var axes := _axis_summary(device_id)

	draw_string(font, Vector2(x, y), "Pressed: " + (", ".join(pressed) if not pressed.is_empty() else "none"), HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 36, 14, Color(0.85, 0.90, 0.96))
	draw_string(font, Vector2(x, y + 24), axes, HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 36, 13, Color(0.68, 0.74, 0.82))
	draw_string(font, Vector2(x, y + 48), "D-pad constants: Up/Down/Left/Right. Face constants: JOY_BUTTON_A/B/X/Y.", HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 36, 12, Color(0.54, 0.60, 0.68))

func _pressed_button_names(device_id: int) -> Array[String]:
	var result: Array[String] = []
	for i in KNOWN_BUTTONS.size():
		if Input.is_joy_button_pressed(device_id, i as JoyButton):
			result.append("%s(%d)" % [KNOWN_BUTTONS[i], i])

	# Also scan a little beyond Godot's named constants for unusual controllers.
	for i in range(KNOWN_BUTTONS.size(), 32):
		if Input.is_joy_button_pressed(device_id, i as JoyButton):
			result.append("Button %d" % i)
	return result

func _axis_summary(device_id: int) -> String:
	var parts: Array[String] = []
	for i in KNOWN_AXES.size():
		parts.append("%s %.2f" % [KNOWN_AXES[i], Input.get_joy_axis(device_id, i as JoyAxis)])
	return "Axes: " + "   ".join(parts)
