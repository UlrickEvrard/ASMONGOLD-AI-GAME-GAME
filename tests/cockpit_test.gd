extends SceneTree

var failures := 0


func _initialize() -> void:
    run.call_deferred()


func check(ok: bool, label: String) -> void:
    print("PASS " if ok else "FAIL ", label)
    if not ok:
        failures += 1


func key(code: Key, pressed: bool) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = code
    event.pressed = pressed
    Input.parse_input_event(event)
    Input.flush_buffered_events()


func tap(code: Key) -> void:
    key(code, true)
    key(code, false)


func run() -> void:
    change_scene_to_file("res://gameplay/solo_room/solo_room.tscn")
    await scene_changed
    for tick in 45:
        await physics_frame
    var car = current_scene.car
    var rig = current_scene.vehicles.rig
    var camera = current_scene.passenger
    var gauges = rig.gauges
    var needle := rig.get_node("Interior/Instruments/Needle_RPM") as Node3D
    var selector := rig.get_node("Interior/Controls/Selector") as Node3D
    var hud := current_scene.get_node("HUD/Panel/Title") as Label
    check(root.get_camera_3d() == camera and not camera.armed and camera.seat == 0
            and camera.global_position.is_equal_approx(rig.views[0].global_position),
            "Solo Test starts at the driver's eyes")
    for point in ["Needle_Speed", "Needle_RPM", "SteeringWheel"]:
        check(camera.is_position_in_frustum(rig.find_child(point, true, false).global_position),
                "driver sees " + point)
    check(camera.is_position_in_frustum(car.to_global(Vector3(0, 0, -50))), "road in frame")
    check(gauges.gear == 1 and is_equal_approx(gauges.rpm, 800.0)
            and "D1" in hud.text and "800 RPM" in hud.text, "idle in drive")
    tap(KEY_F)
    check(camera.armed and camera.seat == 1, "front passenger shortcut")
    tap(KEY_F)
    check(not camera.armed and camera.active and camera.seat == 0, "back to cockpit")
    key(KEY_W, true)
    var shifts: Array[int] = []
    var drops := 0
    var last_rpm: float = gauges.rpm
    var shift_rpm := 0.0
    var last_gear := 1
    for tick in 500:
        await physics_frame
        if gauges.gear != last_gear:
            shifts.append(gauges.gear)
            shift_rpm = last_rpm
            last_gear = gauges.gear
        if shift_rpm - gauges.rpm > 800:
            drops += 1
            shift_rpm = 0.0
        last_rpm = gauges.rpm
    check(shifts == [2, 3] and drops == 2, "both upshifts produce a visible RPM drop")
    check(gauges.rpm > 3500 and "D3" in hud.text and
            is_equal_approx(needle.rotation_degrees.z, 264.0 * (0.5 - gauges.rpm / 8000.0)),
            "tachometer tracks third gear")
    key(KEY_W, false)
    key(KEY_S, true)
    shifts.clear()
    for tick in 320:
        await physics_frame
        if gauges.gear != last_gear:
            shifts.append(gauges.gear)
            last_gear = gauges.gear
    check(shifts == [2, 1, -1], "braking downshifts to first before reverse")
    check(" R " in hud.text and gauges.rpm > 1000 and is_equal_approx(selector.rotation_degrees.x, -15.0),
            "reverse indicator, selector and rising revs")
    key(KEY_S, false)
    tap(KEY_R)
    for tick in 75:
        await physics_frame
    check(car.speed_kmh() < 0.1 and gauges.gear == 1 and absf(gauges.rpm - 800) < 1
            and camera.active and is_equal_approx(selector.rotation_degrees.x, 5.0),
            "driver reset returns to idle and keeps cockpit")
    quit(1 if failures else 0)
