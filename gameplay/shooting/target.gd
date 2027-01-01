extends Area3D

const RADIUS := 1.1
@export_range(1.0, 1000.0, 1.0) var health := 1.0
var remaining := 0.0
var _damage := 0.0


func _ready() -> void:
    collision_layer = 4
    collision_mask = 0
    monitoring = false
    var shape := CollisionShape3D.new()
    var disc := CylinderShape3D.new()
    disc.radius = RADIUS
    disc.height = 0.12
    shape.shape = disc
    shape.rotation.x = PI / 2
    add_child(shape)
    for i in 5:
        var mesh := CylinderMesh.new()
        mesh.top_radius = RADIUS - 0.22 * i
        mesh.bottom_radius = mesh.top_radius
        mesh.height = 0.08 + i * 0.009
        mesh.radial_segments = 32
        var mat := StandardMaterial3D.new()
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.albedo_color = [Color("142339"), Color.WHITE, Color("ef4832"), Color.WHITE, Color("ef4832")][i]
        mesh.material = mat
        var ring := MeshInstance3D.new()
        ring.mesh = mesh
        ring.rotation.x = PI / 2
        add_child(ring)


func receive_hit(damage: float, point: Vector3, _direction: Vector3) -> int:
    if remaining > 0:
        return 0
    _damage += damage
    if _damage < health:
        return 0
    _damage = 0.0
    remaining = 2.0
    visible = false
    collision_layer = 0
    var local := to_local(point)
    return 100 if Vector2(local.x, local.y).length() <= 0.22 else 50


func _physics_process(delta: float) -> void:
    if remaining > 0:
        remaining = maxf(0, remaining - delta)
        if remaining == 0:
            collision_layer = 4
            visible = true
