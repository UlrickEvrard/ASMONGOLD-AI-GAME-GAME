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


func aim_at(gun, target: Node3D) -> void:
    var point := target.global_position + Vector3.UP * 0.65
    var offset: Vector3 = gun.car.global_basis.inverse() * (point - gun.global_position)
    var yaw := atan2(-offset.x, -offset.z)
    var pitch := atan2(offset.y, Vector2(offset.x, offset.z).length())
    look((gun.yaw - yaw) / gun.sensitivity, (gun.pitch - pitch) / gun.sensitivity)


func test_moving_cars(gun, car) -> void:
    var left = current_scene.get_node("LeftTargetCar")
    var right = current_scene.get_node("RightTargetCar")
    await process_frame
    var start: Vector3 = left.global_position
    var initial_gap: float = (start - car.global_position).slide(Vector3.UP).length()
    key(KEY_W, true)
    await ticks(25)
    for target in [left, right]:
        var points: int = gun.score
        aim_at(gun, target)
        click()
        await ticks(3)
        check(gun.score == points + 50 and gun.hit_time > 0 and target.flash > 0
                and car.speed_kmh() > 30, "moving shot on " + target.name)
        await ticks(18)
        check(target.flash == 0, "hit flash clears on " + target.name)
    check(start.distance_to(left.global_position) > 10, "targets travel with player")
    var in_range := true
    var variation := 0.0
    var before: Vector3 = left.global_basis.z
    var before_turn: int = gun.score
    key(KEY_D, true)
    for i in 100:
        # Sample after the targets have followed the latest physics step.
        await process_frame
        if i == 50:
            aim_at(gun, left)
            click()
        for target in [left, right]:
            var delta_pos: Vector3 = target.global_position - car.global_position
            var gap := delta_pos.slide(Vector3.UP).length()
            in_range = in_range and absf(gap - 15.0) <= 1.501
            if target == left:
                variation = maxf(variation, absf(gap - initial_gap))
    key(KEY_D, false)
    key(KEY_W, false)
    check(gun.score == before_turn + 50, "moving hit while cornering")
    check(in_range and variation > 0.5, "range varies within 15 +/- 1.5 m through a turn")
    check(before.dot(left.global_basis.z) < 0.9 and left.global_basis.z.dot(car.global_basis.z) > 0.8
            and right.global_basis.z.dot(car.global_basis.z) > 0.8, "both cars copy the turn")
    tap(KEY_F)
    tap(KEY_R)
    await ticks(45)
    check(left.global_position.x < 0 and right.global_position.x > 0
            and absf(left.global_position.length() - 15) < 0.01
            and absf(right.global_position.length() - 15) < 0.01, "reset restores both flanks")
    var parked: Vector3 = right.global_position
    await ticks(30)
    check(parked.distance_to(right.global_position) < 0.01, "targets stay still when parked")
    key(KEY_S, true)
    await ticks(90)
    key(KEY_S, false)
    check(car.global_position.z > 2 and right.global_position.z > parked.z + 1,
            "targets back up with player")
    tap(KEY_F)


func run() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    await scene_changed
    current_scene.get_node("%SoloTest").pressed.emit()
    await scene_changed
    await ticks(60)
    var gun = current_scene.passenger
    var car = current_scene.car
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
    await test_moving_cars(gun, car)
    tap(KEY_ESCAPE)
    await ticks(5)
    check(current_scene.name == "MainMenu" and Input.mouse_mode == original_mouse, "escape restores menu and cursor")
    # Allow the audio mixer to release queued playback buffers before shutdown.
    await ticks(35)
    quit(1 if failures else 0)
