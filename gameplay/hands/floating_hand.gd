extends Node3D

const LEFT := preload("res://gameplay/hands/LeftHand.glb")
const RIGHT := preload("res://gameplay/hands/RightHand.glb")

var skeleton: Skeleton3D
var side: float
var _player: AnimationPlayer
var _poses := {}
var _from: StringName
var _to: StringName
var _weight := -1.0
static var _skin: ShaderMaterial


func _init(hand_side: float) -> void:
    side = hand_side
    name = "RightHand" if side > 0 else "LeftHand"
    var model := (RIGHT if side > 0 else LEFT).instantiate()
    add_child(model)
    skeleton = model.get_node("Skeleton3D")
    _player = model.get_node("AnimationPlayer")
    if not _skin:
        var outline := ShaderMaterial.new()
        outline.shader = preload("res://gameplay/hands/outline.gdshader")
        _skin = ShaderMaterial.new()
        _skin.shader = preload("res://gameplay/hands/skin.gdshader")
        _skin.next_pass = outline
    var surface := skeleton.get_child(0) as MeshInstance3D
    surface.material_override = _skin
    surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# Sample the authored endpoints once. Each joint can also be keyed separately.
func _rotations(clip: StringName) -> Array[Quaternion]:
    if _poses.has(clip):
        return _poses[clip]
    var rotations: Array[Quaternion] = []
    for i in skeleton.get_bone_count():
        rotations.append(skeleton.get_bone_rest(i).basis.get_rotation_quaternion())
    if clip != &"Open":
        var animation := _player.get_animation(clip)
        for i in animation.get_track_count():
            if animation.track_get_type(i) != Animation.TYPE_ROTATION_3D:
                continue
            var bone := skeleton.find_bone(animation.track_get_path(i).get_subname(0))
            if bone >= 0:
                rotations[bone] = animation.rotation_track_interpolate(i, animation.length)
    _poses[clip] = rotations
    return rotations


func has_pose(clip: StringName) -> bool:
    return clip == &"Open" or _player.has_animation(clip)


func pose(target: StringName, weight := 1.0, source: StringName = &"Open") -> void:
    if _from == source and _to == target and _weight == weight:
        return
    _from = source
    _to = target
    _weight = weight
    var a := _rotations(source)
    var b := _rotations(target)
    for i in skeleton.get_bone_count():
        skeleton.set_bone_pose_rotation(i, a[i].slerp(b[i], weight))


# Fingers point down the local -Z axis of a vertical handle.
func grip_transform(center: Vector3, depth: float, reach: float) -> Transform3D:
    var axes := Basis(Vector3.DOWN * side, Vector3.FORWARD, Vector3.RIGHT * side)
    return Transform3D(axes, center - axes * Vector3(0.0, reach, -depth))
