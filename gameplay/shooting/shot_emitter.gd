extends Node3D

signal hit_scored(points: int)

const Spec := preload("res://gameplay/shooting/weapon_spec.gd")
const HIT_MASK := 1 | 4
var _rng := RandomNumberGenerator.new()
var _tracer_mesh := BoxMesh.new()


func _ready() -> void:
    var paint := StandardMaterial3D.new()
    paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    paint.albedo_color = Color("ffcd68")
    _tracer_mesh.material = paint


func shoot(spec: Spec, aim: Transform3D, muzzle: Vector3, exclude: RID, aiming: bool) -> void:
    var spread := deg_to_rad(spec.spread_degrees)
    if aiming:
        spread *= spec.aimed_spread_scale
    for i in spec.pellets:
        var direction := aim.basis * _sample_cone(spread)
        var end := aim.origin + direction * spec.range_m
        var result := trace(aim.origin, end, exclude)
        if not result.is_empty():
            end = result.position
        if spec.projectile_scene:
            # The crosshair supplies a destination only. Damage waits for actual contact.
            var projectile := spec.projectile_scene.instantiate()
            if not projectile is Node3D or not projectile.has_method("launch"):
                push_error("Projectile scene must be a Node3D with launch()")
                projectile.free()
                return
            add_child(projectile)
            projectile.global_position = muzzle
            projectile.launch(muzzle.direction_to(end), spec, exclude, self)
        else:
            resolve(result, spec.damage, direction)
            _tracer(muzzle, end)


func _sample_cone(angle: float) -> Vector3:
    if angle <= 0:
        return Vector3.FORWARD
    var z := _rng.randf_range(cos(angle), 1.0)
    var radius := sqrt(maxf(0.0, 1.0 - z * z))
    var azimuth := _rng.randf_range(0.0, TAU)
    return Vector3(radius * cos(azimuth), radius * sin(azimuth), -z)


func trace(start: Vector3, end: Vector3, exclude: RID) -> Dictionary:
    var ray := PhysicsRayQueryParameters3D.create(start, end, HIT_MASK, [exclude])
    ray.collide_with_areas = true
    return get_world_3d().direct_space_state.intersect_ray(ray)


func resolve(result: Dictionary, damage: float, direction: Vector3) -> void:
    if result.is_empty() or not result.collider.has_method("receive_hit"):
        return
    var points: int = result.collider.receive_hit(damage, result.position, direction)
    if points > 0:
        hit_scored.emit(points)


func _tracer(start: Vector3, end: Vector3) -> void:
    var distance := start.distance_to(end)
    if distance < 0.05:
        return
    var line := MeshInstance3D.new()
    line.mesh = _tracer_mesh
    line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(line)
    line.global_position = (start + end) / 2
    var up := Vector3.RIGHT if absf(start.direction_to(end).y) > 0.99 else Vector3.UP
    line.look_at(end, up)
    line.scale = Vector3(0.012, 0.012, distance)
    line.create_tween().tween_callback(line.queue_free).set_delay(0.055)
