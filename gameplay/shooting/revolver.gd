extends "res://gameplay/shooting/weapon_view.gd"


func _build_model() -> void:
    var barrel_tip: Node3D = $Model/Oakwell/Muzzle
    flash.position = to_local(barrel_tip.global_position)
