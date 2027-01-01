extends Area3D

const Car := preload("res://gameplay/vehicle/car.gd")
const Wheels := preload("res://gameplay/vehicle/visuals/wheels.gd")
const BODY := preload("res://gameplay/vehicle/visuals/body.tres")
const WHEEL := preload("res://gameplay/vehicle/visuals/wheel.tres")
const DISTANCE := 15.0
const MARGIN := 1.5

var leader: Car
var side: float
var body := MeshInstance3D.new()
var wheels: Array[MeshInstance3D] = []
var paint := BODY.surface_get_material(0).duplicate() as StandardMaterial3D
var last_center: Vector3
var bearing := 0.0
var travel := 0.0
var spin := 0.0
var flash := 0.0


func _init(vehicle: Car, flank: float) -> void:
    leader = vehicle
    side = flank


func _ready() -> void:
    # Only the weapon ray interacts with these cars.
    collision_layer = 4
    collision_mask = 0
    monitoring = false
    _add_hitbox(Vector3(1.92, 0.79, 4.4), Vector3(0, 0.565, 0))
    _add_hitbox(Vector3(1.52, 0.48, 1.95), Vector3(0, 1.2, 0.32))
    body.mesh = BODY
    paint.emission_enabled = true
    paint.emission = Color("ffe6aa")
    paint.emission_energy_multiplier = 0.0
    body.material_override = paint
    add_child(body)
    for offset: Vector3 in Car.CONTACTS:
        var wheel := MeshInstance3D.new()
        wheel.mesh = WHEEL
        wheel.position = offset + Vector3.UP * Wheels.RADIUS
        wheels.append(wheel)
        add_child(wheel)
    _follow(0.0)


func _add_hitbox(size: Vector3, center: Vector3) -> void:
    var box := BoxShape3D.new()
    box.size = size
    var collider := CollisionShape3D.new()
    collider.shape = box
    collider.position = center
    add_child(collider)


func hit(_point: Vector3) -> int:
    flash = 0.14
    paint.emission_energy_multiplier = 1.4
    return 50


func _physics_process(delta: float) -> void:
    _follow(delta)
    if flash > 0.0:
        flash = maxf(0.0, flash - delta)
        paint.emission_energy_multiplier = flash * 10.0


func _follow(delta: float) -> void:
    var center := leader.global_position.slide(Vector3.UP)
    var step := center.distance_to(last_center)
    last_center = center
    var heading := atan2(leader.global_basis.z.x, leader.global_basis.z.z)
    var reset := delta == 0.0 or step > 5.0
    var previous := global_position
    if reset:
        travel = 0.0
        bearing = heading
    else:
        # Vary the gap and lateral offset with distance, never while parked.
        travel += minf(step, 22.0 * delta)
    global_position = center + _offset(center, heading, delta)
    if reset:
        rotation.y = heading
        reset_physics_interpolation()
    else:
        # Steer into our own arc without turning around when reversing.
        var movement := global_position - previous
        var forward := Vector3.FORWARD.rotated(Vector3.UP, heading)
        var along := movement.dot(forward)
        if absf(along) > delta:
            var turn := forward.signed_angle_to(movement * signf(along), Vector3.UP)
            heading += clampf(turn, -0.5, 0.5)
        rotation.y = lerp_angle(rotation.y, heading, 1.0 - exp(-(7.0 + side) * delta))
        spin = fposmod(spin - movement.dot(-global_basis.z) / Wheels.RADIUS, TAU)
    _update_wheels()


func _offset(center: Vector3, heading: float, delta: float) -> Vector3:
    # Swing the pair towards the open pad as we approach a perimeter wall.
    var edge := center - center.clamp(Vector3.ONE * -565.0, Vector3.ONE * 565.0)
    if not edge.is_zero_approx():
        heading = lerp_angle(heading, atan2(edge.x, edge.z), smoothstep(0.0, 14.0, edge.length()))
    bearing = lerp_angle(bearing, heading, 1.0 - exp(-5.0 * delta))
    var range_m := DISTANCE + side * MARGIN * sin(travel * 0.065)
    var angle := bearing - side * deg_to_rad(30.0) + 0.11 * sin(travel * 0.05 + side)
    return Vector3.FORWARD.rotated(Vector3.UP, angle) * range_m


func _update_wheels() -> void:
    for wheel in wheels:
        var steer := Basis(Vector3.UP, -leader.steering_angle if wheel.position.z < 0 else 0.0)
        var facing := Basis(Vector3.UP, PI) if wheel.position.x < 0 else Basis.IDENTITY
        wheel.basis = steer * Basis(Vector3.RIGHT, spin) * facing
