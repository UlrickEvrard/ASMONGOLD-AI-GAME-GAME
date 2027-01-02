extends SceneTree

const Hand := preload("res://gameplay/hands/floating_hand.gd")
const CanHands := preload("res://gameplay/powerups/can_hands.gd")
var failures := 0


func _initialize() -> void:
    run.call_deferred()


func check(ok: bool, label: String) -> void:
    print("PASS " if ok else "FAIL ", label)
    if not ok:
        failures += 1


func tip(hand: Hand, finger: String) -> Vector3:
    var bone := hand.skeleton.find_bone(finger + "_Tip")
    return hand.skeleton.get_bone_global_pose(bone).origin


func key(code: Key, pressed: bool) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = code
    event.pressed = pressed
    Input.parse_input_event(event)
    Input.flush_buffered_events()


func tap(code: Key) -> void:
    key(code, true)
    key(code, false)


# Every directed edge must have exactly one reverse edge, including the wrist cap.
func closed_surface(mesh: ArrayMesh) -> bool:
    var data := mesh.surface_get_arrays(0)
    var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
    var edges := {}
    for i in range(0, indices.size(), 3):
        for j in 3:
            var edge := Vector2i(indices[i + j], indices[i + (j + 1) % 3])
            if edge.x == edge.y or edges.has(edge):
                return false
            edges[edge] = true
    for edge: Vector2i in edges:
        if not edges.has(Vector2i(edge.y, edge.x)):
            return false
    return data[Mesh.ARRAY_VERTEX].size() - edges.size() / 2 + indices.size() / 3 == 2


func check_rig(hand: Hand) -> void:
    var sk := hand.skeleton
    check(sk.get_bone_count() == 21 and sk.find_bone("Wrist") == 0, hand.name + " rig")
    var mesh := sk.get_child(0) as MeshInstance3D
    var material := mesh.material_override as ShaderMaterial
    check(mesh.skin.get_bind_count() == 21 and material.shader == preload("res://gameplay/hands/skin.gdshader"),
            hand.name + " matte cel shading")
    var outline := material.next_pass as ShaderMaterial
    check(outline and outline.shader == preload("res://gameplay/hands/outline.gdshader")
            and not outline.next_pass, hand.name + " single silhouette pass")
    check(mesh.mesh.get_surface_count() == 1 and closed_surface(mesh.mesh),
            hand.name + " closed mesh from wrist to fingertips")
    var colors: PackedColorArray = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
    check(not colors.is_empty() and colors.count(colors[0]) == colors.size(), hand.name + " single tint")
    hand.pose(&"Fist")
    var closed := tip(hand, "Middle")
    hand.pose(&"MiddleFinger")
    check(tip(hand, "Middle").y > closed.y + 0.1 and tip(hand, "Ring").y < 0.085,
            hand.name + " independent middle finger")
    hand.pose(&"Firearm")
    var start := tip(hand, "Index")
    var stable := tip(hand, "Ring")
    hand.pose(&"Trigger")
    check(start.distance_to(tip(hand, "Index")) > 0.01 and stable.is_equal_approx(tip(hand, "Ring")),
            hand.name + " isolated trigger pull")
    hand.pose(&"Wheel")


func look_at_angle(camera, yaw: float, pitch: float) -> void:
    var motion := InputEventMouseMotion.new()
    motion.screen_relative = Vector2(camera.yaw - yaw, camera.pitch - pitch) / camera.sensitivity
    root.push_input(motion)
    await process_frame
    await process_frame


func check_moving_gesture(camera, wheel: Node3D) -> void:
    var hands = camera.hands
    var max_step := 0.0
    var regripped := true
    for side in [-1, 1]:
        for steering in [-1.0, 0.0, 1.0]:
            wheel.rotation.z = steering
            hands.update_pose(wheel, 0.0)
            var grip: Transform3D = hands.right.transform
            for frame in 41:
                var last: Quaternion = hands.right.basis.get_rotation_quaternion()
                var t := frame / 40.0
                camera.yaw = side * PI * 0.5 * t
                camera.pitch = -camera.rest_pitch * t
                camera._follow_car()
                if frame == 0:
                    hands.begin(camera.gestures[0])
                elif frame == 21:
                    hands.release(KEY_G)
                hands.update_pose(wheel, 1.0 / 60.0)
                max_step = maxf(max_step, last.angle_to(hands.right.basis.get_rotation_quaternion()))
            regripped = regripped and grip.is_equal_approx(hands.right.transform)
    check(max_step < deg_to_rad(30.0), "turning toward either window during the gesture never flips the wrist")
    check(regripped, "release follows the current steering angle")
    wheel.rotation.z = 0.0


func check_passengers(camera) -> void:
    var hands = camera.hands
    for seat in [1, 2, 3]:
        tap(KEY_C)
        var weapon = camera.weapon
        var ammo: int = camera.rounds
        key(KEY_G, true)
        for i in 20:
            await process_frame
        check(camera.seat == seat and hands.right.is_visible_in_tree() and not hands.left.visible
                and tip(hands.right, "Middle").y > 0.17, "passenger %d raises the middle finger" % seat)
        await look_at_angle(camera, -camera.seat_side * 1.5, 0.25)
        var local_hand: Transform3D = camera.global_transform.affine_inverse() * hands.right.global_transform
        check(local_hand.is_equal_approx(camera.gestures[0].view_transform),
                "passenger %d gesture follows the gaze" % seat)
        var press := InputEventMouseButton.new()
        for button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_DOWN]:
            press.button_index = button
            press.pressed = true
            root.push_input(press)
            press.pressed = false
            root.push_input(press)
        tap(KEY_2)
        await physics_frame
        await physics_frame
        check(not weapon.visible and not camera.overlay.visible and not camera.aiming
                and camera.rounds == ammo and camera.weapon == weapon and hands.current != null,
                "passenger %d cannot shoot, aim or switch while gesturing" % seat)
        key(KEY_G, false)
        for i in 20:
            await process_frame
        check(weapon.visible and camera.overlay.visible and not hands.visible and camera.rounds == ammo,
                "passenger %d gets the same weapon back" % seat)
    tap(KEY_C)


func check_extra_gesture(camera) -> void:
    var custom := preload("res://gameplay/hands/hand_gesture.gd").new()
    custom.physical_key = KEY_T
    custom.pose = &"Point"
    custom.transition_seconds = 0.1
    camera.gestures.append(custom)
    tap(KEY_F)
    tap(KEY_2)
    var held := InputEventMouseButton.new()
    held.button_index = MOUSE_BUTTON_LEFT
    held.pressed = true
    root.push_input(held)
    for i in 8:
        await physics_frame
    var ammo: int = camera.rounds
    key(KEY_T, true)
    for i in 10:
        await process_frame
    var hand = camera.hands.right
    check(camera.hands.current == custom and tip(hand, "Index").y > 0.15 and tip(hand, "Middle").y < 0.1,
            "a second binding raises the configured finger at its own speed")
    key(KEY_T, false)
    for i in 20:
        await process_frame
    check(ammo < 30 and camera.rounds == ammo and camera.weapon.visible,
            "automatic fire stops and stays stopped after the gesture")
    held.pressed = false
    root.push_input(held)
    key(KEY_G, true)
    await process_frame
    tap(KEY_F)
    key(KEY_G, false)
    camera.gestures.pop_back()
    check(not camera.hands.current and not camera.weapon.visible, "seat change clears a held gesture")


func run() -> void:
    change_scene_to_file("res://gameplay/solo_room/solo_room.tscn")
    await scene_changed
    for i in 10:
        await process_frame
    var camera = current_scene.passenger
    var hands = camera.hands
    check(hands.is_visible_in_tree() and not camera.weapon.visible, "only driving hands at spawn")
    check_rig(hands.left)
    check_rig(hands.right)
    var wheel = current_scene.vehicles.rig.steering_wheel
    var rest: Transform3D = hands.right.transform
    wheel.rotation.z = 0.6
    hands.update_pose(wheel, 0.0)
    check(hands.right.position.distance_to(rest.origin) > 0.07, "hand follows steering")
    wheel.rotation.z = 0
    key(KEY_G, true)
    for i in 22:
        await process_frame
    check(hands.gesture > 0.99 and tip(hands.right, "Middle").y > 0.17, "G raises the right hand")
    var raised: Transform3D = camera.global_transform.affine_inverse() * hands.right.global_transform
    check(raised.basis.z.dot(Vector3.FORWARD) > 0.99 and raised.basis.y.dot(Vector3.UP) > 0.99,
            "back of hand faces the gaze with the finger upright")
    var left_grip: Transform3D = hands.left.transform
    for direction in [-1, 1]:
        var yaw: float = direction * PI / 2.0
        await look_at_angle(camera, yaw, -camera.rest_pitch)
        var toward_window: Vector3 = current_scene.car.global_basis.x * -direction
        check(hands.right.global_basis.z.dot(toward_window) > 0.99,
                "gesture faces the side window %d" % direction)
        var finger: Vector3 = hands.right.to_global(tip(hands.right, "Middle"))
        check(camera.is_position_in_frustum(finger) and camera.is_position_in_frustum(hands.right.global_position),
                "gesture stays in frame %d" % direction)
        await look_at_angle(camera, yaw, 0.12)
        var local_hand: Transform3D = camera.global_transform.affine_inverse() * hands.right.global_transform
        check(local_hand.is_equal_approx(raised), "hand follows camera pitch and yaw %d" % direction)
    check(hands.left.transform.is_equal_approx(left_grip), "looking around keeps the left hand on the wheel")
    key(KEY_G, false)
    for i in 22:
        await process_frame
    check(hands.right.transform.is_equal_approx(rest), "release regrips the rim")
    check_moving_gesture(camera, wheel)
    await look_at_angle(camera, 0.0, 0.0)
    await check_passengers(camera)
    tap(KEY_F)
    check(not hands.visible and camera.weapon.trigger_hand.is_visible_in_tree(), "switch to revolver")
    var gun = camera.weapon
    var index: Vector3 = gun.to_local(gun.trigger_hand.to_global(tip(gun.trigger_hand, "Index")))
    check(index.distance_to(Vector3(0, -0.034, -0.066)) < 0.01, "index reaches the trigger")
    gun.fire()
    gun.animate(0, false, 0)
    check(tip(gun.trigger_hand, "Index").y < 0.14, "shot curls the index")
    tap(KEY_2)
    check(camera.weapon.get_node("LeftHand").is_visible_in_tree() and not gun.is_visible_in_tree(),
            "two-handed weapon uses support hand")
    tap(KEY_F)
    for i in 2:
        await process_frame
    await check_extra_gesture(camera)
    camera.set_drinking(true)
    check(not hands.visible and not camera.weapon.visible, "drinks hide both previous grips")
    for side in [-1.0, 1.0]:
        var pair := CanHands.new()
        current_scene.add_child(pair)
        pair.build(side)
        var ring := Vector3(0, 0.075, -0.016)
        pair.pose(Transform3D.IDENTITY, 0.5, 2.55, ring)
        var contact := pair.opener.transform * tip(pair.opener, "Index")
        check(pair.palm.side == side and contact.distance_to(ring) < 0.008, "tab contact %d" % side)
        pair.pose(Transform3D.IDENTITY, 2.7, 2.55, ring)
        check(tip(pair.palm, "Index").y > 0.15 and not pair.opener.visible, "release %d" % side)
        pair.free()
    camera.set_drinking(false)
    tap(KEY_V)
    for i in 3:
        await physics_frame
    key(KEY_G, true)
    for i in 20:
        await process_frame
    check(not current_scene.vehicles.rig.steering_wheel and hands.right.is_visible_in_tree()
            and not hands.left.visible, "driver can gesture in a car without an animated wheel")
    key(KEY_G, false)
    tap(KEY_B)
    check(not hands.visible, "chase hides driving hands")
    tap(KEY_ESCAPE)
    # Let the real-time audio mixer finish retiring the test shot.
    var deadline := Time.get_ticks_msec() + 200
    while Time.get_ticks_msec() < deadline:
        OS.delay_msec(8)
        await process_frame
    quit(1 if failures else 0)
