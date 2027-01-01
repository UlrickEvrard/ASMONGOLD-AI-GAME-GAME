extends Node3D

# Temporary first-person driving gloves, in metres relative to the seat camera.
const LEATHER := Color("202942")
const PAD := Color("405270")
const CUFF := Color("ffac38")
const SLEEVE := Color("293657")
var palm := Node3D.new()
var fingers := Node3D.new()
var opener := Node3D.new()
var sleeve: MeshInstance3D
var other_sleeve: MeshInstance3D
var side: float


func build(hand_side: float) -> void:
    side = hand_side
    add_child(palm)
    add_child(opener)
    sleeve = _segment(self, SLEEVE)
    other_sleeve = _segment(self, SLEEVE)
    _bone(palm, Vector3(side * 0.045, -0.035, 0.018), Vector3(side * 0.046, 0.006, -0.005), 0.023, LEATHER)
    _bone(palm, Vector3(side * 0.054, -0.043, 0.027), Vector3(side * 0.059, -0.052, 0.039), 0.032, CUFF)
    # Fingers curl around the far side, leaving the label readable.
    palm.add_child(fingers)
    fingers.position = Vector3(side * 0.047, 0, -0.006)
    for i in 4:
        var y := 0.01 - i * 0.017
        var root := Vector3(side * 0.047, y, -0.006)
        var joint := Vector3(side * 0.022, y, -0.036)
        _bone(fingers, root - fingers.position, joint - fingers.position, 0.010, PAD)
        _bone(fingers, joint - fingers.position, Vector3(-side * 0.059, y, -0.034), 0.009, LEATHER)
    _bone(palm, Vector3(side * 0.044, -0.028, 0.025), Vector3(side * 0.012, -0.005, 0.043), 0.013, PAD)
    _bone(palm, Vector3(side * 0.012, -0.005, 0.043), Vector3(-side * 0.012, 0.006, 0.04), 0.011, LEATHER)
    # Opposite index finger lifts the ring while the remaining fingers curl.
    _bone(opener, Vector3.ZERO, Vector3(-side * 0.032, 0.019, 0.0), 0.009, LEATHER)
    _bone(opener, Vector3(-side * 0.032, 0.019, 0.0), Vector3(-side * 0.063, 0.016, 0.012), 0.01, PAD)
    for i in 3:
        var z := 0.022 + 0.017 * i
        _bone(opener, Vector3(-side * 0.068, 0.01, z), Vector3(-side * 0.046, -0.008, z), 0.01, LEATHER)
    _bone(opener, Vector3(-side * 0.062, 0.012, 0.014), Vector3(-side * 0.093, 0.008, 0.044), 0.026, PAD)
    _bone(opener, Vector3(-side * 0.097, 0.005, 0.045), Vector3(-side * 0.11, 0.0, 0.05), 0.031, CUFF)


func pose(grip: Transform3D, time: float, release: float, ring: Vector3) -> void:
    palm.transform = grip
    var retract := smoothstep(release, release + 0.28, time)
    fingers.rotation.y = -side * smoothstep(release - 0.025, release + 0.085, time)
    palm.position += Vector3(-side * 0.15, -0.55, 0.1) * retract
    var wrist := palm.transform * Vector3(side * 0.059, -0.052, 0.039)
    _sleeve(sleeve, wrist, Vector3(side * 0.215, -0.32, 0.065), 0.035)
    var reach := smoothstep(0.19, 0.43, time) * (1.0 - smoothstep(0.72, 1.0, time))
    opener.visible = reach > 0
    other_sleeve.visible = opener.visible
    if opener.visible:
        opener.position = ring + grip.basis.y * 0.008
        opener.position += Vector3(-side * 0.43, -0.16, 0.08) * (1.0 - reach)
        _sleeve(other_sleeve, opener.position + Vector3(-side * 0.11, 0, 0.05),
                Vector3(-side * 0.26, -0.25, 0.04), 0.034)


func _segment(parent: Node3D, color: Color) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radial_segments = 8
    mesh.rings = 3
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.emission_enabled = true
    mat.emission = color
    mat.emission_energy_multiplier = 0.35
    mesh.material = mat
    part.mesh = mesh
    part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(part)
    return part


func _bone(parent: Node3D, start: Vector3, end: Vector3, radius: float, color: Color) -> void:
    var part := _segment(parent, color)
    var shape := part.mesh as CapsuleMesh
    shape.radius = radius
    shape.height = start.distance_to(end) + 2.0 * radius
    part.transform = Transform3D(Basis(Quaternion(Vector3.UP, start.direction_to(end))), (start + end) / 2.0)


func _sleeve(part: MeshInstance3D, start: Vector3, end: Vector3, radius: float) -> void:
    # Scale the same mesh each frame as the wrist moves.
    var axes := Basis(Quaternion(Vector3.UP, start.direction_to(end)))
    var size := Vector3(radius * 2, start.distance_to(end) * 0.5 + radius, radius * 2)
    part.transform = Transform3D(axes.scaled_local(size), (start + end) / 2.0)
