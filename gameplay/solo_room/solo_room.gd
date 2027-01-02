extends Node3D

const MENU_PATH := "res://ui/main_menu/main_menu.tscn"
const Gesture := preload("res://gameplay/hands/hand_gesture.gd")
const Passenger := preload("res://gameplay/shooting/passenger.gd")
const DrinkSequence := preload("res://gameplay/powerups/drink_sequence.gd")
const Spec := preload("res://gameplay/shooting/weapon_spec.gd")

const SEAT_NAMES := ["Driver", "Front right", "Rear left", "Rear right"]
var switch_requested := false
var switch_warning := 0.0
@onready var vehicles := $Car/Vehicles

@export var gestures: Array[Gesture] = [preload("res://gameplay/hands/middle_finger.tres")]
@export var loadout: Array[Spec]
@onready var passenger := Passenger.new()

@onready var car := $Car


func _ready() -> void:
    %BackToMenu.pressed.connect(_return_to_menu)
    _build_pad()
    car.add_child(passenger)
    $Drinks.selector_opened.connect(passenger.cancel_fire_and_aim)
    $Drinks.drink_started.connect(_start_drink)
    passenger.gestures = gestures
    passenger.setup(car, $Camera3D, $HUD, loadout)
    passenger.emitter.hit_scored.connect(_score_hit)


func _start_drink(scene: PackedScene) -> void:
    var sequence := DrinkSequence.new()
    passenger.set_drinking(true)
    # In chase view the driver still drinks at the seat, without switching cameras.
    var anchor: Node3D = passenger if passenger.active else vehicles.rig.views[passenger.seat]
    sequence.name = "DrinkSequence"
    anchor.add_child(sequence)
    sequence.finished.connect(_finish_drink, CONNECT_ONE_SHOT)
    sequence.start(car, passenger.seat_side, scene)


func _finish_drink() -> void:
    passenger.set_drinking(false)
    $Drinks.finish_drink()


func _score_hit(base_points: int) -> void:
    # Resolve the player's bonus once at impact, including for shots still in flight.
    passenger.award_points($Drinks.effects.reward(base_points))


func _physics_process(delta: float) -> void:
    switch_warning = maxf(0.0, switch_warning - delta)
    if switch_requested:
        switch_requested = false
        if not $Drinks.drinking and not $Drinks.choosing:
            var changed: bool = vehicles.switch_to((vehicles.index + 1) % vehicles.catalog.size())
            switch_warning = 0.0 if changed else 2.0
    var hint := "V  Switch car" if switch_warning == 0.0 else "Stop in a clear area"
    $HUD/Panel/Vehicle.text = "%s   /   %s   ·   C  Seat   ·   %s" % [
            vehicles.rig.display_name, SEAT_NAMES[passenger.seat], hint]

    # Physical W/A are Z/Q on an AZERTY keyboard.
    var drive := int(Input.is_physical_key_pressed(KEY_W)) - int(Input.is_physical_key_pressed(KEY_S))
    var turn := int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A))
    car.set_controls(drive, turn, Input.is_physical_key_pressed(KEY_SPACE), Input.is_physical_key_pressed(KEY_H))
    var gauges = vehicles.rig.gauges
    var gear := "R" if gauges.gear < 0 else "D%d" % gauges.gear
    $HUD/Panel/Title.text = "%d km/h   %s   %d RPM" % [
            roundi(car.speed_kmh()), gear, roundi(gauges.rpm / 10.0) * 10]
    if $Drinks.drinking:
        $HUD/Panel/Status.text = "Drinking   /   Steering available"
    elif passenger.hands.current:
        $HUD/Panel/Status.text = "Release to finish gesture"
    elif passenger.active and not passenger.armed:
        $HUD/Panel/Status.text = "B  Chase   /   F  Shoot   /   R  Reset"
    else:
        $HUD/Panel/Status.text = "LMB  Fire   /   RMB  Aim" if passenger.active else "B  Cockpit   /   F  Shoot   /   R  Reset"


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        _return_to_menu()
    elif event is InputEventKey and event.pressed and not event.echo:
        if $Drinks.drinking or $Drinks.choosing:
            return
        if event.physical_keycode == KEY_V:
            switch_requested = true
        elif not passenger.armed and event.physical_keycode == KEY_R:
            passenger.yaw = 0.0
            passenger.pitch = 0.0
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
        # A solid box avoids catching the longer nose on a triangle edge.
        var barrier := StaticBody3D.new()
        var collision := CollisionShape3D.new()
        var box := BoxShape3D.new()
        box.size = wall.size
        collision.shape = box
        barrier.add_child(collision)
        wall.add_child(barrier)
        add_child(wall)
