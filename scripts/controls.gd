extends Node
## Автозагрузка «Controls»: регистрирует управление в коде (клавиатура + мышь).

func _ready() -> void:
	_add_keys("move_left", [KEY_A, KEY_LEFT])
	_add_keys("move_right", [KEY_D, KEY_RIGHT])
	_add_keys("move_up", [KEY_W, KEY_UP])
	_add_keys("move_down", [KEY_S, KEY_DOWN])
	_add_keys("jump", [KEY_SPACE, KEY_K, KEY_Z])
	_add_keys("shoot", [KEY_J, KEY_X])
	_add_keys("dash", [KEY_SHIFT, KEY_L])
	_add_keys("aim_lock", [KEY_C, KEY_I])
	_add_keys("restart", [KEY_R])
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("shoot", mouse)


func _ensure(action: StringName) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)


func _add_keys(action: StringName, keys: Array) -> void:
	_ensure(action)
	for k: int in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k as Key
		InputMap.action_add_event(action, ev)
