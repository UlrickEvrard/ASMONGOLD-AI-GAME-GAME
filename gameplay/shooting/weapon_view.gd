extends Node3D

# Override _build_model(), fire() or animate() in a custom view scene.
const Hand := preload("res://gameplay/hands/floating_hand.gd")
const Spec := preload("res://gameplay/shooting/weapon_spec.gd")
## Assign a marker in a hand-built scene to replace the procedural placeholder.
@export var muzzle: Marker3D

var trigger_hand: Hand
var spec: Spec
var flash := OmniLight3D.new()
var sound := AudioStreamPlayer.new()
var kick := 0.0
static var _fallback_sound: AudioStreamWAV


func _ready() -> void:
    if muzzle:
        muzzle.add_child(flash)
    else:
        add_child(flash)
        _build_model()
    flash.light_color = Color("ffc169")
    flash.omni_range = 1.4
    flash.light_energy = 0
    add_child(sound)
    if not spec.shot_sound and not _fallback_sound:
        _fallback_sound = _shot_sound()
    sound.stream = spec.shot_sound if spec.shot_sound else _fallback_sound
    sound.pitch_scale = spec.sound_pitch
    sound.volume_db = -12
    sound.max_polyphony = 4
    animate(0.0, false, 0.0)


func _build_model() -> void:
    # Compact placeholder for profiles without their own first-person model.
    var dark := Color("172337")
    var steel := Color("59718b")
    _box(self, Vector3(0, -0.07, 0.02), Vector3(0.056, 0.17, 0.07), dark).rotation.x = -0.3
    _box(self, Vector3(0, 0.013, -0.12), Vector3(0.09, 0.095, 0.36), steel)
    _box(self, Vector3(0, -0.085, -0.14), Vector3(0.06, 0.16, 0.085), dark).rotation.x = 0.18
    _box(self, Vector3(0, 0.023, -0.38), Vector3(0.069, 0.064, 0.19), dark)
    _box(self, Vector3(0, 0.016, -0.265), Vector3(0.096, 0.098, 0.08), spec.accent)
    _box(self, Vector3(0, 0.066, -0.05), Vector3(0.07, 0.012, 0.17), dark)
    _box(self, Vector3(0, 0.066, -0.42), Vector3(0.012, 0.035, 0.02), spec.accent)
    flash.position = Vector3(0, 0.025, -0.50)
    _attach_grip(Vector3(0, -0.085, 0.026), 0.043, -0.30)
    var support := Hand.new(-1.0)
    add_child(support)
    support.pose(&"Can")
    var mount := Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(0, -0.097, -0.14))
    support.transform = mount * support.grip_transform(Vector3.ZERO, 0.046, 0.056)


func _attach_grip(center: Vector3, depth: float, tilt: float) -> void:
    trigger_hand = Hand.new(1.0)
    add_child(trigger_hand)
    var grip := trigger_hand.grip_transform(Vector3.ZERO, depth, 0.063)
    trigger_hand.transform = Transform3D(Basis(Vector3.RIGHT, tilt), center) * grip
    trigger_hand.pose(&"Firearm")


func _box(parent: Node, center: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
    var box := BoxMesh.new()
    box.size = size
    return _part(parent, box, center, tint)


func _part(parent: Node, shape: PrimitiveMesh, center: Vector3, tint: Color) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.emission_enabled = true
    material.emission = tint
    material.emission_energy_multiplier = 0.35
    shape.material = material
    item.mesh = shape
    item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(item)
    item.position = center
    return item


func fire() -> void:
    kick = 1.0
    sound.play()


func stop() -> void:
    sound.stop()
    kick = 0.0
    flash.light_energy = 0.0


func animate(delta: float, aiming: bool, reload_fraction: float) -> void:
    kick = move_toward(kick, 0, delta * 6)
    if trigger_hand:
        trigger_hand.pose(&"Trigger", kick, &"Firearm")
    var rest := Vector3(0, -0.115, -0.26) if aiming else Vector3(0.145, -0.154, -0.29)
    var dip := sin(PI * reload_fraction)
    position = rest + Vector3(0, -0.18 * dip, 0.055 * kick)
    rotation = Vector3(0.18 * kick - dip * 0.5, 0 if aiming else 0.12, -0.6 * dip)
    flash.light_energy = 2.5 if kick > 0.65 else 0.0


func _shot_sound() -> AudioStreamWAV:
    var wave := AudioStreamWAV.new()
    wave.format = AudioStreamWAV.FORMAT_16_BITS
    wave.mix_rate = 22050
    var buffer := PackedByteArray()
    buffer.resize(11024)
    var rng := RandomNumberGenerator.new()
    rng.seed = 83
    for i in 5512:
        var t := float(i) / wave.mix_rate
        var noise := rng.randf_range(-1, 1) * exp(-34 * t)
        var pop := sin(TAU * (155 - 260 * t) * t) * exp(-21 * t)
        buffer.encode_s16(i * 2, int(15000 * (noise + pop)))
    wave.data = buffer
    return wave
