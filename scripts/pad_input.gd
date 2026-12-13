extends RefCounted

const DEADZONE := 0.25
## SDL reports trigger axes as 0..1, unlike sticks which are -1..1.
const TRIGGER_THRESHOLD := 0.2


## Direction vector from keyboard actions plus a gamepad's left stick and D-pad.
## `device` < 0 means keyboard only.
static func move(device: int, left: String, right: String, up: String, down: String) -> Vector2:
	var value := Input.get_vector(left, right, up, down)
	if device < 0:
		return value

	var stick := Vector2(
		Input.get_joy_axis(device, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(device, JOY_AXIS_LEFT_Y)
	)
	if stick.length() > DEADZONE:
		value += stick

	value.x += _button_axis(device, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT)
	value.y += _button_axis(device, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN)
	return value.limit_length(1.0)


## Single axis from keyboard actions plus one gamepad stick axis and optional
## D-pad buttons.
static func axis(device: int, negative: String, positive: String, stick_axis: int, dpad_negative := -1, dpad_positive := -1) -> float:
	var value := Input.get_axis(negative, positive)
	if device < 0:
		return value

	var stick := Input.get_joy_axis(device, stick_axis)
	if absf(stick) > DEADZONE:
		value += stick
	value += _button_axis(device, dpad_negative, dpad_positive)
	return clampf(value, -1.0, 1.0)


## True while the keyboard action, one of the buttons, or the trigger is held.
static func down(device: int, action: String, buttons: Array = [], trigger_axis := -1) -> bool:
	if Input.is_action_pressed(action):
		return true
	if device < 0:
		return false
	for button in buttons:
		if Input.is_joy_button_pressed(device, button):
			return true
	return trigger_axis >= 0 and Input.get_joy_axis(device, trigger_axis) > TRIGGER_THRESHOLD


static func _button_axis(device: int, negative: int, positive: int) -> float:
	var value := 0.0
	if negative >= 0 and Input.is_joy_button_pressed(device, negative):
		value -= 1.0
	if positive >= 0 and Input.is_joy_button_pressed(device, positive):
		value += 1.0
	return value
