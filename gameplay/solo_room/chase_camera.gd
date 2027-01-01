extends Camera3D

@onready var car: RigidBody3D = $"../Car"
var heading := Vector3.BACK


func _process(delta: float) -> void:
    var back := car.global_basis.z.slide(Vector3.UP)
    if back.length_squared() > 0.01:
        var angle := heading.signed_angle_to(back.normalized(), Vector3.UP)
        heading = heading.rotated(Vector3.UP, angle * (1.0 - exp(-6.0 * delta)))
    var target := car.global_position
    global_position = target + heading * 8.0 + Vector3.UP * 3.8
    look_at(target + Vector3.UP * 0.6 - heading * 3.0)
