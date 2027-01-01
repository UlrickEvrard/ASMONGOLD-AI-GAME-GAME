extends Node3D

const Spec := preload("res://gameplay/shooting/weapon_spec.gd")
const Emitter := preload("res://gameplay/shooting/shot_emitter.gd")

@export_range(1.0, 1000.0, 1.0, "suffix:m/s") var speed := 80.0
var _emitter: Emitter
var _direction: Vector3
var _exclude: RID
var _remaining: float
var _damage: float


func launch(direction: Vector3, spec: Spec, exclude: RID, emitter: Emitter) -> void:
    _emitter = emitter
    _direction = direction
    _exclude = exclude
    _remaining = spec.range_m
    _damage = spec.damage


func _physics_process(delta: float) -> void:
    # Sweep the full step, including the final partial step at maximum range.
    var step := minf(speed * delta, _remaining)
    var end := global_position + _direction * step
    var result := _emitter.trace(global_position, end, _exclude)
    if not result.is_empty():
        _emitter.resolve(result, _damage, _direction)
        queue_free()
        return
    global_position = end
    _remaining -= step
    if _remaining <= 0:
        queue_free()
