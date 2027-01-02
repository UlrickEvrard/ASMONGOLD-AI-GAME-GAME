extends SceneTree

var failures := 0


func _initialize() -> void:
    run.call_deferred()


func check(condition: bool, label: String) -> void:
    if condition:
        print("PASS ", label)
    else:
        push_error(label)
        failures += 1


func send(event: InputEvent) -> void:
    Input.parse_input_event(event)
    Input.flush_buffered_events()


func key(code: Key, down: bool) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.physical_keycode = code
    event.pressed = down
    send(event)


func tap(code: Key) -> void:
    key(code, true)
    key(code, false)


func mouse(button: MouseButton, down: bool) -> void:
    var event := InputEventMouseButton.new()
    event.button_index = button
    event.pressed = down
    event.position = root.get_visible_rect().get_center()
    send(event)


func click() -> void:
    mouse(MOUSE_BUTTON_LEFT, true)
    mouse(MOUSE_BUTTON_LEFT, false)


func look(x: float, y: float) -> void:
    var event := InputEventMouseMotion.new()
    event.screen_relative = Vector2(x, y)
    send(event)


func ticks(count: int) -> void:
    for i in count:
        await physics_frame


func finish() -> void:
    # Fixed physics frames can outrun the real-time audio mixer in headless mode.
    # Let the mixer retire stopped voices before tearing down the audio server.
    var deadline := Time.get_ticks_msec() + 200
    while Time.get_ticks_msec() < deadline:
        OS.delay_msec(8)
        await process_frame
    quit(1 if failures else 0)


func run() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    await scene_changed
    current_scene.get_node("%SoloTest").pressed.emit()
    await scene_changed
    await ticks(60)
    var gun = current_scene.passenger
    var car = current_scene.car
    tap(KEY_B)
    var chase := root.get_camera_3d()
    var original_mouse := Input.mouse_mode
    click()
    await ticks(3)
    check(gun.rounds == 6 and not gun.active, "chase view ignores shots")
    tap(KEY_F)
    await ticks(3)
    check(root.get_camera_3d() == gun and gun.weapon.visible, "passenger view")
    mouse(MOUSE_BUTTON_RIGHT, true)
    await ticks(20)
    check(gun.fov < 50, "aim zoom")
    mouse(MOUSE_BUTTON_RIGHT, false)
    click()
    await ticks(3)
    check(gun.score == 100 and gun.rounds == 5 and gun.hit_time > 0, "bullseye and hit feedback")
    click()
    await ticks(18)
    check(gun.rounds == 5, "fire interval")
    click()
    await ticks(110)
    check(gun.score == 100 and gun.rounds == 4, "disabled target cannot score twice")
    look(12, 0)
    await ticks(3)
    click()
    await ticks(20)
    check(gun.score == 150, "respawn and outer hit")
    look(0, -900)
    await ticks(2)
    check(gun.pitch > 1 and gun.pitch < PI / 2, "mouse pitch clamp")
    for i in 3:
        click()
        await ticks(20)
    check(gun.rounds == 0 and gun.score == 150, "misses and empty cylinder")
    key(KEY_W, true)
    await ticks(65)
    tap(KEY_R)
    await ticks(5)
    click()
    await ticks(3)
    check(gun.reload_left > 0 and gun.rounds == 0 and car.speed_kmh() > 10, "reload blocks fire without resetting car")
    await ticks(80)
    check(gun.rounds == 6, "reload complete")
    click()
    await ticks(3)
    check(gun.rounds == 5 and car.speed_kmh() > 30, "shoot while driving")
    key(KEY_W, false)
    tap(KEY_F)
    await ticks(3)
    check(root.get_camera_3d() == chase and Input.mouse_mode == original_mouse, "chase view and cursor restored")
    tap(KEY_F)
    await ticks(3)
    check(gun.rounds == 5 and gun.score == 150, "switch preserves ammo and score")
    tap(KEY_ESCAPE)
    await ticks(5)
    check(current_scene.name == "MainMenu" and Input.mouse_mode == original_mouse, "escape restores menu and cursor")
    await finish()
