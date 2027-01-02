extends SceneTree

var failures := 0


func _initialize() -> void:
    run.call_deferred()


func check(ok: bool, label: String) -> void:
    if ok:
        print("PASS ", label)
    else:
        failures += 1
        push_error(label)


func tap(code: Key) -> void:
    var key := InputEventKey.new()
    key.physical_keycode = code
    key.pressed = true
    root.push_input(key)
    key.pressed = false
    root.push_input(key)


func check_colors(rig: Node3D) -> void:
    var colored := true
    var surfaces := 0
    for part in rig.find_children("*", "MeshInstance3D", true, false):
        for i in part.mesh.get_surface_count():
            surfaces += 1
            var material := part.get_active_material(i) as ShaderMaterial
            var has_color: bool = (part.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR) != 0
            if not has_color or not material or not material.shader:
                colored = false
                print("Missing explicit vertex colors on ", part.name, " surface ", i)
    check(colored and surfaces > 0, "72 uses explicit vertex colors on all %d surfaces" % surfaces)


func run() -> void:
    change_scene_to_file("res://gameplay/solo_room/solo_room.tscn")
    await scene_changed
    for tick in 60:
        await physics_frame
    var mount = current_scene.vehicles
    var gun = current_scene.passenger
    var car = current_scene.car
    check_colors(mount.rig)
    check(mount.rig.display_name == "72" and mount.rig.seats.size() == 4, "72 and four anchors")
    check(mount.seat_of(1) == 0 and not mount.take_seat(2, 0), "driver is reserved")
    for slot in range(1, 4):
        check(mount.take_seat(slot + 1, slot), "reserve passenger %d" % slot)
    check(not mount.take_seat(5, 4) and not mount.take_seat(5, 3), "no fifth seat")
    check(not mount.take_seat(1, 2) and mount.seat_of(1) == 0, "failed move preserves seat")
    for player in range(2, 5):
        mount.leave(player)
    tap(KEY_B)
    for slot in 4:
        tap(KEY_C)
        check(gun.active and gun.seat == slot and gun.armed == (slot != 0)
                and gun.global_position.is_equal_approx(mount.rig.views[slot].global_position)
                and gun.seat_side == (-1.0 if slot % 2 == 0 else 1.0), "camera and side %d" % slot)
    gun.award_points(75)
    gun.equip(1)
    var state = gun.state
    var effects = car.driver_effects
    tap(KEY_V)
    await physics_frame
    await physics_frame
    check(mount.rig.display_name == "Coupe" and mount.get_child_count() == 1, "swap to coupe")
    check(gun.seat == 3 and gun.state == state and gun.score == 75
            and car.driver_effects == effects, "preserve seat, weapon, score and effects")
    check(is_equal_approx(car.get_node("Hull").shape.size.z, 4.4), "coupe collision size")
    var wall := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    shape.shape = BoxShape3D.new()
    shape.shape.size = Vector3(1, 1, 0.1)
    wall.add_child(shape)
    current_scene.add_child(wall)
    wall.global_position = car.to_global(Vector3(0, 0, -2.5))
    await physics_frame
    check(not mount.switch_to(0) and mount.index == 1, "larger car blocked by wall")
    wall.free()
    await physics_frame
    tap(KEY_V)
    await physics_frame
    await physics_frame
    check(mount.index == 0 and mount.interior and car.get_node("Hull").shape.size.z > 5.3,
            "restore 72 in cockpit")
    tap(KEY_B)
    check(not gun.active and gun.seat == 0 and not mount.interior, "return to driver chase")
    car.linear_velocity = Vector3.FORWARD * 10
    check(not mount.switch_to(1) and not mount.switch_to(-1), "reject moving and invalid swaps")
    quit(1 if failures else 0)
