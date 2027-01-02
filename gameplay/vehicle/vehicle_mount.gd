extends Node3D

const Rig := preload("res://gameplay/vehicle/vehicle_rig.gd")
enum Seat { DRIVER, FRONT_RIGHT, REAR_LEFT, REAR_RIGHT }

@export var catalog: Array[PackedScene]
var rig: Rig
var index := -1
var interior := false
var _occupants := [0, 0, 0, 0]
@onready var car: RigidBody3D = get_parent()
@onready var hull: CollisionShape3D = $"../Hull"


func _ready() -> void:
    if not switch_to(0):
        push_error("Invalid default vehicle")


func switch_to(next: int) -> bool:
    if next < 0 or next >= catalog.size() or not catalog[next] or next == index:
        return false
    if rig and (car.linear_velocity.length() > 0.27 or car.angular_velocity.length() > 0.15):
        return false
    var candidate := catalog[next].instantiate()
    if not candidate is Rig or not candidate.bind(car):
        candidate.free()
        return false
    var shape := BoxShape3D.new()
    shape.size = candidate.hull_size
    if rig:
        # Keep the existing model if the replacement would overlap a wall.
        var query := PhysicsShapeQueryParameters3D.new()
        query.shape = shape
        query.transform = hull.global_transform
        query.exclude = [car.get_rid()]
        query.collision_mask = car.collision_mask
        if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
            candidate.free()
            return false
        remove_child(rig)
        rig.queue_free()
    hull.shape = shape
    index = next
    rig = candidate
    add_child(rig)
    rig.set_interior(interior)
    return true


func set_interior(enabled: bool) -> void:
    interior = enabled
    rig.set_interior(enabled)


func take_seat(player: int, seat: int) -> bool:
    if player <= 0 or seat < 0 or seat >= _occupants.size():
        return false
    if _occupants[seat] != 0 and _occupants[seat] != player:
        return false
    leave(player)
    _occupants[seat] = player
    return true


func leave(player: int) -> void:
    var seat := seat_of(player)
    if seat >= 0:
        _occupants[seat] = 0


func seat_of(player: int) -> int:
    return _occupants.find(player) if player > 0 else -1
