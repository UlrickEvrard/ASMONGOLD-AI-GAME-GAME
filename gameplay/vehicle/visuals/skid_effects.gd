extends Node3D

const Car := preload("res://gameplay/vehicle/car.gd")
const CAPACITY := 1800
const WIDTH := 0.245
const MIN_SPACING := 0.13
const MAX_SPACING := 2.0

@onready var car: Car = get_parent()
var tracks := MultiMesh.new()
var smoke: Array[CPUParticles3D] = []
var _previous := [Vector3.ZERO, Vector3.ZERO]
var _drawing := [false, false]
var _next := 0


func _ready() -> void:
    # The marks and emitted particles must stay in world space.
    top_level = true
    global_transform = Transform3D.IDENTITY
    var strip := PlaneMesh.new()
    strip.size = Vector2.ONE
    var rubber := StandardMaterial3D.new()
    rubber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    rubber.vertex_color_use_as_albedo = true
    rubber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    strip.material = rubber
    tracks.transform_format = MultiMesh.TRANSFORM_3D
    tracks.use_colors = true
    tracks.mesh = strip
    tracks.instance_count = CAPACITY
    tracks.visible_instance_count = 0
    var marks := MultiMeshInstance3D.new()
    marks.multimesh = tracks
    marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(marks)
    var puff := _smoke_mesh()
    for i in 2:
        var emitter := CPUParticles3D.new()
        emitter.emitting = false
        emitter.local_coords = false
        emitter.mesh = puff
        emitter.amount = 42
        emitter.lifetime = 0.78
        emitter.direction = Vector3.UP
        emitter.spread = 65
        emitter.gravity = Vector3.UP * 0.85
        emitter.initial_velocity_min = 0.45
        emitter.initial_velocity_max = 1.6
        emitter.scale_amount_min = 0.75
        emitter.scale_amount_max = 1.5
        emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var fade := Gradient.new()
        fade.colors = PackedColorArray([Color(1, 1, 1, 0.52), Color(1, 1, 1, 0)])
        emitter.color_ramp = fade
        var growth := Curve.new()
        growth.add_point(Vector2(0, 0.22))
        growth.add_point(Vector2(1, 1))
        emitter.scale_amount_curve = growth
        add_child(emitter)
        smoke.append(emitter)


func _smoke_mesh() -> QuadMesh:
    var gradient := Gradient.new()
    gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
    var texture := GradientTexture2D.new()
    texture.width = 64
    texture.height = 64
    texture.gradient = gradient
    texture.fill = GradientTexture2D.FILL_RADIAL
    texture.fill_from = Vector2(0.5, 0.5)
    texture.fill_to = Vector2(1, 0.5)
    var material := StandardMaterial3D.new()
    material.albedo_texture = texture
    material.vertex_color_use_as_albedo = true
    material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    material.billboard_keep_scale = true
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    var mesh := QuadMesh.new()
    mesh.size = Vector2.ONE * 1.75
    mesh.material = material
    return mesh


func _physics_process(_delta: float) -> void:
    for i in 2:
        var amount := car.rear_slip[i]
        var normal := car.rear_normals[i]
        var point := car.rear_points[i] + normal * 0.012
        var active := amount > 0.025
        smoke[i].position = point + normal * 0.09
        smoke[i].color = Color(0.85, 0.88, 0.93, amount)
        smoke[i].emitting = active
        if not active:
            _drawing[i] = false
            continue
        if _drawing[i]:
            var path: Vector3 = point - _previous[i]
            var length := path.length()
            if length < MIN_SPACING:
                continue
            if length < MAX_SPACING:
                _mark(point, path, normal, amount)
        _previous[i] = point
        _drawing[i] = true


func _mark(point: Vector3, path: Vector3, normal: Vector3, amount: float) -> void:
    var side := normal.cross(path).normalized()
    var axes := Basis(side * WIDTH, normal, path + path.normalized() * 0.035)
    tracks.set_instance_transform(_next, Transform3D(axes, point - path * 0.5))
    tracks.set_instance_color(_next, Color(0.012, 0.012, 0.018, 0.8 * amount))
    tracks.visible_instance_count = mini(tracks.visible_instance_count + 1, CAPACITY)
    _next = (_next + 1) % CAPACITY
