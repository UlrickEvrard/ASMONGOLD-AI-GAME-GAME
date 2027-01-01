extends SceneTree


func _initialize() -> void:
    run_test.call_deferred()


func run_test() -> void:
    var scene_path: String = ProjectSettings.get_setting("application/run/main_scene")
    if change_scene_to_file(scene_path) != OK:
        fail("Could not load the startup scene.")
        return
    await scene_changed
    await process_frame
    var status := current_scene.get_node_or_null("%Status") as Label
    if not status:
        fail("Status label missing.")
        return
    var previous := status.text
    for caption in ["Create Room", "Join Room"]:
        var button := current_scene.get_node_or_null("%" + caption.replace(" ", "")) as Button
        if not button or button.text != caption or button.disabled or not button.is_visible_in_tree():
            fail("Missing or unavailable button: " + caption)
            return
        if not root.get_visible_rect().encloses(button.get_global_rect()):
            fail("Button outside the viewport: " + caption)
            return
        button.pressed.emit()
        if status.text.is_empty() or status.text == previous:
            fail("No placeholder response for " + caption)
            return
        previous = status.text
    var solo := current_scene.get_node_or_null("%SoloRoom") as Button
    if not solo or solo.text != "Solo Room" or not solo.is_visible_in_tree() or solo.disabled:
        fail("Solo Room is not available in the debug build.")
        return
    if not root.get_visible_rect().encloses(solo.get_global_rect()):
        fail("Solo Room is outside the viewport.")
        return
    solo.pressed.emit()
    await scene_changed
    await process_frame
    if current_scene.scene_file_path != "res://gameplay/solo_room/solo_room.tscn":
        fail("Solo Room did not open the local test scene.")
        return
    if not current_scene.get_viewport().get_camera_3d():
        fail("Solo Room has no active camera.")
        return
    if not current_scene.multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
        fail("Solo Room unexpectedly created a multiplayer peer.")
        return
    var back := current_scene.get_node_or_null("%BackToMenu") as Button
    if not back or not back.is_visible_in_tree():
        fail("Missing Solo Room return button.")
        return
    back.pressed.emit()
    await scene_changed
    await process_frame
    if current_scene.scene_file_path != scene_path:
        fail("Failed to return to the main menu.")
        return
    current_scene.get_node("%SoloRoom").pressed.emit()
    await scene_changed
    await process_frame
    var escape := InputEventAction.new()
    escape.action = "ui_cancel"
    escape.pressed = true
    current_scene._unhandled_input(escape)
    await scene_changed
    if current_scene.scene_file_path != scene_path:
        fail("Escape did not return to the menu.")
        return
    print("PASS: startup, placeholder buttons, offline Solo Room, reentry and both return paths")
    quit(0)


func fail(message: String) -> void:
    push_error(message)
    quit(1)
