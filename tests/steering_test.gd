extends SceneTree

const CAR := preload("res://gameplay/vehicle/car.tscn")
const ENTRY_SPEEDS := [10.0, 20.0, 30.0, 40.0]
# Minimum travel-direction change after one second at 36, 72, 108 and 144 km/h.
const NORMAL := [80.0, 50.0, 40.0, 35.0]
const SLIDE := [96.0, 70.0, 55.0, 46.0]


func _initialize() -> void:
    run.call_deferred()


func course(car: RigidBody3D) -> float:
    return rad_to_deg(atan2(car.linear_velocity.x, -car.linear_velocity.z))


func run() -> void:
    var floor_body := StaticBody3D.new()
    var collider := CollisionShape3D.new()
    collider.shape = WorldBoundaryShape3D.new()
    floor_body.add_child(collider)
    root.add_child(floor_body)
    var cars := []
    for i in 16:
        var car := CAR.instantiate()
        car.position = Vector3(i * 150, 1, 0)
        root.add_child(car)
        cars.append(car)
    for tick in 50:
        await physics_frame
    for i in cars.size():
        cars[i].linear_velocity = Vector3(0, 0, -ENTRY_SPEEDS[i % 4])
        cars[i].set_controls(float(i >= 8), 1, i % 8 >= 4, false)
    var courses := []
    for tick in 121:
        await physics_frame
        for i in cars.size():
            var car = cars[i]
            if car.global_basis.y.y < 0.9:
                push_error("Unstable roll in steering case %d" % i)
                quit(1)
                return
            if tick == 60:
                var minimum := SLIDE if i % 8 >= 4 else NORMAL
                if course(car) < minimum[i % 4]:
                    push_error("Insufficient turn in case %d: %.1f degrees" % [i, course(car)])
                    quit(1)
                    return
                if i % 8 >= 4 and course(car) < courses[i - 4] * 1.15:
                    push_error("Slide did not tighten the turn in case %d" % i)
                    quit(1)
                    return
                courses.append(course(car))
                car.set_controls(float(i >= 8), -1, false, false)
            if tick == 120 and (course(car) > courses[i] - 5.0 or car.angular_velocity.y <= 0):
                push_error("Countersteer did not reverse the turn in case %d" % i)
                quit(1)
                return
    print("PASS 16 turns and direction changes, courses in degrees: ", courses)
    quit()
