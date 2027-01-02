extends Node3D

signal finished

const Hands := preload("res://gameplay/powerups/can_hands.gd")
const CENTER := Vector3.UP * 0.073
const RELEASE := 2.55
const END := 3.15

var hands := Hands.new()
var grip := Node3D.new()
var model: Node3D
var car: RigidBody3D
var side: float
var sip_point: Vector3
var elapsed := 0.0
var released := false
var _opening := false
var _tab: Node3D
var _player: AnimationPlayer


func start(vehicle: RigidBody3D, seat_side: float, scene: PackedScene) -> void:
    car = vehicle
    side = seat_side
    add_child(grip)
    model = scene.instantiate()
    grip.add_child(model)
    model.position = -CENTER
    var marker := model.find_child("SipPoint", true, false) as Node3D
    sip_point = grip.to_local(marker.global_position) if marker else Vector3.UP * 0.073
    _tab = model.find_child("Tab", true, false) as Node3D
    _player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
    add_child(hands)
    hands.build(side)
    _pose(0.0)


func _physics_process(delta: float) -> void:
    elapsed += delta
    if not _opening and elapsed >= 0.4:
        _opening = true
        if _player and _player.has_animation("Open"):
            _player.play("Open")
    _pose(elapsed)
    if not released and elapsed >= RELEASE:
        _throw_can()
    if elapsed >= END:
        finished.emit()
        queue_free()


func _pose(t: float) -> void:
    var raise_can := smoothstep(0.0, 0.35, t)
    var sip := smoothstep(1.05, 1.52, t) * (1.0 - smoothstep(1.92, 2.29, t))
    var swing := pow(clampf((t - 2.22) / (RELEASE - 2.22), 0, 1), 2.0)
    var pitch := lerpf(0.43, 2.18 + 0.065 * sin(t * 15), sip)
    var orientation := Basis(Vector3.FORWARD, side * (0.09 + 0.68 * swing)) * Basis(Vector3.RIGHT, pitch)
    var rest := Vector3(0.035 * side, -0.03, -0.26)
    var center := Vector3(0.17 * side, -0.36, -0.25).lerp(rest, raise_can)
    # Pivot the can around its drinking opening as it reaches the mouth.
    center = center.lerp(Vector3(0, -0.052, -0.064) - orientation * sip_point, sip)
    if swing > 0.0:
        center = _throw_path(center, swing)
    grip.transform = Transform3D(orientation, center)
    var ring := grip.position + grip.basis.y * CENTER.y
    if _tab and not released:
        ring = to_local(_tab.to_global(Vector3(0, 0, -0.015)))
    hands.pose(grip.transform, t, RELEASE, ring)


func _throw_path(center: Vector3, swing: float) -> Vector3:
    # Only the throw has a destination in car space. The sip follows the eyes.
    var view_to_car := car.global_basis.inverse() * global_basis
    var window := Vector3(side * 0.73, 0.045, -0.30)
    # When looking away, lower the can under the chin before reaching across.
    # Measure yaw independently of pitch so looking up cannot pull it through the face.
    var horizontal_back := view_to_car.x.cross(Vector3.UP)
    var away := smoothstep(0.0, 0.45, horizontal_back.dot(window))
    var tuck := away * smoothstep(0.0, 0.18, swing)
    var start := (view_to_car * center).slerp(Vector3.DOWN * 0.26, tuck)
    return view_to_car.inverse() * start.lerp(window, swing)


func _throw_can() -> void:
    released = true
    var empty := RigidBody3D.new()
    empty.name = "EmptyCan"
    empty.mass = 0.016
    empty.collision_layer = 0
    empty.collision_mask = 1
    empty.continuous_cd = true
    var shape := CylinderShape3D.new()
    shape.height = 0.146
    shape.radius = 0.034
    var collider := CollisionShape3D.new()
    collider.shape = shape
    empty.add_child(collider)
    car.get_parent().add_child(empty)
    empty.global_transform = grip.global_transform
    empty.add_collision_exception_with(car)
    # Keep the opened lid, model scale and orientation through the handoff.
    model.reparent(empty, false)
    var offset := empty.global_position - car.to_global(car.center_of_mass)
    empty.linear_velocity = car.linear_velocity + car.angular_velocity.cross(offset) \
            + car.global_basis * Vector3(side * 4.5, 1.65, -1.6)
    empty.angular_velocity = car.global_basis * Vector3(6, side * 4, -side * 10)
    empty.create_tween().tween_callback(empty.queue_free).set_delay(4.0)
