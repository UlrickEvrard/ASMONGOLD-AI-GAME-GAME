extends Node3D

const Hand := preload("res://gameplay/hands/floating_hand.gd")

var palm: Hand
var opener: Hand
var side: float
var _tip: Vector3


func build(hand_side: float) -> void:
    side = hand_side
    palm = Hand.new(side)
    opener = Hand.new(-side)
    add_child(palm)
    add_child(opener)
    opener.pose(&"Point")
    var index := opener.skeleton.find_bone("Index_Tip")
    _tip = opener.skeleton.get_bone_global_pose(index).origin


func pose(grip: Transform3D, time: float, release: float, ring: Vector3) -> void:
    var retract := smoothstep(release, release + 0.28, time)
    var opening := smoothstep(release - 0.025, release + 0.085, time)
    palm.pose(&"Spread", opening, &"Can")
    palm.transform = grip * palm.grip_transform(Vector3(0, -0.012, 0), 0.048, 0.057)
    palm.position += Vector3(-side * 0.15, -0.55, 0.1) * retract
    var reach := smoothstep(0.19, 0.43, time) * (1.0 - smoothstep(0.72, 1.0, time))
    opener.visible = reach > 0
    if opener.visible:
        # Keep the fingertip on the moving pull tab for either window.
        var finger := Vector3(side, -0.24, -0.32).normalized()
        var across := finger.cross(Vector3.UP).normalized()
        opener.basis = Basis(across, finger, across.cross(finger))
        opener.position = ring + grip.basis.y * 0.006 - opener.basis * _tip
        opener.position += Vector3(-side * 0.43, -0.16, 0.08) * (1.0 - reach)
