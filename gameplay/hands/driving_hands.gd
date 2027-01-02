extends Node3D

const Hand := preload("res://gameplay/hands/floating_hand.gd")
const RIM_RADIUS := 0.173
const REST_ANGLE := 0.34
const MAX_TRAVEL := 1.05

var left := Hand.new(-1.0)
var right := Hand.new(1.0)
var gesture := 0.0


func _ready() -> void:
    add_child(left)
    add_child(right)
    left.pose(&"Wheel")
    right.pose(&"Wheel")
    hide()


func update_driver(wheel: Node3D, raised: bool, delta: float) -> void:
    if not wheel:
        hide()
        gesture = 0.0
        return
    show()
    # Follow the wheel until the rim slips through the hands at full lock.
    global_transform = wheel.get_parent_node_3d().global_transform
    var travel := clampf(wheel.rotation.z, -MAX_TRAVEL, MAX_TRAVEL)
    left.transform = _on_rim(left, travel)
    gesture = move_toward(gesture, 1.0 if raised else 0.0, delta * 3.8)
    var blend := smoothstep(0.0, 1.0, gesture)
    var raised_hand := Transform3D(Basis(Vector3.BACK, -0.12), Vector3(0.145, 0.023, 0.115))
    right.transform = _on_rim(right, travel).interpolate_with(raised_hand, blend)
    right.position.z += 0.04 * sin(PI * blend)
    if gesture < 0.4:
        right.pose(&"Spread", smoothstep(0.0, 0.4, gesture), &"Wheel")
    else:
        right.pose(&"MiddleFinger", smoothstep(0.4, 1.0, gesture), &"Spread")


func _on_rim(hand: Hand, travel: float) -> Transform3D:
    var angle := REST_ANGLE * hand.side + travel
    var center := Vector3.RIGHT * hand.side * RIM_RADIUS
    var grip := hand.grip_transform(Vector3.ZERO, 0.032, 0.065)
    grip = grip.rotated(Vector3.UP, -hand.side * 1.08)
    grip.origin += center
    return grip.rotated(Vector3.BACK, angle)
