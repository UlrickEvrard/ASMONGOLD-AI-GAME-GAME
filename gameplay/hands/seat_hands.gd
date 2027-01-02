extends Node3D

const Gesture := preload("res://gameplay/hands/hand_gesture.gd")
const Hand := preload("res://gameplay/hands/floating_hand.gd")
const RIM_RADIUS := 0.173
const REST_ANGLE := 0.34
const MAX_TRAVEL := 1.05
const LOWERED := Transform3D(
        Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), Vector3(0.16, -0.43, -0.21))

var left := Hand.new(-1.0)
var right := Hand.new(1.0)
var gesture := 0.0
var current: Gesture
var _held := false


func _ready() -> void:
    add_child(left)
    add_child(right)
    left.pose(&"Wheel")
    right.pose(&"Wheel")
    hide()


func begin(definition: Gesture) -> bool:
    if current and current != definition:
        return false
    if not right.has_pose(definition.pose):
        return false
    current = definition
    _held = true
    return true


func release(key: Key) -> void:
    if current and current.physical_key == key:
        _held = false


func reset() -> void:
    hide()
    current = null
    gesture = 0.0
    _held = false


func update_pose(wheel: Node3D, delta: float) -> void:
    # Drivers start from the moving wheel. Other seats raise a hand from below the view.
    var grip := LOWERED
    left.visible = wheel != null
    if wheel:
        global_transform = wheel.get_parent_node_3d().global_transform
        var travel := clampf(wheel.rotation.z, -MAX_TRAVEL, MAX_TRAVEL)
        left.transform = _on_rim(left, travel)
        grip = _on_rim(right, travel)
    else:
        transform = Transform3D.IDENTITY
    var previous := smoothstep(0.0, 1.0, gesture)
    if current:
        var step := delta / maxf(current.transition_seconds, 0.05)
        gesture = move_toward(gesture, 1.0 if _held else 0.0, step)
        if gesture == 0.0 and not _held:
            current = null
    visible = wheel != null or current != null
    if not current:
        right.transform = grip
        right.pose(&"Wheel" if wheel else &"Open")
        return

    # Convert the live view pose into the same space as the resting hand.
    var target := transform.affine_inverse() * current.view_transform
    if gesture == 1.0:
        right.transform = target
    else:
        if previous == 0.0:
            right.transform = grip
        _move_wrist(grip, target, previous, _held)
    if gesture < 0.4:
        right.pose(&"Spread", smoothstep(0.0, 0.4, gesture), &"Wheel" if wheel else &"Open")
    else:
        right.pose(current.pose, smoothstep(0.4, 1.0, gesture), &"Spread")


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
