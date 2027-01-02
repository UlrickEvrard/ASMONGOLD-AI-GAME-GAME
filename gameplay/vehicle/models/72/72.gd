extends "res://gameplay/vehicle/vehicle_rig.gd"

var glass := ShaderMaterial.new()


func _ready() -> void:
    var paint := ShaderMaterial.new()
    paint.shader = preload("res://gameplay/vehicle/models/72/Cel.gdshader")
    $Exterior/Body/Coachwork.set_surface_override_material(0, paint)
    glass.shader = preload("res://gameplay/vehicle/models/72/Glass.gdshader")
    for pane in $Exterior/Glass.get_children():
        pane.set_surface_override_material(0, glass)
    for lamp in $Interior/Instruments.get_children():
        if lamp.name.begins_with("Lamp_"):
            lamp.hide()


func set_interior(enabled: bool) -> void:
    glass.set_shader_parameter("opacity", 0.14 if enabled else 0.64)


func _physics_process(delta: float) -> void:
    super(delta)
    $Interior/Controls/ColumnTilt/SteeringWheel.rotation.z = -car.steering_angle * 7.5
    var speed := clampf(car.speed_kmh() / 300.0, 0.0, 1.0)
    $Interior/Instruments/Needle_Speed.rotation.z = deg_to_rad(264.0 * (0.5 - speed))
