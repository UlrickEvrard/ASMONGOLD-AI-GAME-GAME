# Co-op Drive

Working title for an independent online arcade driving game for 2–5 players.
This build contains a local menu. Create Room and Join Room display placeholder
messages. Solo Test opens an offline test scene without waiting for other players. No network connection is made.

## Run

1. Open Godot 4.7.2 (standard edition) and import `project.godot` from the repository root.
2. Press **F5** to launch the project using the Compatibility renderer.
3. Choose **Create Room** or **Join Room** and check the message below the buttons.
4. Choose **Solo Test** to enter a local 3D test pad. Use **Back to Menu** or
   Escape to return. The pad is a 1.2 km square with lines every 20 m.

## Solo controls

| QWERTY | AZERTY | Action |
| --- | --- | --- |
| W | Z | Accelerate |
| S | S | Brake, then reverse |
| A / D | Q / D | Steer |
| Space | Space | Steer and slide with minimal braking for 2 s. Keep holding to ramp up braking over the next 1.5 s. Use S for immediate braking. |
| H | H | Hold the horn |
| R | R | Reset to the start |
| Esc | Esc | Return to the menu |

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

## Test

Run these commands from the repository root with Godot on your PATH.

```sh
godot --headless --import
godot --headless --quit-after 5
godot --headless --script res://tests/main_menu_test.gd
godot --headless --fixed-fps 60 --script res://tests/driving_test.gd
godot --headless --fixed-fps 60 --script res://tests/handbrake_test.gd
godot --headless --fixed-fps 60 --script res://tests/steering_test.gd
godot --headless --fixed-fps 60 --script res://tests/skid_test.gd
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
