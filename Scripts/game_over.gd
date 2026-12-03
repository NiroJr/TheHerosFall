extends Control

@export_file("*.tscn") var first_level: String = "res://Scenes/title_screen.tscn"
@onready var quit_button: BaseButton = $Panel/VBoxContainer/Quit

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	GameManager.player_died.connect(_on_player_died)
	quit_button.pressed.connect(_on_quit_pressed)

func _on_player_died() -> void:
	show()
	quit_button.grab_focus()

func _on_quit_pressed() -> void:
	GameManager.change_level(first_level)
