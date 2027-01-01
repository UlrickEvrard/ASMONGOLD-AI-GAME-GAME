extends "res://tests/shooting_test.gd"

const State := preload("res://gameplay/shooting/weapon_state.gd")
const Spec := preload("res://gameplay/shooting/weapon_spec.gd")
const Bolt := preload("res://gameplay/shooting/bolt.gd")


class ReleaseTrigger extends State:
    func set_trigger(pressed: bool) -> void:
        if not pressed:
            super.set_trigger(true)
            super.set_trigger(false)


class Receiver extends Area3D:
    var hits := 0
    var damage := 0.0
    var widest_angle := 0.0

    func receive_hit(amount: float, _point: Vector3, direction: Vector3) -> int:
        hits += 1
        damage += amount
        widest_angle = maxf(widest_angle, direction.angle_to(Vector3.FORWARD))
        return 0


func test_timing() -> void:
    var spec := Spec.new()
    spec.state_script = ReleaseTrigger
    var custom := State.create(spec)
    custom.set_trigger(true)
    check(custom.advance(0.1) == 0, "custom trigger can defer a shot")
    custom.set_trigger(false)
    check(custom.advance(0.1) == 1, "custom trigger can fire on release")
    spec.state_script = null
    var first := State.new(spec)
    var second := State.new(spec)
    first.set_trigger(true)
    check(first.advance(0.01) == 1 and first.advance(0.4) == 0, "semi-auto needs a new press")
    check(first.rounds == 29 and second.rounds == 30, "shared profile has independent magazines")
    first.set_trigger(false)
    first.set_trigger(true)
    first.set_trigger(false)
    check(first.advance(0.01) == 1, "press and release within one tick")
    first.reload()
    first.set_trigger(true)
    check(first.advance(0.2) == 0 and first.reload_left > 0, "reload blocks a shot")
    check(first.advance(1.3) == 0 and first.rounds == 30, "no delayed semi-auto shot on reload")

    spec.fire_mode = Spec.FireMode.AUTOMATIC
    spec.rounds_per_minute = 750.0
    for rate in [30, 60, 120]:
        var automatic := State.new(spec)
        automatic.set_trigger(true)
        var shots := 0
        for frame in rate * 2:
            shots += automatic.advance(1.0 / rate)
        check(shots == 25, "750 RPM for 2 seconds at %d Hz" % rate)
    spec.capacity = 2
    var small := State.new(spec)
    small.set_trigger(true)
    small.advance(0.01)
    small.advance(0.08)
    check(small.advance(0.08) == 0 and small.rounds == 0 and small.reload_left > 0,
            "empty automatic begins reloading")
    check(small.advance(spec.reload_seconds) == 1 and small.rounds == 1, "held auto resumes after reload")
    small.set_trigger(false)
    check(small.advance(0.3) == 0, "automatic stops on release")
    spec.fire_mode = Spec.FireMode.BURST
    var burst := State.new(spec)
    burst.set_trigger(true)
    burst.advance(0.01)
    burst.set_trigger(false)
    check(burst.advance(0.3) == 1 and burst.rounds == 0, "short magazine truncates burst")
    check(burst.advance(1.0) == 0 and burst.reload_left == 0, "no burst carries into next magazine")


func test_spread(gun) -> void:
    var receiver := Receiver.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(6, 6, 0.3)
    shape.shape = box
    receiver.add_child(shape)
    receiver.collision_layer = 4
    receiver.collision_mask = 0
    current_scene.add_child(receiver)
    receiver.position = Vector3(0, 1, -7)
    await ticks(2)
    var spec: Spec = gun.state.spec.duplicate()
    var origin := Transform3D(Basis.IDENTITY, Vector3(0, 1, 0))
    var exclude: RID = gun.car.get_rid()
    gun.emitter.shoot(spec, origin, origin.origin, exclude, false)
    check(receiver.hits == 8 and receiver.damage == 64, "all pellets deliver damage to a generic receiver")
    check(receiver.widest_angle > 0 and receiver.widest_angle <= deg_to_rad(spec.spread_degrees) + 0.0001,
            "directions stay within the configured cone")
    receiver.widest_angle = 0
    spec.aimed_spread_scale = 0
    gun.emitter.shoot(spec, origin, origin.origin, exclude, true)
    check(receiver.hits == 16 and receiver.widest_angle == 0, "zero aimed spread is precise")
    spec.range_m = 3
    gun.emitter.shoot(spec, origin, origin.origin, exclude, true)
    check(receiver.hits == 16, "range limits hits")
    receiver.queue_free()
    await ticks(5)


func run() -> void:
    test_timing()
    change_scene_to_file("res://gameplay/solo_room/solo_room.tscn")
    await scene_changed
    await ticks(60)
    var gun = current_scene.passenger
    tap(KEY_F)
    check(gun.slots.size() == 5 and gun.slot == 0 and gun.rounds == 6, "loadout starts with revolver")
    mouse(MOUSE_BUTTON_WHEEL_UP, true)
    check(gun.slot == 4, "wheel wraps from first to last slot")
    click()
    await ticks(3)
    check(gun.score == 0 and gun.rounds == 3 and gun.emitter.get_child(0) is Bolt,
            "launcher spawns a traveling bolt without immediate points")
    tap(KEY_2)
    await ticks(25)
    check(gun.score == 100 and gun.emitter.get_child_count() == 0, "bolt hits once after switching away")
    check(gun.rounds == 30 and gun.slot == 1, "number key equips automatic profile")
    mouse(MOUSE_BUTTON_LEFT, true)
    await ticks(18)
    check(gun.rounds == 26 and gun.recoil > 0, "holding trigger fires repeatedly with recoil")
    tap(KEY_3)
    await ticks(15)
    check(gun.rounds == 24 and gun.slots[1].rounds == 26, "switch cancels held fire")
    mouse(MOUSE_BUTTON_LEFT, false)
    click()
    await ticks(27)
    check(gun.rounds == 21, "tap completes exactly one three-shot burst")
    click()
    await ticks(8)
    check(gun.rounds == 21, "a click during the burst pause is discarded")
    mouse(MOUSE_BUTTON_LEFT, true)
    await ticks(35)
    check(gun.rounds == 18, "holding does not repeat a burst")
    mouse(MOUSE_BUTTON_LEFT, false)
    click()
    await ticks(2)
    tap(KEY_4)
    await ticks(15)
    check(gun.slots[2].rounds == 17, "holstering cancels unfinished burst")
    await test_spread(gun)
    click()
    await ticks(3)
    check(gun.rounds == 4, "eight pellets consume one shell")
    tap(KEY_R)
    tap(KEY_1)
    check(gun.rounds == 6 and gun.slots[3].reload_left > 0, "reload belongs to one slot")
    await ticks(145)
    tap(KEY_4)
    check(gun.rounds == 5 and gun.reload_left == 0, "holstered reload finishes")
    tap(KEY_2)
    mouse(MOUSE_BUTTON_LEFT, true)
    await ticks(3)
    tap(KEY_F)
    var saved: int = gun.rounds
    await ticks(25)
    tap(KEY_F)
    await ticks(10)
    check(gun.rounds == saved, "leaving passenger mode cancels automatic fire")
    mouse(MOUSE_BUTTON_LEFT, false)
    tap(KEY_5)
    look(0, -320)
    click()
    await ticks(5)
    check(gun.emitter.get_child_count() == 1, "missed bolt travels through the room")
    await ticks(140)
    check(gun.emitter.get_child_count() == 0, "missed bolt expires at maximum range")
    tap(KEY_2)
    mouse(MOUSE_BUTTON_LEFT, true)
    await ticks(4)
    gun.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    saved = gun.rounds
    await ticks(20)
    check(not gun.active and gun.rounds == saved, "focus loss releases trigger and exits passenger view")
    mouse(MOUSE_BUTTON_LEFT, false)
    tap(KEY_ESCAPE)
    await ticks(45)
    check(current_scene.name == "MainMenu", "weapon views and projectiles unload with the room")
    await finish()
