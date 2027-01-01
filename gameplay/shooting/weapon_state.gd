class_name WeaponState
extends RefCounted

const Spec := preload("res://gameplay/shooting/weapon_spec.gd")
const EPSILON := 0.000001

var spec: Spec
var rounds: int
var reload_left := 0.0
var cooldown := 0.0
var _held := false
var _queued := false
var _burst_left := 0


static func create(definition: Spec) -> WeaponState:
    var script := definition.state_script
    while script:
        if script == WeaponState:
            return definition.state_script.new(definition)
        script = script.get_base_script()
    if definition.state_script:
        push_warning("Invalid state script for %s. Using default trigger." % definition.display_name)
    return WeaponState.new(definition)


func _init(definition: Spec) -> void:
    spec = definition
    rounds = spec.capacity


func set_trigger(pressed: bool) -> void:
    # Preserve a short click even when both edges arrive between physics frames.
    if pressed and not _held and cooldown <= 0 and reload_left <= 0 and _burst_left == 0:
        _queued = true
    _held = pressed


func cancel_trigger() -> void:
    _held = false
    _queued = false
    _burst_left = 0


func reload() -> void:
    if reload_left > 0 or rounds == spec.capacity:
        return
    _queued = false
    _burst_left = 0
    reload_left = spec.reload_seconds


# Return the number of rounds fired, independent of input devices and rendering.
func advance(delta: float) -> int:
    var automatic := spec.fire_mode == Spec.FireMode.AUTOMATIC and _held
    if reload_left > 0:
        reload_left = maxf(0.0, reload_left - delta)
        cooldown = maxf(0.0, cooldown - delta)
        if reload_left > EPSILON:
            return 0
        reload_left = 0.0
        rounds = spec.capacity
    elif cooldown > 0:
        cooldown -= delta

    # Carry fractional intervals across consecutive shots. Never bank idle time.
    var shots := 0
    while cooldown <= EPSILON and (_queued or automatic or _burst_left > 0):
        if rounds <= 0:
            reload()
            break
        if _queued and spec.fire_mode == Spec.FireMode.BURST:
            _burst_left = spec.burst_size
        _queued = false
        rounds -= 1
        shots += 1
        cooldown += 60.0 / maxf(spec.rounds_per_minute, 1.0)
        if _burst_left > 0:
            _burst_left -= 1
            if _burst_left == 0 or rounds == 0:
                _burst_left = 0
                cooldown += spec.burst_pause
    if cooldown <= EPSILON:
        cooldown = 0.0
    return shots
