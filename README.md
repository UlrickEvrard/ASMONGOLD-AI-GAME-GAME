# Co-op Drive

Working title for an independent online arcade driving game for 2–5 players.
This build contains a local menu. Create Room and Join Room display placeholder
messages. Solo Room opens an offline developer test scene from editor/debug
builds only. No network connection is made.

## Run

1. Open Godot 4.7.2 (standard edition) and import `project.godot` from the repository root.
2. Press **F5** to launch the project using the Compatibility renderer.
3. Choose **Create Room** or **Join Room** and check the message below the buttons.
4. Choose **Solo Room** to enter a local 3D test pad. Use **Back to Menu** or
   Escape to return. The room has no gameplay yet and is not a public solo mode.

## Test

Run these commands from the repository root with Godot on your PATH.

```sh
godot --headless --import
godot --headless --quit-after 5
godot --headless --script res://tests/main_menu_test.gd
```

The smoke test loads the configured main scene, checks the room buttons,
opens the test scene, and verifies return to the menu. It exits with code 0 on success. Use F5 to
check rendering, mouse clicks and keyboard navigation separately.

## Next milestone

Keep presentation in `ui/main_menu/` and put room management in a separate
network module when the prototype starts. One player creates a private room.
Others join with three short words. Test with two remote clients first,
then five players. Check invalid codes, full rooms and disconnects before
adding driving mechanics or detailed art.

See the [production roadmap](ROADMAP.md).
