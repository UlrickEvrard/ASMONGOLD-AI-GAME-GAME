extends RigidBody3D

# Distances in metres, forces in newtons. Local -Z is forward.
const CONTACTS := [
    Vector3(-0.83, 0, -1.45), Vector3(0.83, 0, -1.45),
    Vector3(-0.83, 0, 1.45), Vector3(0.83, 0, 1.45)
]
const REST_LENGTH := 0.79
const SPRING := 35000.0
const DAMPER := 3500.0

@export_group("Drive")
@export_range(1, 15, 0.1) var acceleration := 7.5
@export_range(30, 300, 1) var maximum_speed_kmh := 170.0
@export_range(5, 65, 1) var reverse_speed_kmh := 35.0
@export_range(1, 20, 0.1) var braking := 12.0
@export_range(0.1, 1, 0.01) var pedal_ramp_seconds := 0.32
@export_group("Steering")
@export_range(5, 45, 1) var steering_degrees := 32.0
@export_range(1, 12, 0.5) var fast_steering_degrees := 5.0
@export_range(1, 15, 0.1) var steering_response := 5.0
@export_group("Grip and drift")
@export_range(0.3, 2, 0.01) var lateral_grip := 1.22
@export_range(0.05, 1, 0.01) var drift_rear_grip := 0.42
@export_range(0.1, 2, 0.01) var drift_entry_seconds := 0.85
@export_range(0.1, 2, 0.01) var grip_recovery_seconds := 0.55
@export_range(0, 10, 0.1) var handbrake_deceleration := 9.0
@export_range(0, 3, 0.1) var corner_deceleration := 0.3
@export_range(0, 15, 0.5) var extra_steering_degrees := 7.0
@export_range(1, 2, 0.05) var corner_grip_multiplier := 1.32

@export_range(1, 5, 0.1) var full_brake_seconds := 3.2
@export_range(0, 10, 0.1) var extra_braking := 5.0

var _hold := 0.0
var _pressure := 0.0
var drift := 0.0
var steering_angle := 0.0
var _handbrake := 0.0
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
    if _reset:
        state.transform = _spawn
        state.linear_velocity = Vector3.ZERO
        state.angular_velocity = Vector3.ZERO
        _pedal = 0.0
        _steering = 0.0
        steering_angle = 0.0
        drift = 0.0
        _handbrake = 0.0
        _hold = 0.0
        _pressure = 0.0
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
    _handbrake = move_toward(_handbrake, float(_slide), dt * 5.0)
    # A short tap preserves momentum. Sustained pressure progressively locks the rear.
    _hold = minf(_hold + dt / full_brake_seconds, 1.0) if _slide else 0.0
    _pressure = move_toward(_pressure, _hold * _hold * _hold, dt * 5.0)
    var duration := drift_entry_seconds if _slide else grip_recovery_seconds
    drift = move_toward(drift, float(_slide) * turn_amount, dt / duration)
    var fast := smoothstep(0.0, 30.0, state.linear_velocity.length())
    var lock := lerpf(steering_degrees, fast_steering_degrees, fast)
    steering_angle = _steering * deg_to_rad(lock + extra_steering_degrees * _handbrake)
    var drag := lerpf(handbrake_deceleration, corner_deceleration, turn_amount)
    var thrust := _longitudinal_acceleration(speed, drag)
    # Brake along actual travel even when the chassis is sliding sideways.
    var squeeze := (handbrake_deceleration + extra_braking - drag) * _pressure
    for point in CONTACTS:
        _apply_contact(state, point, thrust, squeeze)


func _longitudinal_acceleration(speed: float, drag: float) -> float:
    var limit := (maximum_speed_kmh if _pedal >= 0 else reverse_speed_kmh) / 3.6
    var power := acceleration * (1.0 if _pedal >= 0 else 0.6)
    var drive := _pedal * power * clampf((limit - absf(speed)) / (limit * 0.25), 0, 1)
    if speed * _pedal < 0:
        drive = _pedal * braking
    drive *= 1.0 - _pressure
    var resistance := 0.45 + _handbrake * drag
    return drive - clampf(speed * 4.0, -resistance, resistance)


func _apply_contact(state: PhysicsDirectBodyState3D, point: Vector3, thrust: float, squeeze: float) -> void:
    var axes := state.transform.basis
    var start := state.transform * point
    var query := PhysicsRayQueryParameters3D.create(start, start - axes.y * REST_LENGTH, 1, [get_rid()])
    var hit := state.get_space_state().intersect_ray(query)
    if hit.is_empty():
        return

    var normal: Vector3 = hit.normal
    var offset: Vector3 = hit.position - state.transform.origin
    var velocity := state.linear_velocity + state.angular_velocity.cross(offset - state.center_of_mass)
    var compression := REST_LENGTH - start.distance_to(hit.position)
    var load := maxf(0, compression * SPRING - velocity.dot(normal) * DAMPER)
    var front := point.z < 0
    var forward := -axes.z
    if front:
        forward = forward.rotated(axes.y, -steering_angle)
    forward = forward.slide(normal).normalized()
    var right := forward.cross(normal)
    # Let the tail step out, then restore rear support as slip builds.
    var travel := state.linear_velocity.slide(normal)
    var slip := absf(travel.dot(axes.x)) / maxf(travel.length(), 1.0)
    var support := smoothstep(0.0, 0.18, slip)
    var rear := lerpf(drift_rear_grip, 1.05, support)
    rear = lerpf(rear, 0.25, _pressure)
    var grip := lerpf(1.0, corner_grip_multiplier * (1.0 if front else rear), drift)
    var side := clampf(-velocity.dot(right) * 1.6, -lateral_grip, lateral_grip) * grip
    # Ground forces below the centre of mass generate pitch and roll.
    # Redirect lateral force across the path to conserve momentum during a slide.
    var direction := travel.normalized()
    var lateral := right - direction * right.dot(direction) * _handbrake * absf(_steering)
    var tire := forward * thrust / 9.8 + lateral * side
    tire -= direction * minf(travel.length() * 4.0, squeeze) / 9.8
    state.apply_force((normal + tire.limit_length(1.7)) * load, offset)
