extends Control

@onready var resume_button: BaseButton = $Panel/Resume
@onready var quit_button: BaseButton = $Panel/Quit

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	GameManager.game_paused.connect(_on_game_paused)
	resume_button.pressed.connect(_on_resume_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

func _on_game_paused(paused: bool) -> void:
	visible = paused and not GameManager.is_game_over
	if visible and resume_button:
		resume_button.grab_focus()

func _on_resume_pressed() -> void:
	GameManager.set_paused(false)

func _on_quit_pressed() -> void:
	GameManager.quit_game()
