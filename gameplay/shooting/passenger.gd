extends Camera3D

const SeatHands := preload("res://gameplay/hands/seat_hands.gd")
const Gesture := preload("res://gameplay/hands/hand_gesture.gd")
const Target := preload("res://gameplay/shooting/target.gd")
const Spec := preload("res://gameplay/shooting/weapon_spec.gd")
const State := preload("res://gameplay/shooting/weapon_state.gd")
const View := preload("res://gameplay/shooting/weapon_view.gd")
const Emitter := preload("res://gameplay/shooting/shot_emitter.gd")

@export var sensitivity := 0.0025
const Mount := preload("res://gameplay/vehicle/vehicle_mount.gd")
const LOCAL_PLAYER := 1
var vehicles: Mount
var seat: int:
    get: return vehicles.seat_of(LOCAL_PLAYER)
var seat_side: float:
    get: return -1.0 if seat in [Mount.Seat.DRIVER, Mount.Seat.REAR_LEFT] else 1.0
var armed: bool:
    get: return active and seat != Mount.Seat.DRIVER
var car: RigidBody3D
var chase: Camera3D
var hands := SeatHands.new()
var gestures: Array[Gesture]
var drinking := false
var weapon_ready: bool:
    get: return armed and not drinking and not hands.current
var emitter := Emitter.new()
var slots: Array[State] = []
var _views: Array[View] = []
var slot := -1
var state: State
var weapon: View
var rounds: int:
    get: return state.rounds
var reload_left: float:
    get: return state.reload_left
var overlay := Control.new()
var active := false
var driver_inside := true
var rest_pitch: float:
    get: return deg_to_rad(vehicles.rig.driver_pitch_degrees) if active and not armed else 0.0
var aiming := false
var yaw := 0.0
var pitch := 0.0
var recoil := 0.0
var hit_time := 0.0
var score := 0
var reward := 0
var previous_mouse_mode := Input.MOUSE_MODE_VISIBLE


func setup(vehicle: RigidBody3D, outside: Camera3D, hud: CanvasLayer, loadout: Array[Spec]) -> void:
    car = vehicle
    chase = outside
    add_child(hands)
    near = 0.025
    far = chase.far
    vehicles = car.get_node("Vehicles")
    vehicles.take_seat(LOCAL_PLAYER, Mount.Seat.DRIVER)
    set_cull_mask_value(2, false)
    car.get_parent().add_child(emitter)
    for spec in loadout:
        if spec:
            slots.append(State.create(spec))
    _views.resize(slots.size())
    equip(0)
    hud.add_child(overlay)
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    overlay.draw.connect(_draw_hud)
    overlay.hide()
    _change_view(true, Mount.Seat.DRIVER)
    for point in [Vector3(0.401, 1.153, -22), Vector3(-7, 2, -30), Vector3(9, 2.8, -39),
            Vector3(19, 1.65, -5), Vector3(-18, 2, 4), Vector3(4, 2, 27)]:
        var target := Target.new()
        car.get_parent().add_child(target)
        target.position = point
        target.rotation.y = atan2(-point.x, -point.z)


func equip(index: int) -> void:
    if index < 0 or index >= slots.size() or index == slot:
        return
    var next := slots[index]
    if not _views[index]:
        var scene := next.spec.view_scene
        var model := scene.instantiate() if scene else View.new()
        if not model is View:
            push_error("Weapon view must extend weapon_view.gd")
            model.free()
            return
        model.spec = next.spec
        add_child(model)
        _views[index] = model
    if weapon:
        state.cancel_trigger()
        weapon.stop()
        weapon.hide()
    slot = index
    state = next
    weapon = _views[index]
    weapon.visible = weapon_ready
    recoil = 0.0
    weapon.animate(0.0, aiming, reload_left / state.spec.reload_seconds)


func cancel_fire_and_aim() -> void:
    if state:
        state.cancel_trigger()
    aiming = false


func _sync_weapon() -> void:
    overlay.visible = weapon_ready
    if weapon:
        weapon.visible = weapon_ready


func set_drinking(enabled: bool) -> void:
    drinking = enabled
    cancel_fire_and_aim()
    hands.reset()
    _sync_weapon()


func _begin_gesture(key: Key) -> bool:
    for definition in gestures:
        if definition and definition.physical_key == key and hands.begin(definition):
            cancel_fire_and_aim()
            _sync_weapon()
            return true
    return false


func _change_view(inside: bool, target: int) -> void:
    if not weapon or not vehicles.take_seat(LOCAL_PLAYER, target):
        return
    if inside and not active:
        previous_mouse_mode = Input.mouse_mode
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    if target == Mount.Seat.DRIVER:
        driver_inside = inside
    hands.reset()
    active = inside
    vehicles.set_interior(inside)
    cancel_fire_and_aim()
    recoil = 0.0
    weapon.stop()
    _sync_weapon()
    if inside:
        yaw = -seat_side * 1.1 if seat >= Mount.Seat.REAR_LEFT else 0.0
        pitch = 0.0
        fov = 76.0 if armed else 75.8
        near = 0.025 if armed else 0.012
        _follow_car()
        make_current()
    else:
        Input.mouse_mode = previous_mouse_mode
        chase.make_current()


func _exit_tree() -> void:
    if weapon:
        weapon.stop()
    if active:
        Input.mouse_mode = previous_mouse_mode


func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT and active and not drinking:
        _change_view(false, Mount.Seat.DRIVER)


func _unhandled_input(event: InputEvent) -> void:
    if active and event is InputEventMouseMotion:
        yaw = wrapf(yaw - event.screen_relative.x * sensitivity, -PI, PI)
        pitch = clampf(pitch - event.screen_relative.y * sensitivity, -1.32, 1.32)
    elif drinking:
        return
    elif event is InputEventKey and not event.echo:
        var key: Key = event.physical_keycode
        if not event.pressed:
            hands.release(key)
            return
        if key == KEY_F:
            if armed:
                _change_view(driver_inside, Mount.Seat.DRIVER)
            else:
                _change_view(true, Mount.Seat.FRONT_RIGHT)
        elif key == KEY_B:
            _change_view(not active, Mount.Seat.DRIVER)
        elif key == KEY_C:
            var target := (seat + 1) % Mount.Seat.size() if active else Mount.Seat.DRIVER
            _change_view(true, target)
        elif active and _begin_gesture(key):
            get_viewport().set_input_as_handled()
            return
        elif weapon_ready and key == KEY_R:
            state.reload()
        elif weapon_ready and key >= KEY_1 and key <= KEY_9:
            equip(key - KEY_1)
        else:
            return
    elif weapon_ready and event is InputEventMouseButton:
        match event.button_index:
            MOUSE_BUTTON_LEFT:
                state.set_trigger(event.pressed)
            MOUSE_BUTTON_RIGHT:
                aiming = event.pressed
            MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
                if event.pressed:
                    var step := 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
                    equip(posmod(slot + step, slots.size()))
            _:
                return
    else:
        return
    get_viewport().set_input_as_handled()


func _follow_car() -> void:
    var vertical := clampf(rest_pitch + pitch + recoil, -1.48, 1.48)
    var axes := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, vertical)
    transform = Transform3D(axes, car.to_local(vehicles.rig.views[seat].global_position))


func _physics_process(delta: float) -> void:
    hit_time = maxf(0, hit_time - delta)
    # Holstered weapons keep reloading, but switching cancels their trigger.
    for item in slots:
        var shots := item.advance(delta)
        if item != state or not armed:
            continue
        var spec := item.spec
        var kick := deg_to_rad(spec.recoil_degrees)
        recoil = move_toward(recoil, 0.0, delta * kick / spec.recovery_seconds)
        if not weapon_ready:
            continue
        for i in shots:
            _follow_car()
            emitter.shoot(spec, global_transform, weapon.flash.global_position, car.get_rid(), aiming)
            weapon.fire()
            recoil = minf(recoil + kick, kick * 3.0)


func _process(delta: float) -> void:
    if not active:
        return
    _follow_car()
    if not drinking:
        var was_gesturing := hands.current != null
        hands.update_pose(null if armed else vehicles.rig.steering_wheel, delta)
        if was_gesturing and not hands.current:
            _sync_weapon()
    if armed:
        fov = move_toward(fov, state.spec.aim_fov if aiming else 76.0, delta * 190)
        weapon.animate(delta, aiming, reload_left / state.spec.reload_seconds)
        if weapon_ready:
            overlay.queue_redraw()


func award_points(points: int) -> void:
    score += points
    reward = reward + points if hit_time > 0 else points
    hit_time = 0.22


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
    var corner := overlay.size - Vector2(370, 132)
    overlay.draw_rect(Rect2(corner, Vector2(346, 108)), Color("101928ed"))
    var spec := state.spec
    var mode: String = ["SEMI", "AUTO", "BURST"][spec.fire_mode]
    var nameplate := "%d  %s    /    %s" % [slot + 1, spec.display_name, mode]
    overlay.draw_string(font, corner + Vector2(16, 25), nameplate, 0, 318, 17, gold)
    var ammo := "%d / %d" % [rounds, spec.capacity]
    if reload_left > 0:
        ammo = "RELOADING"
    elif rounds == 0:
        ammo = "R  RELOAD"
    overlay.draw_string(font, corner + Vector2(16, 60), ammo, 0, -1, 21, Color.WHITE)
    overlay.draw_string(font, corner + Vector2(192, 60), "PTS  %d" % score, 0, -1, 21)
    overlay.draw_string(font, corner + Vector2(16, 92), "Wheel   Switch     R   Reload     F   Exit", 0, -1, 16)
