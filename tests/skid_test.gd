extends SceneTree

const CAR := preload("res://gameplay/vehicle/car.tscn")
var failed := false


func _initialize() -> void:
    run.call_deferred()


func check(ok: bool, label: String) -> void:
    if ok:
        print("PASS ", label)
    else:
        failed = true
        push_error(label)


func run() -> void:
    var floor_body := StaticBody3D.new()
    var collider := CollisionShape3D.new()
    collider.shape = WorldBoundaryShape3D.new()
    floor_body.add_child(collider)
    root.add_child(floor_body)
    var car := CAR.instantiate() as RigidBody3D
    car.position = Vector3.UP
    root.add_child(car)
    var fx := car.get_node("SkidEffects") as Node3D
    for tick in 50:
        await physics_frame
    car.linear_velocity = Vector3(0, 0, -40)
    for tick in 30:
        await physics_frame
    check(fx.tracks.visible_instance_count == 0, "straight driving leaves no marks")
    car.set_controls(0, 1, true, false)
    var peak := 0.0
    for tick in 120:
        await physics_frame
        peak = maxf(peak, absf(rad_to_deg(car.rotation.z)))
    print("Peak roll: ", peak)
    check(peak > 0.5 and peak < 3, "controlled body roll")
    check(fx.tracks.visible_instance_count > 60, "continuous rubber marks")
    for i in 2:
        check(fx.smoke[i].emitting and fx.smoke[i].position.distance_to(car.rear_points[i]) < 1.0,
                "smoke on rear contact %d" % i)
    var first: Transform3D = fx.tracks.get_instance_transform(0)
    car.set_controls(0, 0, false, false)
    for tick in 20:
        await physics_frame
    check(absf(rad_to_deg(car.rotation.z)) < 0.5, "returns to level within one third second")
    for tick in 115:
        await physics_frame
    check(not fx.smoke[0].emitting and not fx.smoke[1].emitting, "smoke stops when grip returns")
    check(fx.global_transform == Transform3D.IDENTITY and fx.tracks.get_instance_transform(0) == first,
            "old marks stay in world space")
    var count: int = fx.tracks.visible_instance_count
    car.request_reset()
    for tick in 50:
        await physics_frame
    check(fx.tracks.visible_instance_count == count, "no reset streak")
    car.set_controls(1, -1, true, false)
    for tick in 180:
        await physics_frame
    check(fx.smoke[0].emitting and fx.smoke[1].emitting, "donuts generate smoke")
    floor_body.queue_free()
    for tick in 6:
        await physics_frame
    check(not fx.smoke[0].emitting and not fx.smoke[1].emitting, "no smoke in the air")
    quit(1 if failed else 0)
