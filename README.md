# Skypark

A third-person playground on a floating airfield. Collect eight stars, try the obstacle course or build a path across the island. Everything runs locally in Godot 4 with GDScript. The project uses the Mobile renderer and has no plug-ins or external asset dependencies.

## Play on iPad with Xogot

1. Get the project ZIP. On GitHub choose **Code → Download ZIP**.
2. Open **Files → Downloads** and tap the ZIP once. Look inside the extracted folder for `project.godot`.
3. Copy the **whole folder** containing that file into **On My iPad → Xogot**. If that location is missing, open Xogot once and return to Files.
4. Reopen Xogot, select **Skypark** in the project manager, let the first import finish and press **▶ Play Project**. The main scene is already set to `Skypark.tscn`.

If the project is missing, check that the path looks like `Xogot/Skypark/project.godot` or `Xogot/xogot-main/project.godot` and restart Xogot. See [Xogot’s import guide](https://docs.xogot.com/documentation/xogot/getting-started/) or [its Git guide](https://docs.xogot.com/documentation/xogot/working-with-source-control/) for more options.

## Controls

| Action | Touch | Keyboard and mouse |
| --- | --- | --- |
| Walk | Drag the left stick | WASD or arrow keys |
| Look around | Swipe open space | Drag with the left mouse button |
| Run | Tap Run to toggle | Hold Shift |
| Jump | Tap Jump while upright | Space |
| Crouch or crouch-walk | Tap Crouch to toggle | Hold C or Ctrl |
| Inspect collision | Tap Hitbox | H |
| Build | Toggle Build and tap flat ground or a purple block | B, then click |
| Erase | Toggle Erase in build mode and tap your block | E, then click |
| Return to start | Tap the round arrow | R |

Run and Crouch are toggles on the touchscreen, so a single thumb is free for jumping or swiping. Turning crouch off inside the orange tunnel queues standing until there is enough space. The reset arrow preserves placed blocks and collected stars. Stopping the game clears both. The course itself stays intact in build mode.

## First things to try

- Run down the centerline, jump over the arrows and grab the first star.
- Walk into the orange arch on the right. Switch on **Hitbox**, crouch, then tap Crouch again halfway through. Watch the capsule stay low until you clear the roof.
- Jump from the wooden crates onto the tunnel roof. Try the three turquoise pads on the opposite side.
- Turn the camera around to find the ramp behind the starting point.
- Place purple blocks in steps. Tap the top to stack or the side to extend. Each block is 1 m wide. The sandbox supports up to 180 placed blocks and protects the spawn area.

## Customize the project

Open `Skypark.tscn` and select **Pilot** to edit walking speed, run speed, crouch speed, jump speed or camera distance in the inspector. Move the nodes under **Course** and **Stars** to change the layout. The obstacle shapes are generated when each scene loads. Reopen the scene after editing a pad's dimensions to refresh its editor preview.

| Pose | Capsule height | Default horizontal speed |
| --- | --- | --- |
| Idle | 1.86 m | 0 |
| Walk | 1.80 m | 3.2 m/s |
| Run | 1.70 m | 7.2 m/s |
| Jump | 1.53 m | Carries horizontal velocity |
| Crouch | 1.22 m | Up to 1.9 m/s |

The pilot has a physics capsule with a fixed 0.35 m radius. Its height changes smoothly from a foot-level origin. The cyan overlay reads that same capsule. The helmet, boots and arms are animated parts, so extremities can extend beyond the simplified collider.

- `player/controller.gd` handles movement, jumping, headroom checks, the collision overlay and camera obstruction.
- `player/animator.gd` builds the pilot and poses the limbs using stride distance, two-segment leg IK and a landing bend.
- `interface/controls.gd` handles multi-touch and draws the HUD.
- `world/game.gd` handles the stars and block placement. The other scripts in `world/` build the level, props and flyby.

## Test

Run the following from the project directory on a computer with Godot 4 installed.

```sh
godot --headless --editor --import
godot --headless --fixed-fps 60 --script tests/smoke.gd
```

The tests use the actual project scene and physics, with simulated touch events. A failed check exits with code 1. Development checks used Godot 4.8 on Linux. Visual checks used the Compatibility renderer. iPad hardware and Metal rendering have not been tested.
