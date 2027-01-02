extends Resource

## A held right-hand gesture shared by all seats. Offsets are in camera space.
@export var physical_key: Key = KEY_NONE
@export var pose: StringName
@export var view_transform := Transform3D(
        Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), Vector3(0.085, -0.12, -0.25))
@export_range(0.05, 2.0, 0.01) var transition_seconds := 0.26
