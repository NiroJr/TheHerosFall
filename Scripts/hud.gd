extends CanvasLayer

@onready var pause_menu: Control = $PauseMenu
@onready var death_screen: Control = $GameOver

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pause_menu.visible = false
	death_screen.visible = false
	GameManager.game_paused.connect(_on_game_paused)
	GameManager.player_died.connect(_on_player_died)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("Controller_accept"):
		var focused := get_viewport().gui_get_focus_owner()
		if focused is BaseButton and not focused.disabled:
			focused.emit_signal("pressed")
			get_viewport().set_input_as_handled()

func _on_game_paused(paused: bool) -> void:
	pause_menu.visible = paused

func _on_player_died() -> void:
	pause_menu.visible = false
	death_screen.visible = true
