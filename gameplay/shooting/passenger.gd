extends Camera3D

const Target := preload("res://gameplay/shooting/target.gd")
const TargetCar := preload("res://gameplay/shooting/target_car.gd")
const Revolver := preload("res://gameplay/shooting/revolver.gd")
const CAPACITY := 6
const RELOAD_TIME := 1.25

@export var sensitivity := 0.0025
var car: RigidBody3D
var chase: Camera3D
var weapon := Revolver.new()
var overlay := Control.new()
var active := false
var aiming := false
var pending := false
var yaw := 0.0
var pitch := 0.0
var cooldown := 0.0
var reload_left := 0.0
var hit_time := 0.0
var rounds := CAPACITY
var score := 0
var reward := 0
var previous_mouse_mode := Input.MOUSE_MODE_VISIBLE


func setup(vehicle: RigidBody3D, outside: Camera3D, hud: CanvasLayer) -> void:
    car = vehicle
    chase = outside
    near = 0.025
    far = 1400
    # The placeholder coupe has an opaque shell and no cockpit.
    for part in car.find_children("*", "MeshInstance3D"):
        part.layers = 2
    set_cull_mask_value(2, false)
    add_child(weapon)
    weapon.hide()
    hud.add_child(overlay)
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    overlay.draw.connect(_draw_hud)
    overlay.hide()
    for point in [Vector3(0.43, 1.35, -22), Vector3(-7, 2, -30), Vector3(9, 2.8, -39),
            Vector3(19, 1.65, -5), Vector3(-18, 2, 4), Vector3(4, 2, 27)]:
        var target := Target.new()
        get_parent().add_child(target)
        target.position = point
        target.rotation.y = atan2(-point.x, -point.z)


func set_active(enabled: bool) -> void:
    if active == enabled:
        return
    active = enabled
    pending = false
    aiming = false
    weapon.visible = enabled
    overlay.visible = enabled
    if enabled:
        previous_mouse_mode = Input.mouse_mode
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
        yaw = 0
        pitch = 0
        _follow_car()
        make_current()
    else:
        Input.mouse_mode = previous_mouse_mode
        weapon.sound.stop()
        chase.make_current()


func _exit_tree() -> void:
    weapon.sound.stop()
    if active:
        Input.mouse_mode = previous_mouse_mode


func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT and active:
        set_active(false)


func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.physical_keycode == KEY_F:
            set_active(not active)
        elif active and event.physical_keycode == KEY_R:
            _reload()
        else:
            return
    elif active and event is InputEventMouseMotion:
        yaw = wrapf(yaw - event.screen_relative.x * sensitivity, -PI, PI)
        pitch = clampf(pitch - event.screen_relative.y * sensitivity, -1.32, 1.32)
    elif active and event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
            pending = cooldown <= 0 and reload_left <= 0
        elif event.button_index == MOUSE_BUTTON_RIGHT:
            aiming = event.pressed
    else:
        return
    get_viewport().set_input_as_handled()


func _reload() -> void:
    if reload_left <= 0 and rounds < CAPACITY:
        pending = false
        reload_left = RELOAD_TIME


func _follow_car() -> void:
    var axes := car.global_basis
    global_transform = Transform3D(axes * Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch),
            car.to_global(Vector3(0.43, 0.644, 0.08)))


func _physics_process(delta: float) -> void:
    cooldown = maxf(0, cooldown - delta)
    hit_time = maxf(0, hit_time - delta)
    if reload_left > 0:
        reload_left = maxf(0, reload_left - delta)
        if reload_left == 0:
            rounds = CAPACITY
    if active and pending:
        pending = false
        _follow_car()
        _fire()


func _process(delta: float) -> void:
    if active:
        _follow_car()
        fov = move_toward(fov, 49.0 if aiming else 76.0, delta * 190)
        weapon.animate(delta, aiming, reload_left / RELOAD_TIME)
        overlay.queue_redraw()


func _fire() -> void:
    if rounds == 0:
        _reload()
        return
    cooldown = 0.26
    rounds -= 1
    weapon.fire()
    var end := global_position - global_basis.z * 250
    var ray := PhysicsRayQueryParameters3D.create(global_position, end, 5, [car.get_rid()])
    ray.collide_with_areas = true
    var result := get_world_3d().direct_space_state.intersect_ray(ray)
    if not result.is_empty():
        end = result.position
        if result.collider is Target or result.collider is TargetCar:
            reward = result.collider.hit(end)
            score += reward
            hit_time = 0.22
    _tracer(end)


func _tracer(end: Vector3) -> void:
    var start := weapon.flash.global_position
    var distance := start.distance_to(end)
    if distance < 0.05:
        return
    var line := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.012, 0.012, distance)
    var paint := StandardMaterial3D.new()
    paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    paint.albedo_color = Color("ffcd68")
    mesh.material = paint
    line.mesh = mesh
    line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    get_parent().add_child(line)
    line.global_position = (start + end) / 2
    line.look_at(end, global_basis.y)
    line.create_tween().tween_callback(line.queue_free).set_delay(0.055)


func _draw_hud() -> void:
    var center := overlay.size / 2
    var gold := Color("ffbd51")
    for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
        var axis: Vector2 = direction.rotated(PI / 4 if hit_time > 0 else 0)
        overlay.draw_line(center + axis * 4, center + axis * 14, Color.BLACK, 5)
        overlay.draw_line(center + axis * 4, center + axis * 14, gold if hit_time > 0 else Color.WHITE, 2)
    var font := ThemeDB.fallback_font
    if hit_time > 0:
        overlay.draw_string(font, center + Vector2(18, -18), "+%d" % reward, 0, -1, 23, gold)
    var corner := overlay.size - Vector2(320, 104)
    overlay.draw_rect(Rect2(corner, Vector2(296, 80)), Color("101928ed"))
    var ammo := "%d / 6" % rounds
    if reload_left > 0:
        ammo = "RELOADING"
    elif rounds == 0:
        ammo = "R  RELOAD"
    overlay.draw_string(font, corner + Vector2(16, 32), ammo, 0, -1, 21, gold)
    overlay.draw_string(font, corner + Vector2(164, 32), "PTS  %d" % score, 0, -1, 21)
    overlay.draw_string(font, corner + Vector2(16, 61), "R   Reload      F   Chase camera", 0, -1, 16)
