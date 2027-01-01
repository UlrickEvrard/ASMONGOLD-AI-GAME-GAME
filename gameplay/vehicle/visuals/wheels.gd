extends Node3D

const RADIUS := 0.37
const Car := preload("res://gameplay/vehicle/car.gd")

@onready var car: Car = get_parent()
@onready var wheels := [$FrontLeft, $FrontRight, $RearLeft, $RearRight]
var spin := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])


func _physics_process(delta: float) -> void:
    for i in wheels.size():
        var wheel: MeshInstance3D = wheels[i]
        var offset: Vector3 = Car.CONTACTS[i]
        wheel.position = offset + Vector3.UP * (RADIUS - car.suspension_lengths[i])
        var steer := Basis(Vector3.UP, -car.steering_angle if offset.z < 0 else 0.0)
        # Each rim follows its own rolling direction, including inside a tight turn.
        var radius := car.global_basis * (wheel.position - car.center_of_mass)
        var velocity := car.linear_velocity + car.angular_velocity.cross(radius)
        var forward := car.global_basis * -steer.z
        spin[i] = fposmod(spin[i] - velocity.dot(forward) * delta / RADIUS, TAU)
        var facing := Basis(Vector3.UP, PI) if offset.x < 0 else Basis.IDENTITY
        wheel.basis = steer * Basis(Vector3.RIGHT, spin[i]) * facing
