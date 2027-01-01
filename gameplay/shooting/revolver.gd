extends "res://gameplay/shooting/weapon_view.gd"

var drum := Node3D.new()
var chamber := 0.0


func _build_model() -> void:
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
    for i in spec.capacity:
        var angle := i * TAU / spec.capacity
        var center := Vector3(cos(angle), sin(angle), 0) * 0.047
        _box(drum, center, Vector3(0.005, 0.023, 0.084), steel).rotation.z = angle
    flash.position = Vector3(0, 0.06, -0.37)


func fire() -> void:
    super.fire()
    chamber -= TAU / spec.capacity


func animate(delta: float, aiming: bool, reload_fraction: float) -> void:
    super.animate(delta, aiming, reload_fraction)
    drum.rotation.z = move_toward(drum.rotation.z, chamber, delta * 12)
