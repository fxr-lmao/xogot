# Driftgarden

An original single-player island sandbox for Xogot on iPad and Godot 4. Grow wheat, build bridges, mine crystals and sell your harvest at a floating market. Your island and the Skypark factory share an inventory and a wallet.

## Open on iPad

1. Download the project ZIP. On GitHub select the branch containing `Driftgarden.tscn` and use **Code → Download ZIP**.
2. Tap the ZIP in **Files → Downloads**. Find the extracted folder that directly contains `project.godot`.
3. Copy that whole folder to **On My iPad → Xogot**. Keep the older project in a separate folder as a backup.
4. Reopen Xogot. Select **Skypark Tycoon**, let the first import finish and tap **▶ Play Project**. This starts `Driftgarden.tscn`. The project keeps its older name so it can find your Skypark save.

See [Xogot’s import guide](https://docs.xogot.com/documentation/xogot/getting-started/) for details.

## Your first delivery

1. Face the three arches and look to the right of the path. With **Hand** selected, move near the outlined wheat and tap **Harvest**. Two plants start ripe and a third ripens after about ten seconds.
2. Collect three wheat. Tap the **seed** slot, then tap empty grass to plant. Each crop takes 24 seconds to grow and gives one wheat and two seeds when picked by hand. Tap **Done** to walk through a portal.
3. Walk through the gold arch to **Kite Market**. Tap **Trade → Orders → Deliver order** to give Pip the wheat and earn $95. Each delivery unlocks the next request in a cycle of five. Use **Items** at the market to buy supplies or sell a stack.
4. Take the green arch home. Chop a cedar for three logs or break a pale boulder for three stone. Step away and they return after 22 and 16 seconds respectively.
5. Try making a **Breeze mill**. You start with six planks. Turn two stone into four bricks, then take the violet arch to mine an amethyst. Craft the mill and place it near planted wheat. It harvests and replants within four squares, even while you explore other islands.

## Travel and controls

Walk through an arch or tap **Portals** and choose a destination. The green return arches lead home. Choosing your current island returns you to its spawn point.

| Destination | Arch at home | What to do |
| --- | --- | --- |
| Driftgarden | Home | Gather, plant, craft and expand your island |
| Crystal Hollow | Violet, left | Hold **Mine** by a deposit or challenge the two guardians |
| Kite Market | Gold, centre | Trade supplies, sell crystals and fill Pip’s orders |
| Skypark | Blue, right | Install the free first dropper, send ore by truck and build the airfield |

Use the left stick to move and drag the world to look around. On a keyboard, use WASD, Space to jump and E to gather, trade or mine. Press I or B for **Inventory**, T then 1–4 to travel in the order above, and V to toggle building at home.

Tap a slot or press **1–8** to select Hand, seed, grass block, cedar plank, slate brick, Tide lantern, Breeze mill or Remove. In build mode, hold and drag to aim, then release on a square to place. Tap **+** at the edge to start a bridge or tap a block to build up. **Remove** returns placed pieces and seeds. Take the top piece first and keep bridges connected to land. Use **Hand**, **Done** or Escape to leave build mode.

The centre path, portals and renewable resources stay clear. The build area extends 24 squares from the centre in each direction. You can build seven levels up and have up to 480 placed pieces and 72 crops.

## Inventory and crafting

**Items** shows your tool and material stacks. The inventory holds 9,999 crystals across all four ore types. Wood, stone, crops and crafted goods have separate stacks. **Freight** lets you sell ore, load or dispatch a truck, and upgrade the pickaxe and truck. Once you use ore in a recipe or load it on a truck, it leaves the stack.

Open **Inventory → Craft** anywhere to make these items.

| Ingredients | Result |
| --- | --- |
| 1 cedar log | 4 cedar planks |
| 1 stone and 1 wheat seed | 3 grass blocks |
| 1 stone | 2 slate bricks |
| 1 cedar log and 1 aquamarine | 1 Tide lantern |
| 6 cedar planks, 4 slate bricks and 1 amethyst | 1 Breeze mill |

## Saves and classic mode

On first launch, Driftgarden imports progress from a valid `user://freight-v1.json` if available. It leaves that file intact and saves separately to `user://driftgarden-v1.json`. Placed pieces, crops, inventory, orders and regrowth timers persist alongside mining and factory progress. Growth and production advance during play only.

To play the original mode, open `Skypark.tscn` and choose **Play Current Scene**. The reference below describes that scene’s controls, bag upgrades and save file. In Driftgarden, use **Portals** for travel and **Inventory → Freight** for ore and upgrades.

## Classic Skypark Tycoon reference

A third-person airport tycoon for Xogot on iPad and Godot 4. Mine crystals in Crystal Hollow, load a truck and watch the same minerals come out of the airfield droppers. Fight two optional guardians for permanent freight upgrades. The twelfth factory upgrade clears your cargo jet for takeoff. The line keeps earning after departure, underground and during fights.

### First flight

1. Walk diagonally left onto **Dropper I**. The first green switch is free.
2. Tap **View** to see the conveyor. An aquamarine pays $10 when it reaches Dispatch. The green rate in the wallet estimates steady production after transit.
3. Four deliveries cover **Dropper II**. Red switches turn green at the exact price. Step onto a green switch to buy once. If a red switch turns green under you, tap **Buy** to confirm or step off and back on. The gold bar under the price shows how much you’ve saved.
4. Try the cyan gate. Aquamarine and amethyst now sell for $20 and $30. The gold and plasma gates multiply them again.
5. Follow the twelve progress marks under the wallet. You can collect eight optional $5 stars around the airfield while the factory runs. Try riding the main conveyor and ducking under the scanners.

### Your pilot

Tap **Pilot** in the top bar. Drag the model left or right to inspect the helmet, scarf and flight pack. Choose Sunburst, Tidal, Comet, Blaze or Nightfall. All five suits are free. The colour, camera distance and swipe sensitivity apply immediately. Tap **Done** to return.

The pack flares during a jump. In the mine, the helmet light turns on and the illuminated strip on the pack shows how much bag space you’ve used. Amber means full. Tap the full-bag shortcut to open the bag and sell ore, load the truck or expand your bag.

The **Pilot** and **Bag** panels hold the character still without stopping production. They preserve the touch Run and Crouch settings. If the app loses focus, touch controls release to prevent stuck movement.

### Crystal Hollow

Tap **Mine** at the top of the screen. The first aquamarine deposit is already in reach. A turquoise ring marks the nearest deposit. Stop moving, stand upright and hold the round **MINE** button on the right. Tapping once gives one swing. Tap again during recovery to queue the next hit on that rock. Moving, jumping or opening a menu cancels the queued swing. The pilot turns towards the rock, and a swipe takes control of the camera at any time.

Each hit knocks loose chips. At 66% and 33% the rock loses a chunk and its collider shrinks. At zero the ore goes into your bag. A countdown appears near the empty rock. Step clear when the timer ends to let it grow back. There are twelve deposits across the chamber.

| Ore | Steel hits | Gold hits | Prism hits | Respawn | Base sale price |
| --- | --- | --- | --- | --- | --- |
| Aquamarine | 3 | 3 | 3 | 11 s | $20 |
| Amethyst | 6 | 3 | 3 | 16 s | $55 |
| Sunstone | 6 | 3 | 3 | 21 s | $75 |
| Ruby | 9 | 6 | 3 | 28 s | $130 |

Tap **Bag** anywhere to see quantities, prices and upgrades. **Sell all** transfers the total to your factory wallet. Each full $10/s of factory production adds another copy of the base price to each mineral. A full bag blocks mining until you sell, load the truck or expand the bag. You can still fight guardians.

- **Steel** comes with the pilot. **Gold** costs $150 after four deposits. **Prism** costs $1,200 after twelve. Each tier swings faster and deals more damage. A swing always stops at the next break point.
- Your first bag holds eight ores. The 18-slot upgrade costs $200. The 36-slot upgrade costs $1,800.
- Tap **Airfield** to return. The factory runs while you mine, and deposits regrow while you visit the airport.

### Ore trucks

1. Buy the free **Dropper I**. In the mine, break the first aquamarine. Open **Bag** and tap **Load truck**. Each load frees bag space. Keep mining to fill the truck, or ship a partial load. When space runs out, the most valuable ores go first and the rest stay in the bag.
2. Tap **Send truck**. You can do this from either world once any dropper is installed. Follow the timer under the wallet or tap it to reopen the bag. The truck travels through the tunnel and appears at the west ore lift six seconds later.
3. At the airfield, tap **View**. The droppers process the truck's crystals first, with a gold light on each carrier. The gates upgrade the normal delivery and Dispatch adds **twice the mineral's current bag price**. With only Dropper I, a shipped aquamarine pays $10 + 2 × $20 = **$50**. The wallet rate shows steady production and excludes shipment bonuses.
4. Once every shipped crystal has sold, the truck takes six seconds to return. The droppers continue producing their usual minerals between shipments. **Sell all** is still available for instant cash and only sells ore in your bag.

| Truck | Capacity | Upgrade cost |
| --- | ---: | ---: |
| Scout | 12 | Free |
| Hauler | 36 | $600 |
| Titan | 80 | $6,000 |

Tap the truck card in **Bag** to upgrade. The new truck keeps its cargo and trip progress.

### Crystal guardians

Tap **Mine → Bosses** and choose a fight. The camera shows the whole ring. Follow the mint circle under your pilot, close the gap and hold **HIT**. You can move or jump while swinging. Steel, Gold and Prism deal 1, 2 and 3 damage per hit.

- **Amethyst Warden** has 12 HP. Jump just before the yellow ring reaches the red one or run clear. Each slam costs 25 HP. Winning pays $150, unlocks the Lancer and permanently raises the truck bonus to **3×** the bag price.
- **Ruby Lancer** has 24 HP. Step sideways out of its marked charge lane and watch for slams between charges. Both attacks cost 34 HP. Winning pays $500 and changes the heavy dropper from $30 sunstone to **$50 ruby**, even if you buy the machine later.

Both guardians shorten their warnings at half health. **Bag** and **Pilot** pause the fight while production continues. Defeat, reset or **Retreat** takes you back to the mine with your inventory intact. **Airfield** leaves the fight and returns you to the runway. Rematches pay cash again. Each permanent upgrade applies once.

### Controls

| Action | Touch | Keyboard or mouse |
| --- | --- | --- |
| Walk | Touch the lower left and drag. The stick follows your thumb. | WASD or arrow keys |
| Orbit | Swipe on the right | Drag with the left mouse button |
| Run | Tap Run to toggle | Hold Shift |
| Jump | Tap Jump while upright | Space |
| Crouch | Tap Crouch to toggle. Move to crouch-walk. | Hold C or Ctrl |
| Travel between mine and airfield | Tap Mine or Airfield in the top bar | T |
| Swing once or continuously | Tap or hold Mine or Hit | Tap or hold E |
| Fight a guardian | In the mine, tap Bosses, then a guardian | V, then 1 or 2 |
| Leave a fight | Tap Retreat | V or R |
| Suit and camera settings | Tap Pilot | P to toggle, Escape to close |
| Buy while waiting on a green pad | Tap the Buy prompt | F |
| Inventory and upgrades | Tap Bag for sales, trucking or upgrades | B to toggle, Escape to close |
| Factory camera | Tap View. Move or tap Back to return. | V |
| Show the collision capsule | Tap the capsule beside the reset arrow | H |
| Toggle sound | Tap the speaker | M |
| Respawn in the current area | Tap the round arrow | R |

Switching out of crouch under the orange roof queues standing until you clear the exit. Respawning keeps progress. The main belt also carries the character.

### Upgrade paths

The four switch positions stay fixed from left to right. Each purchase reveals the next item in that column. A completed switch disappears.

| Track | First | Second | Third |
| --- | --- | --- | --- |
| Cargo | Dropper I · Free | Heavy dropper · $320 | Twin cargo · $5,400 |
| Freight | Dropper II · $40 | Priority freight · $1,600 | Air freight · $48,000 |
| Processing | Upgrader ×2 · $120 | Gold press ×2 · $1,100 | Plasma gate ×3 · $12,500 |
| Speed | Fast belt · $240 | Super belt · $3,600 | Hyper belt · $24,000 |

The blue, purple and orange droppers produce $10 aquamarine, $15 amethyst and $30 sunstone every two seconds at base speed. Twin cargo doubles the base value of new crystals. Each speed upgrade multiplies belt speed and drop frequency by 1.5. Each installed gate processes a passing parcel once. The two freight upgrades each double the dispatch payout. Priority freight also opens a second conveyor carrying paid parcels to air cargo. No extra cash is credited at the end of this belt.

### Local saves

The game stores progress in `user://freight-v1.json`. It saves purchases and sales immediately and periodically saves income and mining progress. The save includes your suit, camera settings, sound, cash, stars, factory upgrades, delivery count, tools, inventory, lifetime ore count, partial rock damage and respawn timers. The game also saves the truck tier, manifest, trip clock and guardian victories. Conveyors restart on launch. Any unpaid truck ore goes back through the droppers. Fights restart on a fresh challenge. Production, regrowth and travel run during play only.

Existing Skypark Tycoon saves keep their progress. Saves from before mining start with a steel pickaxe and an empty bag. Earlier builds did not store damaged rocks or remaining timers, so those deposits start at full health on your first visit after updating. Opening an older build that uses the same save can overwrite newer fields.

## Editing

- `Driftgarden.tscn` inherits `Skypark.tscn`. The island scripts are in `islands/`.
- `adventure.gd` manages travel, save migration and interactions. `gate.gd` builds the portals and `art.gd` builds the islands.
- `garden.gd` handles gathering, building and farming. `layout.gd` checks placement and save data. `grid.gd` marks editable squares.
- `inventory.gd` defines stacks, recipes, prices and orders. `hud.gd`, `panels.gd` and `icons.gd` draw the touch controls and menus.

The project uses GDScript, the Mobile renderer and procedural geometry. No third-party plug-ins or asset packs are required.

- Select **Pilot** in `Skypark.tscn` to adjust speed, jump velocity and camera distance. Move course props or stars directly in the scene tree.
- Change prices, upgrade order and multipliers in `tycoon/economy.gd`. Keep purchase IDs stable when changing their effects.
- `tycoon/line.gd` advances the belts and reusable cargo pool. `tycoon/machines.gd` defines the machinery, lights and conveyor shader.
- `tycoon/freight.gd` tracks capacity, travel and unpaid cargo. `tycoon/truck.gd` builds the vehicle and moves it between the railway and ore lift.
- `mining/arena.gd` runs combat, attack warnings and rewards. `mining/guardian.gd` builds and animates the bosses.
- `tycoon/switch.gd` handles pressure plates and footfall detection. `interface/controls.gd` draws labels and manages separate touch IDs.
- `player/suit.gd` builds and caches the flight suit meshes. `flight_suit.gdshader` and `visor.gdshader` control materials and facial animation. `interface/locker.gd` renders the interactive pilot preview only while the menu is open.
- `player/animator.gd` controls stride, knee placement, landing and crouch transitions. `player/controller.gd` changes the capsule from 1.86 m standing to 1.80 m walking, 1.70 m running, 1.53 m airborne and 1.22 m crouched.
- `mining/mine.gd` places the veins and handles targeting, strike timing and debris. `mining/deposit.gd` controls break points and respawns. `mining/inventory.gd` contains the ore table, prices, pickaxe stats, bag tiers and save fields.
- `mining/cavern.gd`, `mining/gems.gd` and `mining/pickaxe.gd` generate the mine scenery, faceted crystals and equipment.
- `world/game.gd` connects the systems. `world/freighter.gd` handles the cargo aircraft, and `tycoon/chimes.gd` synthesizes the sound cues.

### Tests

Run these commands from the project folder on a computer with Godot 4.7.2 or later. All seven test suites use isolated saves and return a nonzero exit code if a check fails.

```sh
godot --headless --editor --import
godot --headless --fixed-fps 60 --script tests/smoke.gd
godot --headless --fixed-fps 60 --script tests/factory.gd
godot --headless --fixed-fps 60 --script tests/mining.gd
godot --headless --fixed-fps 60 --script tests/polish.gd
godot --headless --fixed-fps 60 --script tests/freight.gd
godot --headless --fixed-fps 60 --script tests/guardians.gd
godot --headless --fixed-fps 60 --script tests/garden.gd
```

The movement suite injects simulated multi-touch events and runs the real physics scene. The factory suite advances production without granting test money, buys all twelve upgrades, checks parcel payouts and verifies save restoration. The mining suite checks touch input, swing timing, break points, full bags, safe respawns, equipment, sales, travel and legacy saves. The polish suite checks the wardrobe, camera settings, menu input, purchase confirmation, swing buffering and ore persistence. The freight suite checks partial loads, truck upgrades, restarts during shipping and exact payouts. The guardians suite plays both fights using the pilot controller and checks dodging, defeat, rewards and travel. The garden suite checks stacked inventory, legacy progress, building, farming, recipes, market trades, portals and reloading the island. The suites run headlessly on Linux with Godot 4.7.2. iPad hardware and Metal rendering remain unverified.
