extends Node3D

const Hand := preload("res://gameplay/hands/floating_hand.gd")
const RIM_RADIUS := 0.173
const REST_ANGLE := 0.34
const MAX_TRAVEL := 1.05
# Hand +Z is the back of the hand. Turn it toward camera -Z, keeping +Y up.
const GESTURE_IN_VIEW := Transform3D(
        Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), Vector3(0.085, -0.12, -0.25))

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
    var grip := _on_rim(right, travel)
    var previous := smoothstep(0.0, 1.0, gesture)
    gesture = move_toward(gesture, 1.0 if raised else 0.0, delta * 3.8)
    if gesture == 0.0:
        right.transform = grip
    else:
        # The parent is the camera. Convert the live view pose into steering column space.
        var target := transform.affine_inverse() * GESTURE_IN_VIEW
        if gesture == 1.0:
            right.transform = target
        else:
            _move_wrist(grip, target, previous, raised)
    if gesture < 0.4:
        right.pose(&"Spread", smoothstep(0.0, 0.4, gesture), &"Wheel")
    else:
        right.pose(&"MiddleFinger", smoothstep(0.4, 1.0, gesture), &"Spread")


func _move_wrist(grip: Transform3D, target: Transform3D, previous: float, raised: bool) -> void:
    var blend := smoothstep(0.0, 1.0, gesture)
    right.position = grip.origin.lerp(target.origin, blend)
    right.position.z += 0.04 * sin(PI * blend)
    # Turn from the last frame so crossing 180 degrees mid-gesture cannot flip the wrist.
    var remaining := 1.0 - previous if raised else previous
    var step := absf(blend - previous) / maxf(remaining, 0.00001)
    right.basis = right.basis.slerp(target.basis if raised else grip.basis, step)


func _on_rim(hand: Hand, travel: float) -> Transform3D:
    var angle := REST_ANGLE * hand.side + travel
    var center := Vector3.RIGHT * hand.side * RIM_RADIUS
    var grip := hand.grip_transform(Vector3.ZERO, 0.032, 0.065)
    grip = grip.rotated(Vector3.UP, -hand.side * 1.08)
    grip.origin += center
    return grip.rotated(Vector3.BACK, angle)
