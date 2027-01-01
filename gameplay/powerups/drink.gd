extends Resource

# Shared definition. All mutable state belongs to the player consuming it.
enum Effect { TIMED, REVIVE }

@export var id: StringName
@export var display_name: String
@export var preview: Texture2D
@export var can_scene: PackedScene
@export var effect := Effect.TIMED
@export_range(0.1, 120.0, 0.1) var duration := 10.0
@export_range(1.0, 4.0, 0.05) var acceleration := 1.0
@export_range(1.0, 4.0, 0.05) var top_speed := 1.0
@export_range(1.0, 10.0, 0.1) var earnings := 1.0


func is_valid() -> bool:
    if id.is_empty() or display_name.strip_edges().is_empty():
        return false
    if effect == Effect.REVIVE:
        return true
    return effect == Effect.TIMED and is_finite(duration) and duration > 0.0 \
        and acceleration >= 1.0 and acceleration <= 4.0 \
        and top_speed >= 1.0 and top_speed <= 4.0 \
        and earnings >= 1.0 and earnings <= 10.0
