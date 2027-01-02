extends RigidBody3D

const Powerups := preload("res://gameplay/powerups/powerups.gd")
var driver_effects: Powerups

# Distances in metres, forces in newtons. Local -Z is forward.
const CONTACTS := [
    Vector3(-0.83, 0, -1.45), Vector3(0.83, 0, -1.45),
    Vector3(-0.83, 0, 1.45), Vector3(0.83, 0, 1.45)
]
const REST_LENGTH := 0.79
const SPRING := 35000.0
const DAMPER := 3500.0

@export_group("Body roll")
@export_range(0, 1, 0.05) var roll_control := 0.45
@export_range(0, 1, 0.05) var release_control := 0.95

@export_group("Drive")
@export_range(1, 15, 0.1) var acceleration := 7.5
@export_range(30, 300, 1) var maximum_speed_kmh := 170.0
@export_range(5, 65, 1) var reverse_speed_kmh := 35.0
@export_range(1, 20, 0.1) var braking := 12.0
@export_range(0.1, 1, 0.01) var pedal_ramp_seconds := 0.32
@export_group("Steering")
@export_range(5, 45, 1) var steering_degrees := 44.0
@export_range(1, 30, 0.5) var fast_steering_degrees := 14.0
@export_range(1, 15, 0.1) var steering_response := 10.0
@export_range(0, 20, 0.1) var corner_assist := 9.0
@export_range(0, 30, 0.5) var fast_corner_assist := 17.0
@export_range(0, 20, 0.5) var drift_assist := 11.0
@export_group("Grip and drift")
@export_range(0.3, 2, 0.01) var lateral_grip := 1.22
@export_range(0.05, 1, 0.01) var drift_rear_grip := 0.25
@export_range(0.1, 2, 0.01) var drift_entry_seconds := 0.64
@export_range(0.1, 2, 0.01) var grip_recovery_seconds := 0.55
@export_range(0, 2, 0.05) var handbrake_deceleration := 0.15
@export_range(0, 5, 0.1) var brake_delay := 2.0
@export_range(0.1, 4, 0.1) var brake_ramp := 1.5
@export_range(0, 15, 0.5) var sustained_braking := 7.0
@export_range(0, 15, 0.5) var extra_steering_degrees := 12.0
@export_range(0.1, 10, 0.1) var angle_curve := 1.5
@export_range(0.5, 5, 0.1) var angle_ramp_seconds := 2.6
@export_range(0, 1, 0.01) var slip_damping_seconds := 0.86
@export_range(1, 2, 0.05) var corner_grip_multiplier := 1.32

@export_group("Power slides")
@export_range(0, 0.5, 0.01) var donut_grip_loss := 0.32

# Per-corner ray lengths for visual suspension, in CONTACTS order.
var suspension_lengths := PackedFloat32Array([0.706, 0.706, 0.706, 0.706])
# World-space contacts, updated once per physics step for rear tire effects.
var rear_points := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var rear_normals := PackedVector3Array([Vector3.UP, Vector3.UP])
var rear_slip := PackedFloat32Array([0.0, 0.0])
var _power_slide := 0.0
var _angle_hold := 0.0
var _previous_slip := 0.0
var _rear_grip := 1.0
var _held_seconds := 0.0
var _slide_blend := 0.0
var drift := 0.0
var steering_angle := 0.0
var pedal: float:
    get: return _pedal
var _pedal := 0.0
var _steering := 0.0
var _drive := 0.0
var _turn := 0.0
var _slide := false
var _reset := false
@onready var _spawn := global_transform


# Input source can be replaced without changing force calculations.
func set_controls(drive: float, turn: float, slide: bool, horn: bool) -> void:
    _drive = clampf(drive, -1, 1)
    _turn = clampf(turn, -1, 1)
    _slide = slide
    if horn != $Horn.playing:
        $Horn.playing = horn


func request_reset() -> void:
    _reset = true


func speed_kmh() -> float:
    return Vector2(linear_velocity.x, linear_velocity.z).length() * 3.6


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
    rear_slip.fill(0.0)
    if _reset:
        state.transform = _spawn
        state.linear_velocity = Vector3.ZERO
        state.angular_velocity = Vector3.ZERO
        _pedal = 0.0
        _steering = 0.0
        steering_angle = 0.0
        drift = 0.0
        _power_slide = 0.0
        _angle_hold = 0.0
        _previous_slip = 0.0
        _held_seconds = 0.0
        _slide_blend = 0.0
        _reset = false
        return

    var dt := state.step
    var axes := state.transform.basis
    var speed := state.linear_velocity.dot(-axes.z)
    if _drive * _pedal < 0:
        _pedal = 0.0
    _pedal = move_toward(_pedal, _drive, dt / pedal_ramp_seconds)
    _steering = move_toward(_steering, _turn, dt * steering_response)
    var turn_amount := smoothstep(0.0, 0.85, absf(_steering))
    _slide_blend = move_toward(_slide_blend, float(_slide), dt / 0.12)
    _update_steering(dt, axes, state.linear_velocity, turn_amount)
    var thrust := _longitudinal_acceleration(speed)
    _held_seconds = _held_seconds + dt if _slide else 0.0
    var pressure := smoothstep(brake_delay, brake_delay + brake_ramp, _held_seconds)
    var squeeze := lerpf(handbrake_deceleration, sustained_braking, pressure) * _slide_blend
    _power_slide = 0.0
    # Feed power back in only at low speed with throttle, handbrake and steering.
    # The tire forces sustain the circle without forcing a turn radius or heading.
    if _slide and _drive > 0.0:
        var pace := state.linear_velocity.slide(axes.y).length()
        _power_slide = turn_amount * (1.0 - smoothstep(6.0, 12.0, pace))
        thrust += _power_slide * acceleration * _pedal * (1.0 - smoothstep(4.0, 7.0, pace))
        squeeze *= 1.0 - _power_slide
    for i in CONTACTS.size():
        _apply_contact(state, i, thrust, squeeze)


func _update_steering(dt: float, axes: Basis, velocity: Vector3, turn_amount: float) -> void:
    var duration := drift_entry_seconds if _slide else grip_recovery_seconds
    drift = move_toward(drift, float(_slide) * turn_amount, dt / duration)
    var fast := smoothstep(0.0, 30.0, velocity.length())
    var lock := lerpf(steering_degrees, fast_steering_degrees, fast)
    # Reserve some steering travel for the powered donut at low speed.
    lock -= minf(lock, 7.0) * (1.0 - smoothstep(7.0, 14.0, velocity.length())) * drift
    var angle_time := angle_ramp_seconds if _slide and turn_amount > 0 else grip_recovery_seconds
    _angle_hold = move_toward(_angle_hold, float(_slide) * turn_amount, dt / angle_time)
    var angle_gain := log(1.0 + angle_curve * _angle_hold) / log(1.0 + angle_curve)
    # Countersteer through existing sideslip before asking the front tires to turn back.
    var counter := atan2(velocity.dot(axes.x) * signf(_steering), maxf(1.0, -velocity.dot(axes.z)))
    var correction := clampf(counter, 0.0, deg_to_rad(25.0)) * smoothstep(13.0, 25.0, -velocity.dot(axes.z))
    steering_angle = _steering * (deg_to_rad(lock + extra_steering_degrees * angle_gain) + correction)

    # Anticipate increasing sideslip so rear support returns before angular overshoot.
    var travel := velocity.slide(axes.y)
    var slip := absf(travel.dot(axes.x)) / maxf(travel.length(), 1.0)
    var slip_rate := (slip - _previous_slip) / dt
    _previous_slip = slip
    var predicted := slip + slip_damping_seconds * slip_rate
    var support := smoothstep(0.0, 0.42 + 0.52 * angle_gain, predicted)
    # Let the rear break away early while the front builds grip progressively.
    var rear_blend := drift * (2.0 - drift)
    _rear_grip = lerpf(1.0, lerpf(drift_rear_grip, 1.25, support), rear_blend)


func _longitudinal_acceleration(speed: float) -> float:
    var limit := (maximum_speed_kmh if _pedal >= 0 else reverse_speed_kmh) / 3.6
    var power := acceleration * (1.0 if _pedal >= 0 else 0.6)
    if _pedal > 0 and is_instance_valid(driver_effects):
        limit *= driver_effects.speed_multiplier
        power *= driver_effects.acceleration_multiplier
    var drive := _pedal * power * clampf((limit - absf(speed)) / (limit * 0.25), 0, 1)
    # Separate foot braking from the low-speed throttle assist.
    if speed * _pedal < 0 and (not _slide or _pedal < 0):
        drive = _pedal * braking
    elif _slide:
        drive = 0.0
    else:
        drive *= 1.0 - _slide_blend
    var resistance := 0.45
    return drive - clampf(speed * 4.0, -resistance, resistance)


func _apply_contact(state: PhysicsDirectBodyState3D, index: int, thrust: float, squeeze: float) -> void:
    var point: Vector3 = CONTACTS[index]
    var axes := state.transform.basis
    var start := state.transform * point
    var query := PhysicsRayQueryParameters3D.create(start, start - axes.y * REST_LENGTH, 1, [get_rid()])
    var hit := state.get_space_state().intersect_ray(query)
    if hit.is_empty():
        suspension_lengths[index] = REST_LENGTH
        return

    var normal: Vector3 = hit.normal
    var offset: Vector3 = hit.position - state.transform.origin
    var velocity := state.linear_velocity + state.angular_velocity.cross(offset - state.center_of_mass)
    var distance := start.distance_to(hit.position)
    suspension_lengths[index] = distance
    var compression := REST_LENGTH - distance
    var load := maxf(0, compression * SPRING - velocity.dot(normal) * DAMPER)
    var front := point.z < 0
    var forward := -axes.z
    if front:
        forward = forward.rotated(axes.y, -steering_angle)
    forward = forward.slide(normal).normalized()
    var right := forward.cross(normal)
    var travel := state.linear_velocity.slide(normal)
    var grip := lerpf(1.0, corner_grip_multiplier, drift)
    if not front:
        var wheel := index - 2
        rear_points[wheel] = hit.position
        rear_normals[wheel] = normal
        var sliding := absf(velocity.dot(right))
        rear_slip[wheel] = smoothstep(1.3, 5.0, sliding) * smoothstep(0.0, 800.0, load)
        grip *= 1.0 + 0.22 * absf(_steering) * (1.0 - drift) * smoothstep(1.0, 5.0, absf(travel.dot(axes.x)))
        grip *= _rear_grip * (1.0 - donut_grip_loss * _power_slide)
    var side := clampf(-velocity.dot(right) * 1.6, -lateral_grip, lateral_grip) * grip
    # Ground forces below the centre of mass generate pitch and roll.
    # Redirect lateral force across the path to conserve momentum during a slide.
    var direction := travel.normalized()
    var slip := direction.dot(axes.x)
    var preserve := maxf(_slide_blend, smoothstep(0.04, 0.15, absf(slip)))
    var lateral := right - direction * right.dot(direction) * preserve
    # Preserve cornering force at large slip angles, fading out near sideways travel.
    lateral = lateral.lerp(lateral / maxf(lateral.length(), 0.12), _power_slide)
    var tire := forward * thrust / 9.8 + lateral * side
    tire -= direction * minf(travel.length() * 4.0, squeeze) / 9.8
    var tire_force := tire.limit_length(1.7) * load
    state.apply_force(normal * load + tire_force, offset)
    # Counter only the tire-induced roll moment. Leave pitch, yaw and airborne motion free.
    var moment := (offset - state.center_of_mass).cross(tire_force).dot(axes.z)
    var control := lerpf(release_control, roll_control, absf(_steering))
    state.apply_torque(-axes.z * moment * control)
    # Scale the lateral assist with speed to keep steering responsive at highway speeds.
    var speed := travel.dot(-axes.z)
    var fast := smoothstep(10.0, 43.0, travel.length())
    var assist := lerpf(corner_assist, fast_corner_assist, fast)
    assist += drift_assist * drift * (0.8 + 0.65 * _angle_hold)
    assist *= _steering * smoothstep(3.0, 10.0, absf(speed)) * (1.0 - _power_slide)
    var lateral_force := direction.cross(normal) * signf(speed)
    # Shift assistance toward the nose when the travel direction leads the chassis.
    var lead := smoothstep(0.0, 0.18, slip * _steering) * (1.0 - smoothstep(12.0, 22.0, travel.length()))
    var pivot := state.center_of_mass - axes.z * (lerpf(0.29, 0.1, drift) + 1.15 * lead) * drift
    # Aim across the mid-step velocity to avoid adding energy in sustained turns.
    var lateral_accel := lateral_force * assist
    var correction := 0.5 * assist * assist * state.step / maxf(1.0, travel.length())
    state.apply_force((lateral_accel - direction * correction) * load / 9.8, pivot)
    # Dissipate spin without steering back toward the incoming path.
    if speed > 0 and not _slide:
        var damping := (1.0 - absf(_steering)) * smoothstep(0.01, 0.12, absf(slip))
        state.apply_torque(-normal * state.angular_velocity.dot(normal) * damping * load * 3.5)
