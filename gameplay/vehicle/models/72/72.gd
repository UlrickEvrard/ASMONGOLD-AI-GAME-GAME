extends "res://gameplay/vehicle/vehicle_rig.gd"

var glass := ShaderMaterial.new()
var _selector := 3.0


func _ready() -> void:
    steering_wheel = $Interior/Controls/ColumnTilt/SteeringWheel
    var paint := ShaderMaterial.new()
    paint.shader = preload("res://gameplay/vehicle/models/72/Cel.gdshader")
    # The GLB stores its palette in COLOR_0, with a white base material.
    # Read those colors explicitly even when the importer drops the albedo flag.
    var trim := ShaderMaterial.new()
    trim.shader = paint.shader
    trim.set_shader_parameter("shadow_strength", 0.0)
    var ink := ShaderMaterial.new()
    ink.shader = paint.shader
    ink.set_shader_parameter("outline", true)
    glass.shader = preload("res://gameplay/vehicle/models/72/Glass.gdshader")
    var coachwork := $Exterior/Body/Coachwork
    for part in find_children("*", "MeshInstance3D", true, false):
        for i in part.mesh.get_surface_count():
            var material := trim
            if part.get_parent() == $Exterior/Glass:
                material = glass
            elif part == coachwork:
                # The second surface is an inverted hull for the silhouette.
                material = paint if i == 0 else ink
            part.set_surface_override_material(i, material)
    for lamp in $Interior/Instruments.get_children():
        if lamp.name.begins_with("Lamp_"):
            lamp.hide()


func set_interior(enabled: bool) -> void:
    glass.set_shader_parameter("opacity", 0.14 if enabled else 0.64)


func _physics_process(delta: float) -> void:
    super(delta)
    steering_wheel.rotation.z = -car.steering_angle * 7.5
    var speed := clampf(car.speed_kmh() / 300.0, 0.0, 1.0)
    $Interior/Instruments/Needle_Speed.rotation.z = deg_to_rad(264.0 * (0.5 - speed))
    $Interior/Instruments/Needle_RPM.rotation.z = deg_to_rad(264.0 * (0.5 - gauges.rpm / 8000.0))
    # PRND21 console positions. Forward shifts happen in D.
    _selector = move_toward(_selector, 1.0 if gauges.gear < 0 else 3.0, delta * 9.0)
    $Interior/Controls/Selector.rotation.x = deg_to_rad(-25.0 + 10.0 * _selector)
    $Interior/Controls/RangeCursor.position.z = -0.267 + 0.039 * _selector
