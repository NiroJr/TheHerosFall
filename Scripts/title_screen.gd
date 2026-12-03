extends Control

@export_file("*.tscn") var first_level: String = "res://Scenes/Levels/tutorial.tscn"
@onready var start_button: BaseButton = $Container/VBoxContainer/Play
@onready var quit_button: BaseButton = $Container/VBoxContainer/Quit

func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	start_button.grab_focus()
	start_button.pressed.connect(_on_play_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("Controller_accept"):
		var vp := get_viewport()
		var focused := vp.gui_get_focus_owner()
		if focused is BaseButton and not focused.disabled:
			vp.set_input_as_handled()
			focused.emit_signal("pressed")

func _on_play_pressed() -> void:
	GameManager.start_new_game(first_level)

func _on_quit_pressed() -> void:
	GameManager.quit_game()
