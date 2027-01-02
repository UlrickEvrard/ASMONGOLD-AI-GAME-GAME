# Co-op Drive

Working title for an independent online arcade driving game for 2–5 players.
This build contains a local menu. Create Room and Join Room display placeholder
messages. Solo Test opens an offline test scene without waiting for other players. No network connection is made.

## Run

1. Open Godot 4.7.2 (standard edition) and import `project.godot` from the repository root.
2. Press **F5** to launch the project using the Compatibility renderer.
3. Choose **Create Room** or **Join Room** and check the message below the buttons.
4. Choose **Solo Test** to enter a 1.2 km square of flat desert sand.
   The distant sandstone mesas are scenery outside the driving area.
   Use **Back to Menu** or Escape to return.

## Solo controls

| QWERTY | AZERTY | Action |
| --- | --- | --- |
| W | Z | Accelerate |
| S | S | Brake, then reverse |
| A / D | Q / D | Steer |
| Space | Space | Steer and slide with minimal braking for 2 s. Keep holding to ramp up braking over the next 1.5 s. Use S for immediate braking. |
| H | H | Hold the horn |
| E | E | Open or close the energy drink selector |
| G | G | Hold to raise the middle finger in any first-person seat. Look around to aim it. Release to return to the wheel or weapon. |
| V | V | Change vehicle when stopped in a clear area |
| B | B | Toggle driver cockpit and chase view |
| C | C | Cycle cockpit seats (driver, front right, rear left, rear right) |
| F | F | Jump to front right or return to the last driver view |
| Mouse | Mouse | Look around inside the car |
| Left click | Left click | Fire, hold for automatic fire |
| 1–5 / Wheel | 1–5 / Wheel | Select a weapon in passenger view |
| Right click | Right click | Hold to zoom |
| R | R | Reload in passenger view, reset the vehicle and view as driver |
| Esc | Esc | Return to the menu |

### Shooting range

Press **F** at spawn to face the nearest bullseye. You can still drive with
the keyboard. Use the physical number row or scroll the wheel to switch.
The HUD shows the current weapon, trigger mode and ammunition.

| Slot | Test profile | Behaviour |
| --- | --- | --- |
| 1 | Revolver | Six shots, one per click |
| 2 | Auto Carbine | Hold to fire at 750 RPM |
| 3 | Burst Rifle | Three shots per press, then a short pause |
| 4 | Scattergun | Eight pellets per shell |
| 5 | Bolt Launcher | A visible projectile with travel time |

Use **R** to reload or fire again when empty. Held automatic fire resumes
after a reload. Switching weapons or leaving passenger view cancels held fire
and unfinished bursts. Reloads continue in the background. Spare ammunition
is unlimited for testing.

Six targets award 100 points for a bullseye and 50 for an outer hit.
They return after two seconds and do not block cars. Shots ignore the
player's own car. Score and ammunition last
until you leave Solo Test. The prototype is local only.

### Adding a weapon

1. Duplicate a profile in `gameplay/shooting/weapons/` and open the new
   `.tres` in the Inspector. Select the trigger mode, RPM, magazine size,
   reload duration, damage per pellet, range, spread, zoom and recoil.
2. Open `gameplay/solo_room/solo_room.tscn`. On **SoloRoom**, append the
   profile to **Loadout**. Order sets the slots. The wheel reaches every
   slot, and number keys select the first nine.
3. Run **Solo Test** and press **F**. Each slot has a separate
   `WeaponState`, even when multiple slots share the same `WeaponSpec`.

The following extensions are optional. All script paths below are relative
to `gameplay/shooting/`.

- **View Scene** accepts a Node3D with `weapon_view.gd` and an assigned
  **Muzzle** Marker3D. For custom animation, extend the view as in
  `revolver.gd`. An empty slot uses a simple model with the profile accent.
  **Shot Sound** can replace the temporary sound.
- **State Script** accepts a subclass of `weapon_state.gd`. Override
  `set_trigger(pressed)`, `cancel_trigger()`, `reload()` or `advance(delta)`
  for special rules. Return the number of shots fired from `advance`.
  Keep per-player state off the shared profile.
- **Projectile Scene** defaults to instant ray hits. Assign a Node3D scene
  implementing `launch(direction, spec, exclude, emitter)` to control flight.
  See `bolt.gd` for swept collisions, range and cleanup. The emitter lives
  in the room so a shot can land after a weapon switch.
- Damageable colliders on layers 1 or 3 implement
  `receive_hit(damage, point, direction) -> int` and return awarded points,
  or zero for no score. The range targets have one health point by default.

### Vehicles and seats

The 72 starts in the driver cockpit. Press **B** for the chase camera.
The tachometer and HUD simulate a three-speed automatic with an 800 RPM idle.
Light throttle shifts earlier. At full throttle the upshifts are at 76 and
152 km/h. The HUD shows D1, D2, D3 or R. The console selector follows D and R.
These instruments read the signed forward speed and smoothed pedal input
without changing acceleration, braking or steering.

Passengers can shoot. In Solo Test, driving stays available from all four
seats. The original coupe is available for testing swaps and hides its
opaque shell in first person. Switching keeps the same physics body,
seat assignments, weapons, score and active effects.

To add a vehicle, append a PackedScene to **Car > Vehicles > Catalog** in
`gameplay/vehicle/car.tscn`. The first entry is the default.

- Use a Node3D with `vehicle_rig.gd` or a subclass. Set display name,
  hull size and wheel radius in metres. Face -Z with the origin on the
  ground between the axles. Use the existing chassis wheelbase (2.9 m).
- Add four wheel meshes named `Wheel_FL`, `Wheel_FR`, `Wheel_RL` and
  `Wheel_RR`. Center each on its own unrotated parent hub in model space.
- Supply a `Seat_` and a `View_` marker for each suffix in
  `Driver`, `Passenger`, `RearLeft`, `RearRight`. The first anchors a
  character and the second positions the camera and drink sequence.
- Each vehicle tracks positive player IDs locally via `take_seat`,
  `seat_of` and `leave`. Occupied seats reject other players. Network
  synchronization is pending.

### Floating hands

The left and right GLBs in `gameplay/hands` each contain one skinned mesh,
a wrist, three joints per digit and five fingertip markers. The local +Y
axis points along the fingers and +Z faces the back of the hand. Both
models have a single closed surface from the wrist to all five fingertips.
A soft cel shadow and a thin warm outline separate the fingers without
adding highlights. Adjust `width_pixels` in `gameplay/hands/outline.gdshader`
to change the line weight at 720p. It scales up to twice that width.

The embedded clips are `Spread`, `Wheel`, `Can`, `Firearm`, `Trigger`,
`Point`, `Fist` and `MiddleFinger`. Each runs from the open rest pose to
its final pose over one second. In Godot, use `pose(target, weight, source)`
to blend between final poses, or animate individual joints via Skeleton3D.
The driver uses the steering wheel pivot of the active rig. Can opening
uses the opposite index fingertip and firing moves the trigger finger.
New weapon views can call `_attach_grip(center, depth, tilt)` in weapon
space, using metres and radians.

The same gestures work from all four seats. The driver keeps the left hand
on the wheel. Passengers lower their weapon and release the trigger. They
recover the same weapon when the hand comes down, with no automatic shot.
To add a held gesture, duplicate `gameplay/hands/middle_finger.tres`, choose
an unused physical key and a pose such as `Point`, then add the resource to
**SoloRoom → Gestures** in the Inspector. Each gesture has a camera-relative
wrist transform and its own transition time.

### Driving

For donuts, hold throttle, full left or right steering and Space together.
Start from rest or brake with S to a slow roll before entering the circle. Release Space and
steering while keeping the throttle down to drive out. For a rolling
U-turn, release Space and steering just before reaching the desired heading.

Open `gameplay/vehicle/car.tscn` and select **Car** to tune Body roll, Drive, Steering,
Grip and drift, and Power slides in the Inspector. Acceleration and braking use m/s².
The speed setting is a target on level ground. Resistance reduces terminal
speed slightly. The chassis uses four suspension rays and contact forces.
Only reset directly changes the body transform. The solo scene translates
physical key states into `set_controls(drive, turn, slide, horn)`. A future
network input source can supply the same values.

## Energy drinks

Press **E** in Solo Test, scroll to choose a drink and left-click to use it.
Right-click or press **E** again to cancel. Opening the selector stops held fire and
aiming. While it is open, scrolling and clicking control drinks instead of
weapons. Stock is unlimited for testing.

GIGA STONK is selected on first opening. Left-click its preview to open
the tab, drink and throw the empty can. Steering and mouse look stay live.
In first person, the hands follow your gaze until the throw. The empty can
goes out on your seat's side, even when you look the other way. The view
never recenters. Chase view stays outside throughout. The can inherits
vehicle motion and stays in the world for four seconds.

Drinking cancels a held gesture. The weapon returns when the 15-second
bonus starts. TURBO still takes effect immediately.

TURBO boosts forward acceleration by 50% and the speed limit by 25% for
8 seconds. When it ends, the car coasts naturally. GIGA STONK doubles
points earned for 15 seconds. A bullseye awards 200 points and an outer
hit awards 100. The multiplier applies at impact, including for bolts in
flight. Existing points stay unchanged. Drinking again refreshes the timer.

### Connecting an inventory

- Create one instance of `gameplay/powerups/powerups.gd` per player. Assign
  the driver's instance to `car.driver_effects` when switching seats.
- Link each can to a `drink.gd` resource with a unique ID. Duplicate a
  preset in `gameplay/powerups/` and add it to the Drinks array to test.
  The mesh is independent of the effect.
- Remove stock only if `effects.consume(drink)` succeeds. Reusing an ID
  refreshes its timer. The strongest active multiplier wins for each stat.
  Use `remaining(id)`, `applied` and `expired` to update UI.
- Credit `effects.reward(base_amount)` once per payout. Costs stay unchanged.
- For `revive.tres`, pass a zero-argument callable as the second argument.
  It must validate and revive the ally and return true on success. This
  preset stays out of Solo Test until downed teammates exist.

## Test

Run these commands from the repository root with Godot on your PATH.

```sh
godot --headless --import
godot --headless --quit-after 5
godot --headless --script res://tests/main_menu_test.gd
godot --headless --fixed-fps 60 --script res://tests/vehicles_test.gd
godot --headless --fixed-fps 60 --script res://tests/cockpit_test.gd
godot --headless --fixed-fps 60 --script res://tests/hands_test.gd
godot --headless --fixed-fps 60 --script res://tests/driving_test.gd
godot --headless --fixed-fps 60 --script res://tests/handbrake_test.gd
godot --headless --fixed-fps 60 --script res://tests/steering_test.gd
godot --headless --fixed-fps 60 --script res://tests/skid_test.gd
godot --headless --fixed-fps 60 --script res://tests/shooting_test.gd
godot --headless --fixed-fps 60 --script res://tests/weapons_test.gd
godot --headless --fixed-fps 60 --script res://tests/powerups_test.gd
```

The smoke test loads the configured main scene, checks the room buttons,
opens the test scene, and verifies return to the menu. It exits with code 0 on success. Use F5 to
check rendering, mouse clicks and keyboard navigation separately.

The driving test injects key events and checks the default physics settings, camera, HUD, audio playback state and perimeter collision. Check actual sound and camera feel manually.

## Next milestone

Keep presentation in `ui/main_menu/` and put room management in a separate
network module when the prototype starts. One player creates a private room.
Others join with three short words. Test with two remote clients first,
then five players. Check invalid codes, full rooms and disconnects before
adding driving mechanics or detailed art.

See the [production roadmap](ROADMAP.md).
