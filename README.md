# WILD SURVIVAL 🌲

A mobile-first 2D top-down forest survival and base-building game made with **Godot 4**.

## Prototype features
- Touch-friendly movement and action controls
- Top-down forest map with trees, rocks and branches
- Gather wood, stone and branches
- Inventory counters
- Craft a basic axe and a spear
- Fight wolves and bears, collect meat, and eat to restore hunger
- Craft herbal bandages from berries and branches to restore health
- Build modular shelters with wooden walls, doors and roofs
- Place campfires to repel nearby predators
- Day/night cycle
- Wolves and bears become hostile at night; bears are slower but hit harder
- Subtle bobbing walk animation for the survivor and animals
- Short slash, impact flash and hit feedback when attacking

## Run
1. Install Godot 4.4 or newer.
2. Clone or download this repository.
3. Import the folder containing `project.godot`.
4. Press Play (F6/F5).

## Controls
- Desktop: WASD or arrow keys to move; E to gather, Q to craft the axe, R to build a wall, F to build a campfire, G to build a door, H to open/close the nearest door, T to build a roof, C to eat berries, V to craft a spear, X to attack, B to craft a bandage, N to use a bandage, and HUD buttons are also available.
- Mobile: on-screen directional pad and action buttons.

## Development
See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and [agents/TEAM.md](agents/TEAM.md).

## License
Original source code: MIT. Art/audio from third parties will be included only after license verification.

## Automated validation

Every push to `main` and pull request runs Godot 4.4.1 in headless mode. The workflow imports the project, checks for script/parser errors, and launches the game for a short smoke test.

See [the latest validation run](https://github.com/israeicldacosta/WILD-SURVIVAL/actions/workflows/godot-validation.yml).

The workflow also exports an Android debug APK after gameplay validation succeeds. Download it from the **WILD-SURVIVAL-Android-debug** artifact in the successful GitHub Actions run. The Android package ID is `com.israel.wildsurvival`; the build targets ARM64 and launches in landscape orientation.

## Pixel art assets
The first original pixel-art set is stored in `assets/`:
- `player.svg` — survivor character
- `wolf.svg` — fast night predator
- `bear.svg` — stronger, slower predator
- `tree.svg` — harvestable tree
- `rock.svg` — stone resource
- `branch.svg` — wood branch
- `berry_bush.svg` — food source
- `campfire.svg` — defensive light source
- `wall.svg` — wooden barricade
- `door.svg` — animal-blocking shelter door
- `roof.svg` — wooden shelter roof

The SVGs use crisp-edged pixel-style shapes and are loaded as in-game textures. Gameplay smoke tests verify that each asset imports successfully.


## Responsive mobile HUD
The HUD now scales proportionally to the active viewport and centers its 960×540 layout, preserving the relative positions of the touch controls and action buttons on different screen sizes. The layout updates when the viewport changes size.

Doors can be opened to let the player and animals pass, then closed again to block predators.
