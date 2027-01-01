extends Node3D

const MENU_PATH := "res://ui/main_menu/main_menu.tscn"
const Passenger := preload("res://gameplay/shooting/passenger.gd")
const TargetCar := preload("res://gameplay/shooting/target_car.gd")
@onready var passenger := Passenger.new()

@onready var car := $Car


func _ready() -> void:
    %BackToMenu.pressed.connect(_return_to_menu)
    _build_pad()
    for side in [-1.0, 1.0]:
        var target := TargetCar.new(car, side)
        target.name = "LeftTargetCar" if side < 0 else "RightTargetCar"
        add_child(target)
    add_child(passenger)
    passenger.setup(car, $Camera3D, $HUD)


func _physics_process(_delta: float) -> void:
    # Physical W/A are Z/Q on an AZERTY keyboard.
    var drive := int(Input.is_physical_key_pressed(KEY_W)) - int(Input.is_physical_key_pressed(KEY_S))
    var turn := int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A))
    car.set_controls(drive, turn, Input.is_physical_key_pressed(KEY_SPACE), Input.is_physical_key_pressed(KEY_H))
    $HUD/Panel/Title.text = "%d km/h" % roundi(car.speed_kmh())
    $HUD/Panel/Status.text = "LMB  Fire   /   RMB  Aim" if passenger.active else "F  Shoot   /   R  Reset   /   H  Horn"


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        _return_to_menu()
    elif not passenger.active and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
        car.request_reset()


func _return_to_menu() -> void:
    if get_tree().change_scene_to_file(MENU_PATH) != OK:
        push_error("Could not return to the main menu.")


func _build_pad() -> void:
    # A single batch of painted lines gives a sense of motion on flat asphalt.
    var lines := MultiMeshInstance3D.new()
    var stripe := BoxMesh.new()
    stripe.size = Vector3(0.13, 0.005, 1200)
    var paint := StandardMaterial3D.new()
    paint.albedo_color = Color(0.56, 0.58, 0.6)
    stripe.material = paint
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.mesh = stripe
    batch.instance_count = 120
    for i in 60:
        var distance := -590.0 + i * 20
        batch.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(distance, 0, 0)))
        batch.set_instance_transform(i + 60, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0.001, distance)))
    lines.multimesh = batch
    add_child(lines)

    for direction in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
        var wall := CSGBox3D.new()
        wall.size = Vector3(1, 1.5, 1200) if direction.x else Vector3(1200, 1.5, 1)
        wall.position = direction * 599.5 + Vector3.UP * 0.75
        wall.use_collision = true
        add_child(wall)
