extends "res://gameplay/vehicle/visuals/wheels.gd"

const Gauges := preload("res://gameplay/vehicle/automatic_gauges.gd")
const SLOTS := ["Driver", "Passenger", "RearLeft", "RearRight"]
@export var display_name := "Coupe"
@export var hull_size := Vector3(1.95, 1.12, 4.4)
@export_range(-35, 0, 0.1) var driver_pitch_degrees := 0.0
var steering_wheel: Node3D
var gauges := Gauges.new()
var seats: Array[Node3D] = []
var views: Array[Node3D] = []


func bind(vehicle: Car) -> bool:
    for slot in SLOTS:
        var seat := find_child("Seat_" + slot, true, false) as Node3D
        var view := find_child("View_" + slot, true, false) as Node3D
        if not seat or not view:
            return false
        seats.append(seat)
        views.append(view)
    return hull_size[hull_size.min_axis_index()] > 0.0 and bind_wheels(vehicle)


func set_interior(_enabled: bool) -> void:
    pass


func _physics_process(delta: float) -> void:
    super(delta)
    var forward_kmh := car.linear_velocity.dot(-car.global_basis.z) * 3.6
    gauges.advance(delta, forward_kmh, car.pedal)
