# Driftgarden

A single-player island sandbox for Xogot on iPad and Godot 4. Dig up the ground, grow a forest and build a bridge to the portal on Lantern Rock. Across the portal, Kite Island has six shops, an orchard, roaming couriers and an outdoor quarry.

## Open on iPad

1. Download the ZIP and tap it in **Files** to extract it. Find the folder containing `project.godot`.
2. Copy that whole folder to **On My iPad → Xogot**. Keep the previous version in a separate folder.
3. Select **Driftgarden** in Xogot, wait for the import and choose **Play Project**. This runs `Driftgarden.tscn`.

See [Xogot’s import guide](https://docs.xogot.com/documentation/xogot/getting-started/) for details.

## Your first harvest

A fresh island starts with **one axe**. Only owned stacks appear in Items. The hotbar fills as you find tools, seeds and building pieces. Mature plants and rocks are part of the island.

1. Stand beside the cedar and hold **Chop**. You get three logs and at least one sapling. Replant the sapling on free grass.
2. Approach the blueprint table on the left of the path and tap **Craft**. Make one pick and two batches of five planks. You can also dig up grass with **Break** to extend the island.
3. Tap **Harvest** beside the three wheat plants and keep the wheat for Pip. Harvesting and gathering automatically use an available tool.
4. Follow the path to the edge, select planks and tap the **+** squares over the nine-block gap. Walk forward as you build. Swipe to look around. Tap **Done** or choose a tool to exit building.
5. Walk through the gold portal. The crossing places you two metres in front of the green arch on **Kite Island**. Walk back through the green arch to return to Lantern Rock beside your bridge.

## Your workshop

Browse all recipes in **Inventory → Craft**. Stand at your home table to craft or press **Upgrade table** and then **Start upgrade**. Upgrades consume the displayed materials once. You can keep playing, trading and crafting while construction runs. The countdown advances during play on either island and resumes after saving.

| Station | Cost to unlock | Build time | New recipes |
| --- | --- | --- | --- |
| Blueprint table | On the starting island | Ready | Pick, cedar planks, grass blocks |
| Carpenter’s bench | 3 logs and 6 stone | 3 min | Slate bricks, Tide lanterns |
| Crystal workshop | 12 planks, 8 bricks, 2 amethyst and 3 Honeybells | 8 min | Breeze mills and Moon seeds |

## Kite Island

Follow the rails east for **Sunrise Quarry**. The wooden bridges farther east and west lead to Sun Mesa and Amethyst Grove, with renewable crystals. Deliver three wheat to Pip for $95.

Tap **Map** to see your position, the shops, the quarry, five roaming couriers and the home portal. The couriers pause when you approach. Tap **Talk** for directions and tips. **Trade** appears only at a counter. Step onto its striped rug to see what the shop offers.

| Shop | What you can do |
| --- | --- |
| Fern’s Seeds | Buy wheat, carrot, potato, Honeybell and Kitefruit seeds |
| Pip’s Orders | Complete deliveries for coins |
| Exchange | Sell individual items or whole stacks |
| Bloom Nursery | Buy cedar saplings and cherry trees |
| Oak Supply | Buy logs, stone and grass blocks |
| Sky Forge | Upgrade the pick after mining four and twelve crystals |

## Grow a garden

At home, open **Inventory → Items**, select a seed or tree and tap **Select on hotbar**. Then tap an empty grass square. If all nine slots are in use, selecting a new item replaces the last shortcut. You keep the previous stack.

| Plant | Shop price | Growth time | Harvest |
| --- | --- | --- | --- |
| Wheat | $4 | 24 seconds | 1 wheat |
| Carrot | $12 | 40 seconds | 1 carrot |
| Potato | $20 | 55 seconds | 1 potato |
| Honeybell | $30 | 70 seconds | 1 hanging Honeybell |
| Kitefruit | $45 | 95 seconds | 1 winged fruit |
| Moonpod | Crafted | 2 minutes | 1 Moonpod |
| Cedar | $14 | 3 minutes | 3 logs and 1 or 2 saplings |
| Cherry tree | $160 | 3 minutes | 3 cherries, then 3 more every minute |

Each seed-grown crop harvest returns two matching seeds 30% of the time, one seed 65% of the time and no seeds 5% of the time. A Breeze mill uses a seed from the harvest or inventory to replant. If none are available the bed stays empty. Chopping a cedar always gives one sapling and has a 10% chance of giving a second.

Harvesting cherries leaves the tree standing. Use **Break** if you want to move it. Walk near a growing plant to see its countdown.

## Build, farm and gather

Use the left stick to move and drag the world to orbit the camera. Tap a square directly, or aim the centre dot and use the action button. Dragging to turn cancels placement. Tap **Done** or **Hand** to stop building. Use **Guide** for tips at home and **Map** to navigate Kite Island.

The hotbar contains up to nine owned tools, plants and building materials. Tap **Break** above the world to dig up a block or plant. Pick a stack to build or plant with it. An empty stack disappears automatically.

Hold the action button through several tool swings. The gold ring shows progress. Releasing early or moving interrupts the action. Tool strikes throw chips, expose cracks and knock layers off deposits. Partially mined rocks retain their damage between visits. A boulder gives three stone. **Home rocks never respawn.** To replace a felled tree, plant a sapling on grass. You can buy more saplings at the market.

Breaking a ground tile opens a hole you can fall through. The spawn square and the portal island stay intact. Clear the top of a block before taking its support. Leave bridges connected to the ground. If you fall, you return to your island checkpoint.

The building area extends 24 squares from the centre in each direction. You can build seven levels up and have up to 480 placed pieces, 72 crops and 24 trees.

On a keyboard, use WASD to move, Space to jump, E for the action button, 1–9 for the hotbar, I or B for inventory, V for Break or Trade and T for the guide or map. Escape closes a panel or exits building.

Open **Outfit** or press **P** to choose the fox or the original astronaut, try five colors, and adjust camera distance or sensitivity. To check collisions, toggle **Hitbox** there or press **H**.

## Inventory and crafting

**Items** holds separate stacks of supplies and up to 9,999 crystals across the four ore types. **Tools** shows pick and ore details. Buy upgrades at Sky Forge. **Orders** shows the next delivery. The table unlocks these recipes by tier.

| Ingredients | Result |
| --- | --- |
| 1 cedar log | 1 permanent pick |
| 1 cedar log | 5 cedar planks |
| 1 stone and 1 wheat seed | 3 grass blocks |
| 1 stone | 2 slate bricks |
| 1 cedar log and 1 aquamarine | 1 Tide lantern |
| 6 cedar planks, 4 slate bricks and 1 amethyst | 1 Breeze mill |
| 2 Kitefruit and 1 amethyst | 2 Moon seeds |

## Saves

Current harvest saves keep their earned progress and existing pick. A new table is placed on open ground. The save at `user://driftgarden-v2.json` includes your character, settings, table tier, remaining construction time, inventory, island, orders and mining damage. Crops grow and quarry deposits replenish during play.

For testing, use **Inventory → Tools → Reset save → Reset everything**. This permanently replaces the current Driftgarden save with a fresh axe-only island. The curved arrow on the main screen only returns you to your checkpoint.

## Editing

- `Driftgarden.tscn` is the standalone game scene. `islands/adventure.gd` handles travel between the garden and Kite Island.
- `islands/garden.gd`, `layout.gd` and `grid.gd` handle terrain edits, crops, placement checks and edge markers. `islands/meadow.gd` builds a single visible floor per square and adds the exposed sides when you dig.
- `islands/market.gd` controls the shops, roaming couriers and landmarks on Kite Island.
- `islands/gathering.gd` runs tool swings, sapling growth and quarry replenishment. `art.gd` builds the islands and `gate.gd` builds the arches. `workshop.gd` draws the three station models and `botany.gd` builds the crop stages.
- `islands/inventory.gd` defines stacks, recipes, prices and orders. `hud.gd`, `panels.gd` and `icons.gd` draw controls and menus.

The HUD uses [Fredoka](interface/fredoka/OFL.txt), distributed under the SIL Open Font License.

Skypark, Crystal Hollow, freight and guardian fights are inactive. Their original files and regression tests remain in the repository.

## Tests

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

The garden suite checks the third-person camera, touch controls, visual floor coverage, terrain collision, bridge traversal, both portal exits, timed gathering, mining stages, drop probabilities, farming, crafting, vendor proximity, couriers, repeat cherry harvests and saves. The other suites exercise the preserved classic scene. The tests use headless Godot on Linux. They do not verify iPad hardware or Metal rendering.

<details>
<summary>Archived reference for the separate Skypark.tscn scene</summary>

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

</details>

## Web player

Install Godot 4.7.2 and its matching Web export templates. From the project directory, run the following commands to serve a single-threaded WebGL 2 build.

```sh
mkdir -p ../web
godot --headless --editor --import
godot --headless --export-release Web ../web/index.html
python3 -m http.server 3000 --directory ../web --bind 127.0.0.1
```

Open http://127.0.0.1:3000/ in a browser. For hosting, serve the whole web folder together over HTTPS with the application/wasm MIME type for .wasm. Browser storage is separate from the native save.
