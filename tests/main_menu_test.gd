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
    print("PASS: startup scene, both buttons and placeholder responses")
    quit(0)


func fail(message: String) -> void:
    push_error(message)
    quit(1)
