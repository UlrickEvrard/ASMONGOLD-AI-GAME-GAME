extends CenterContainer

@onready var status: Label = %Status


func _ready() -> void:
    %CreateRoom.pressed.connect(_on_create_room_pressed)
    %JoinRoom.pressed.connect(_on_join_room_pressed)
    %SoloTest.pressed.connect(_on_solo_test_pressed)
    %CreateRoom.grab_focus()


func _on_create_room_pressed() -> void:
    status.text = "Room creation is coming soon."


func _on_join_room_pressed() -> void:
    status.text = "Three-word room codes are coming soon."


func _on_solo_test_pressed() -> void:
    var error := get_tree().change_scene_to_file("res://gameplay/solo_room/solo_room.tscn")
    if error != OK:
        status.text = "Could not open the local test room."
