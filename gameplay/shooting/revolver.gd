extends Node3D

var drum := Node3D.new()
var flash := OmniLight3D.new()
var sound := AudioStreamPlayer.new()
var kick := 0.0
var chamber := 0.0


func _ready() -> void:
    var steel := Color("506079")
    var edge := Color("b4c5d5")
    var dark := Color("17202e")
    _box(self, Vector3(0, -0.07, 0.02), Vector3(0.055, 0.14, 0.068), dark).rotation.x = -0.32
    _box(self, Vector3(0, -0.026, -0.06), Vector3(0.056, 0.026, 0.17), steel)
    _box(self, Vector3(0, 0.019, 0.002), Vector3(0.06, 0.079, 0.056), steel)
    _box(self, Vector3(0, 0.061, -0.075), Vector3(0.042, 0.02, 0.19), edge)
    _box(self, Vector3(0, 0.035, -0.231), Vector3(0.05, 0.065, 0.199), steel)
    _box(self, Vector3(0, 0, -0.22), Vector3(0.038, 0.025, 0.163), dark)
    _box(self, Vector3(0, 0.077, -0.309), Vector3(0.009, 0.021, 0.024), Color.ORANGE)
    for side in [-1, 1]:
        _box(self, Vector3(0.017 * side, 0.076, 0), Vector3(0.018, 0.016, 0.028), dark)
    add_child(drum)
    drum.position = Vector3(0, 0.012, -0.078)
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 0.048
    cylinder.bottom_radius = 0.048
    cylinder.height = 0.102
    cylinder.radial_segments = 12
    _part(drum, cylinder, Vector3.ZERO, dark).rotation.x = PI / 2
    for i in 6:
        var angle := i * TAU / 6
        var center := Vector3(cos(angle), sin(angle), 0) * 0.047
        _box(drum, center, Vector3(0.005, 0.023, 0.084), steel).rotation.z = angle
    add_child(flash)
    flash.position = Vector3(0, 0.06, -0.37)
    flash.light_color = Color("ffc169")
    flash.omni_range = 1.4
    flash.light_energy = 0
    add_child(sound)
    sound.stream = _shot_sound()
    sound.volume_db = -12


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
    chamber -= TAU / 6
    sound.play()


func animate(delta: float, aiming: bool, reload_fraction: float) -> void:
    kick = move_toward(kick, 0, delta * 6)
    var rest := Vector3(0, -0.115, -0.26) if aiming else Vector3(0.145, -0.154, -0.29)
    var dip := sin(PI * reload_fraction)
    position = rest + Vector3(0, -0.18 * dip, 0.055 * kick)
    rotation = Vector3(0.18 * kick - dip * 0.5, 0 if aiming else 0.12, -0.6 * dip)
    drum.rotation.z = move_toward(drum.rotation.z, chamber, delta * 12)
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
