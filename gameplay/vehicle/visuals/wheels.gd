extends Node3D

# Model coordinates use ground level as origin and -Z as forward.
const Car := preload("res://gameplay/vehicle/car.gd")
const RIDE_HEIGHT := 0.706

@export var wheel_radius := 0.37

var car: Car
var wheels: Array[MeshInstance3D] = []
var facing: Array[Basis] = []
var spin := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])


func bind_wheels(vehicle: Car) -> bool:
    car = vehicle
    position.y = -RIDE_HEIGHT
    for corner in ["FL", "FR", "RL", "RR"]:
        var wheel := find_child("Wheel_" + corner, true, false) as MeshInstance3D
        if not wheel or not wheel.get_parent() is Node3D:
            return false
        wheels.append(wheel)
        facing.append(wheel.basis)
    return wheel_radius > 0.0


func _physics_process(delta: float) -> void:
    for i in wheels.size():
        var wheel := wheels[i]
        var hub := wheel.get_parent_node_3d()
        hub.position.y = RIDE_HEIGHT + wheel_radius - car.suspension_lengths[i]
        hub.rotation.y = -car.steering_angle if i < 2 else 0.0
        var radius := hub.global_position - car.to_global(car.center_of_mass)
        var velocity := car.linear_velocity + car.angular_velocity.cross(radius)
        spin[i] = fposmod(spin[i] - velocity.dot(-hub.global_basis.z) * delta / wheel_radius, TAU)
        wheel.basis = Basis(Vector3.RIGHT, spin[i]) * facing[i]
