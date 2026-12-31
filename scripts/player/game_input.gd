extends Node
## Registers the default key bindings at startup.

const KEYS := {
	"move_forward": KEY_W,
	"move_back": KEY_S,
	"move_left": KEY_A,
	"move_right": KEY_D,
	"jump": KEY_SPACE,
	"sprint": KEY_SHIFT,
	"slide": KEY_CTRL,
	"scoreboard": KEY_TAB,
	"ability_c": KEY_C,
	"ability_q": KEY_Q,
	"ability_e": KEY_E,
	"ability_x": KEY_X,
	"parry": KEY_F,
	"inspect": KEY_V,
	"show_help": KEY_H,
	"toggle_dev_mode": KEY_F1,
	"free_camera": KEY_F2,
	"freeze_bots": KEY_F3,
	"remove_bots": KEY_F4,
	"admin_page": KEY_F5,
	"toggle_feel": KEY_F6,
	"start_match": KEY_ENTER,
	"swap_character": KEY_B,
	"release_mouse": KEY_ESCAPE,
}


func _enter_tree() -> void:
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var event := InputEventKey.new()
		event.physical_keycode = KEYS[action]
		InputMap.action_add_event(action, event)
