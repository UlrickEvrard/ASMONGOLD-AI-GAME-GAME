extends SceneTree

const CAR := preload("res://gameplay/vehicle/car.tscn")


func _initialize() -> void:
    run.call_deferred()


func run() -> void:
    var floor_body := StaticBody3D.new()
    var collider := CollisionShape3D.new()
    collider.shape = WorldBoundaryShape3D.new()
    floor_body.add_child(collider)
    root.add_child(floor_body)
    var cars := []
    for i in 7:
        var car := CAR.instantiate()
        car.position = Vector3(i * 300, 1, 0)
        root.add_child(car)
        cars.append(car)
    for i in 50:
        await physics_frame
    # Begin a left bend before applying the handbrake on the sixth car.
    cars[5].linear_velocity = Vector3(0, 0, -40)
    cars[5].set_controls(0, -1, false, false)
    for i in 45:
        await physics_frame
    cars[5].set_controls(0, -1, true, false)
    for i in 3:
        cars[i].linear_velocity = Vector3(0, 0, -40)
        cars[i].set_controls(0, 0 if i == 2 else 1, i != 0, false)
    cars[3].linear_velocity = Vector3(0, 0, -25)
    cars[3].set_controls(0, -1, true, false)
    cars[4].linear_velocity = Vector3(0, 0, -40)
    cars[4].set_controls(1, 1, true, false)
    # Start a left donut from rest. Car 4 enters a right donut from a fast turn.
    cars[6].set_controls(1, -1, true, false)
    var peak_yaw := [0.0, 0.0]
    var last_slip := [0.0, 0.0]
    var samples := [144.0]
    var last_speed := 144.0
    # Compare actual travel direction, not just body yaw, after two seconds.
    for tick in 121:
        await physics_frame
        # Test simultaneous right input and an already established left turn.
        if tick >= 30:
            for j in 2:
                var car = cars[1 if j == 0 else 5]
                var turn_sign := 1.0 if j == 0 else -1.0
                var yaw_rate := -turn_sign * rad_to_deg(car.angular_velocity.y)
                var slip := turn_sign * (-rad_to_deg(car.rotation.y) - course(car))
                peak_yaw[j] = maxf(peak_yaw[j], yaw_rate)
                if yaw_rate < peak_yaw[j] * 0.85 or slip < last_slip[j] - 0.05:
                    push_error("Yaw surge or sideslip reversal during a held turn")
                    quit(1)
                    return
                if tick == 30 or tick == 60:
                    var minimum := 3.5 if tick == 30 else 9.0
                    print("Slip at tick ", tick, " for turn ", turn_sign, ": ", slip)
                    if slip < minimum:
                        push_error("Handbrake slide did not engage quickly enough")
                        quit(1)
                        return
                last_slip[j] = slip
        var speed: float = cars[4].speed_kmh()
        if speed > last_speed + 0.01 or absf(speed - cars[1].speed_kmh()) > 0.2:
            push_error("Throttle changed handbrake deceleration")
            quit(1)
            return
        last_speed = speed
        if tick > 0 and tick % 30 == 0:
            samples.append(speed)
    print("PASS steady yaw and progressive slip in both directions: ", last_slip)
    print("Handbrake speed every 0.5 s: ", samples)
    for i in range(2, samples.size()):
        if samples[i - 1] - samples[i] <= samples[i - 2] - samples[i - 1]:
            push_error("Initial braking spike or interrupted deceleration")
            quit(1)
            return
    var normal := course(cars[0])
    var assisted := course(cars[1])
    print("Course in degrees: ", normal, " / ", assisted)
    for car in cars:
        print("Speed: ", car.speed_kmh(), " km/h, steering: ", rad_to_deg(car.steering_angle))
    var tighter: bool = assisted > normal * 1.1 and cars[1].steering_angle > cars[0].steering_angle
    var momentum: bool = samples[1] > 138 and cars[1].speed_kmh() > 105 and cars[1].global_basis.y.y > 0.95
    var braking: bool = cars[2].speed_kmh() < 90 and absf(course(cars[2])) < 1
    if not (tighter and momentum and braking):
        push_error("Handbrake cornering or straight-line braking regression")
        quit(1)
        return
    print("PASS handbrake steering, momentum and straight-line braking")
    var previous: float = cars[1].speed_kmh()
    var loss: float = samples[2] - previous
    for tick in 60:
        await physics_frame
    if previous - cars[1].speed_kmh() <= loss or cars[3].rotation.y < 0:
        push_error("Expected stronger braking in the third second and leftward rotation")
        quit(1)
        return
    for tick in 180:
        await physics_frame
    if cars[2].speed_kmh() > 1 or cars[2].global_basis.z.z < 0.99:
        push_error("Straight braking failed to stop without turning")
        quit(1)
        return
    for i in [1, 3]:
        var car = cars[i]
        print("Final yaw: ", rad_to_deg(car.rotation.y), " speed: ", car.speed_kmh())
        if car.global_basis.z.z > -0.95 or car.global_basis.y.y < 0.95 or car.speed_kmh() > 1:
            push_error("Expected an upright stop facing the opposite direction")
            quit(1)
            return
        car.set_controls(1, 0, false, false)
    for tick in 90:
        await physics_frame
    for i in [1, 3]:
        if cars[i].linear_velocity.z < 5:
            push_error("Could not drive away after the handbrake turn")
            quit(1)
            return
    print("PASS progressive braking, straight stop, left and right U-turns and restart")
    await check_donuts([cars[4], cars[6]])


func check_donuts(cars: Array) -> void:
    var rotation := [0.0, 0.0]
    var last_heading := [cars[0].rotation.y, cars[1].rotation.y]
    var origins := [cars[0].position, cars[1].position]
    var span := [0.0, 0.0]
    for tick in 480:
        await physics_frame
        for i in 2:
            var car = cars[i]
            var direction := -1.0 if i == 0 else 1.0
            rotation[i] += direction * angle_difference(last_heading[i], car.rotation.y)
            last_heading[i] = car.rotation.y
            span[i] = maxf(span[i], car.position.distance_to(origins[i]))
            var slip := direction * wrapf(rad_to_deg(car.rotation.y) + course(car), -180, 180)
            if car.global_basis.y.y < 0.9 or slip < 20 or slip > 65:
                push_error("Lost stable sideslip during donut")
                quit(1)
                return
    for i in 2:
        print("Donut turns: ", rotation[i] / TAU, " span: ", span[i])
        if rotation[i] < 2 * TAU or span[i] < 3 or span[i] > 12:
            push_error("Expected at least two tight circles with real displacement")
            quit(1)
            return
        cars[i].set_controls(1, 0, false, false)
    for tick in 120:
        await physics_frame
    for car in cars:
        if absf(car.angular_velocity.y) > 0.1 or car.speed_kmh() < 40 or car.global_basis.y.y < 0.95:
            push_error("Car failed to straighten and accelerate out of the donut")
            quit(1)
            return
    print("PASS sustained donuts in both directions and clean exit")
    quit()


func course(car: RigidBody3D) -> float:
    return rad_to_deg(atan2(car.linear_velocity.x, -car.linear_velocity.z))
