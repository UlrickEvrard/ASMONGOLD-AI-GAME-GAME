extends Node3D

const MENU_PATH := "res://ui/main_menu/main_menu.tscn"


func _ready() -> void:
    %BackToMenu.pressed.connect(_return_to_menu)
    %BackToMenu.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        _return_to_menu()


func _return_to_menu() -> void:
    var error := get_tree().change_scene_to_file(MENU_PATH)
    if error != OK:
        push_error("Could not return to the main menu.")
