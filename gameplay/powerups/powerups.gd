extends Node

const Drink := preload("res://gameplay/powerups/drink.gd")

signal applied(id: StringName)
signal expired(id: StringName)

class ActiveDrink:
    var definition: Drink
    var remaining: float

    func _init(drink: Drink) -> void:
        definition = drink
        remaining = drink.duration


var _active: Dictionary[StringName, ActiveDrink] = {}
var acceleration_multiplier := 1.0
var speed_multiplier := 1.0
var earnings_multiplier := 1.0


# The inventory removes a can only on success. A revive action validates its
# own target and returns true only after actually reviving the ally.
func consume(drink: Drink, try_revive: Callable = Callable()) -> bool:
    if drink == null or not drink.is_valid():
        return false
    if drink.effect == Drink.Effect.REVIVE:
        if not try_revive.is_valid() or try_revive.call() != true:
            return false
    else:
        _active[drink.id] = ActiveDrink.new(drink)
        _recalculate()
    applied.emit(drink.id)
    return true


func remaining(id: StringName) -> float:
    return _active[id].remaining if _active.has(id) else 0.0


func reward(base_amount: int) -> int:
    return roundi(base_amount * earnings_multiplier) if base_amount > 0 else base_amount


func _physics_process(delta: float) -> void:
    if _active.is_empty():
        return
    var ended: Array[StringName] = []
    for id in _active:
        _active[id].remaining -= delta
        if _active[id].remaining <= 0.000001:
            ended.append(id)
    _remove(ended)


func clear() -> void:
    _remove(_active.keys())


func _remove(ids: Array) -> void:
    if ids.is_empty():
        return
    for id in ids:
        _active.erase(id)
    _recalculate()
    for id in ids:
        expired.emit(id)


func _recalculate() -> void:
    # Strongest modifier wins per stat. Expiring restores any weaker effect.
    acceleration_multiplier = 1.0
    speed_multiplier = 1.0
    earnings_multiplier = 1.0
    for active in _active.values():
        var drink: Drink = active.definition
        acceleration_multiplier = maxf(acceleration_multiplier, drink.acceleration)
        speed_multiplier = maxf(speed_multiplier, drink.top_speed)
        earnings_multiplier = maxf(earnings_multiplier, drink.earnings)
