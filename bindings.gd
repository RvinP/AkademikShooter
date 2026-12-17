extends RefCounted

static func escape(event: InputEventKey) -> bool:
	return event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE or event.key_label == KEY_ESCAPE or event.unicode == 27

static func label(key: Key) -> String:
	if DisplayServer.get_name() != "headless":
		key = DisplayServer.keyboard_get_label_from_physical(key)
	return OS.get_keycode_string(key)

static func movement() -> String:
	return label(KEY_W) + label(KEY_A) + label(KEY_S) + label(KEY_D)
