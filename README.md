# Skypark Tycoon

A third-person airport tycoon for Xogot on iPad and Godot 4. Build a cargo operation on a floating island. The twelfth upgrade clears your cargo jet for takeoff. The line keeps earning after departure and while you mine crystals underground.

## Open on iPad

1. Download the project ZIP. On GitHub use **Code → Download ZIP**.
2. Tap the ZIP in **Files → Downloads**. Find the extracted folder that directly contains `project.godot`.
3. Copy that whole folder to **On My iPad → Xogot**. Keep the older project in a separate folder as a backup.
4. Reopen Xogot. Select **Skypark Tycoon**, let the first import finish and tap **▶ Play Project**. The starting scene is `Skypark.tscn`.

See [Xogot’s import guide](https://docs.xogot.com/documentation/xogot/getting-started/) for details.

## First flight

1. Walk diagonally left onto **Dropper I**. The first green switch is free.
2. Tap **View** to see the conveyor. A blue crate pays $10 when it reaches Dispatch. The green rate in the wallet estimates steady production after transit.
3. Four deliveries cover **Dropper II**. Red switches turn green at the exact price. Step onto a green switch to buy once. If you waited on a red switch, step off and back on.
4. Try the cyan gate. The first two cargo types now sell for $20 and $30. The gold and plasma gates multiply them again.
5. Follow the twelve progress marks under the wallet. You can collect eight optional $5 stars around the airfield while the factory runs. Try riding the main conveyor and ducking under the scanners.

## Crystal Hollow

Tap **Mine** at the top of the screen. The first aquamarine deposit is already in reach. A turquoise ring marks the nearest deposit. Stop moving, stand upright and hold the round **MINE** button on the right. Tapping once gives one swing. The pilot turns towards the rock, and a swipe takes control of the camera at any time.

Each hit knocks loose chips. At 66% and 33% the rock loses a chunk and its collider shrinks. At zero the ore goes into your bag. A countdown appears near the empty rock. Step clear when the timer ends to let it grow back. There are twelve deposits across the chamber.

| Ore | Steel hits | Gold hits | Prism hits | Respawn | Base sale price |
| --- | --- | --- | --- | --- | --- |
| Aquamarine | 3 | 3 | 3 | 11 s | $20 |
| Amethyst | 6 | 3 | 3 | 16 s | $55 |
| Sunstone | 6 | 3 | 3 | 21 s | $75 |
| Ruby | 9 | 6 | 3 | 28 s | $130 |

Tap **Bag** anywhere to see quantities, prices and upgrades. **Sell all** transfers the total to your factory wallet. Each full $10/s of factory production adds another copy of the base price to each mineral. A full bag blocks further damage until you sell or expand it.

- **Steel** comes with the pilot. **Gold** costs $150 after four deposits. **Prism** costs $1,200 after twelve. Each tier swings faster and deals more damage. A swing always stops at the next break point.
- Your first bag holds eight ores. The 18-slot upgrade costs $200. The 36-slot upgrade costs $1,800.
- Tap **Airfield** to return. The factory runs while you mine, and deposits regrow while you visit the airport.

### Controls

| Action | Touch | Keyboard or mouse |
| --- | --- | --- |
| Walk | Touch the lower left and drag. The stick follows your thumb. | WASD or arrow keys |
| Orbit | Swipe on the right | Drag with the left mouse button |
| Run | Tap Run to toggle | Hold Shift |
| Jump | Tap Jump while upright | Space |
| Crouch | Tap Crouch to toggle. Move to crouch-walk. | Hold C or Ctrl |
| Travel between mine and airfield | Tap Mine or Airfield in the top bar | T |
| Swing once or continuously | Tap or hold the round Mine button | Tap or hold E |
| Inventory and upgrades | Tap Bag, then the sale or upgrade buttons | B to toggle, Escape to close |
| Factory camera | Tap View. Move or tap Back to return. | V |
| Show the collision capsule | Tap Hitbox | H |
| Toggle sound | Tap the speaker | M |
| Respawn in the current area | Tap the round arrow | R |

Switching out of crouch under the orange roof queues standing until you clear the exit. Respawning keeps progress. The main belt also carries the character.

## Upgrade paths

The four switch positions stay fixed from left to right. Each purchase reveals the next item in that column. A completed switch disappears.

| Track | First | Second | Third |
| --- | --- | --- | --- |
| Cargo | Dropper I · Free | Heavy dropper · $320 | Twin cargo · $5,400 |
| Freight | Dropper II · $40 | Priority freight · $1,600 | Air freight · $48,000 |
| Processing | Upgrader ×2 · $120 | Gold press ×2 · $1,100 | Plasma gate ×3 · $12,500 |
| Speed | Fast belt · $240 | Super belt · $3,600 | Hyper belt · $24,000 |

The blue, mint and orange droppers produce $10, $15 and $30 crates every two seconds at base speed. Twin cargo doubles the value of new crates. Each speed upgrade multiplies belt speed and drop frequency by 1.5. Each installed gate processes a passing parcel once. The two freight upgrades each double the dispatch payout. Priority freight also opens a second conveyor carrying paid parcels to air cargo. No extra cash is credited at the end of this belt.

Cash, purchases, bonus stars, sound preference, delivery count, ore counts, total deposits mined, pickaxe and bag level save on the device in `user://freight-v1.json`. The game writes purchases immediately and periodically saves income. Existing version 1 saves start with an empty bag and a steel pickaxe. Cargo in transit, partially mined deposits and respawn timers reset on launch. Production only runs while the game is active.

## Editing

The project uses GDScript, the Mobile renderer and procedural geometry. No third-party plug-ins or asset packs are required.

- Select **Pilot** in `Skypark.tscn` to adjust speed, jump velocity and camera distance. Move course props or stars directly in the scene tree.
- Change prices, upgrade order and multipliers in `tycoon/economy.gd`. Keep purchase IDs stable when changing their effects.
- `tycoon/line.gd` advances the belts and reusable cargo pool. `tycoon/machines.gd` defines the machinery, lights and conveyor shader.
- `tycoon/switch.gd` handles pressure plates and footfall detection. `interface/controls.gd` draws labels and manages separate touch IDs.
- `player/animator.gd` controls stride, knee placement, landing and crouch transitions. `player/controller.gd` changes the capsule from 1.86 m standing to 1.80 m walking, 1.70 m running, 1.53 m airborne and 1.22 m crouched.
- `mining/mine.gd` places the veins and handles targeting, strike timing and debris. `mining/deposit.gd` controls break points and respawns. `mining/inventory.gd` contains the ore table, prices, pickaxe stats, bag tiers and save fields.
- `mining/cavern.gd`, `mining/gems.gd` and `mining/pickaxe.gd` generate the mine scenery, faceted crystals and equipment.
- `world/game.gd` connects the systems. `world/freighter.gd` handles the cargo aircraft, and `tycoon/chimes.gd` synthesizes the sound cues.

### Tests

Run these commands from the project folder on a computer with Godot 4.8. All three test suites use isolated saves and return a nonzero exit code if a check fails.

```sh
godot --headless --editor --import
godot --headless --fixed-fps 60 --script tests/smoke.gd
godot --headless --fixed-fps 60 --script tests/factory.gd
godot --headless --fixed-fps 60 --script tests/mining.gd
```

The movement suite injects simulated multi-touch events and runs the real physics scene. The factory suite advances production without granting test money, buys all twelve upgrades, checks parcel payouts and verifies save restoration. The mining suite checks touch input, swing timing, break points, full bags, safe respawns, equipment, sales, travel and legacy saves. Development tests used Linux Godot 4.8 and desktop Compatibility rendering. iPad hardware and Metal rendering remain unverified.
