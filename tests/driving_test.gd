extends SceneTree

var car
var failures := 0


func _initialize() -> void:
    run.call_deferred()


func key(code: Key, down: bool) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = code
    event.keycode = code
    event.pressed = down
    Input.parse_input_event(event)
    Input.flush_buffered_events()


func wait_ticks(count: int) -> void:
    for i in count:
        await physics_frame


func check(ok: bool, label: String) -> void:
    print("PASS " if ok else "FAIL ", label)
    if not ok:
        failures += 1


func run() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    await scene_changed
    current_scene.get_node("%SoloTest").pressed.emit()
    await scene_changed
    car = current_scene.get_node("Car")
    await wait_ticks(60)
    check(absf(car.position.y - 0.706) < 0.02, "gravity and suspension settle")
    key(KEY_B, true)
    key(KEY_B, false)
    var rig = car.get_node("Vehicles").rig
    var body := rig.get_node("Exterior/Body/Coachwork") as MeshInstance3D
    var wheels: Array = rig.wheels
    check(body.mesh is ArrayMesh and wheels.size() == 4, "low-poly body and four wheels")
    for wheel in wheels:
        var bottom: float = wheel.global_position.y + wheel.get_aabb().position.y
        check(absf(bottom) < 0.02, wheel.name + " touches the ground")
    var front := wheels[1] as MeshInstance3D
    var rear := wheels[3] as MeshInstance3D
    key(KEY_W, true)
    await wait_ticks(10)
    check(front.basis.y.z < 0 and rear.basis.y.z < 0, "wheels roll forward")
    var early: float = car.speed_kmh()
    await wait_ticks(50)
    check(early > 0 and early < 3 and car.speed_kmh() > 15 and car.position.z < -1, "progressive acceleration")
    check(absf(car.rotation.x) > 0.005, "pitch under power")
    await wait_ticks(180)
    var fast: float = car.speed_kmh()
    check(fast > 80 and not current_scene.get_node("HUD/Panel/Title").text.begins_with("0 km/h"), "speed display")
    var camera := root.get_camera_3d()
    check(camera.global_position.distance_to(car.global_position) < 10 and camera.is_position_in_frustum(car.global_position), "chase camera follows car")
    key(KEY_D, true)
    await wait_ticks(15)
    var high_speed_lock := rad_to_deg(car.steering_angle)
    check(high_speed_lock > 12 and high_speed_lock < 20 and car.angular_velocity.y < -0.05, "right steer at speed")
    check(front.get_parent().basis.x.z > 0.04 and absf(rear.get_parent().basis.x.z) < 0.001, "only front wheels steer")
    var slip := absf(car.linear_velocity.dot(car.global_basis.x))
    key(KEY_SPACE, true)
    await wait_ticks(22)
    check(car.drift > 0.2 and car.drift < 0.6, "progressive handbrake")
    await wait_ticks(36)
    print("slip ", slip, " -> ", absf(car.linear_velocity.dot(car.global_basis.x)), " pitch roll ", car.rotation)
    check(car.drift > 0.99 and absf(car.linear_velocity.dot(car.global_basis.x)) > slip + 1, "lateral slide")
    key(KEY_SPACE, false)
    key(KEY_D, false)
    key(KEY_W, false)
    await wait_ticks(12)
    check(car.drift > 0.4 and car.drift < 0.9, "smooth grip recovery")
    await wait_ticks(40)
    check(car.global_basis.y.y > 0.95, "upright after drift")
    check(car.drift == 0, "grip restored")
    key(KEY_R, true)
    key(KEY_R, false)
    await wait_ticks(5)
    check(car.speed_kmh() < 0.1 and car.position.distance_to(Vector3.UP) < 0.2 and car.angular_velocity.length() < 0.1, "reset")
    key(KEY_H, true)
    await wait_ticks(5)
    var horn := car.get_node("Horn") as AudioStreamPlayer
    check(horn.playing and horn.stream.get_length() > 0, "horn playback")
    key(KEY_H, false)
    await wait_ticks(25)
    check(not horn.playing, "horn release")
    key(KEY_S, true)
    await wait_ticks(90)
    check(car.linear_velocity.z > 3, "reverse from rest")
    key(KEY_S, false)
    key(KEY_W, true)
    await wait_ticks(120)
    check(car.linear_velocity.z < -5, "forward after reverse")
    key(KEY_W, false)
    key(KEY_S, true)
    var before: float = car.speed_kmh()
    await wait_ticks(20)
    check(car.speed_kmh() < before and car.linear_velocity.z < 0, "braking before reverse")
    await wait_ticks(110)
    check(car.linear_velocity.z > 1, "reverse after braking")
    key(KEY_S, false)
    key(KEY_A, true)
    await wait_ticks(20)
    check(car.steering_angle < -deg_to_rad(20) and car.angular_velocity.y < 0, "left steer in reverse")
    key(KEY_A, false)
    key(KEY_R, true)
    key(KEY_R, false)
    await wait_ticks(45)
    key(KEY_W, true)
    await wait_ticks(730)
    print("top ", car.speed_kmh(), " ", car.position)
    check(absf(car.speed_kmh() - car.maximum_speed_kmh) < 5, "cruising speed near limit")
    await wait_ticks(300)
    print("wall ", car.speed_kmh(), " ", car.position)
    check(car.position.z > -599 and car.position.z < -590 and car.speed_kmh() < 1, "perimeter collision")
    key(KEY_W, false)
    key(KEY_ESCAPE, true)
    key(KEY_ESCAPE, false)
    await wait_ticks(5)
    check(current_scene.name == "MainMenu", "Escape to menu")
    quit(1 if failures else 0)
