# Architecture

## Game loop
A run begins after the plane crash. The player explores during daylight, gathers resources, crafts tools and returns to a defensible camp before night. Night increases danger and makes wolves actively hunt the player.

## Systems
- **World**: forest layout, resource nodes and map boundaries.
- **Player**: movement, interaction range and health.
- **Inventory**: wood, branches, stone and food counts.
- **Crafting**: recipes with validated resource costs.
- **Building**: placement and durability for walls, spikes and campfires.
- **Time**: daylight/night progression and UI clock.
- **Wildlife**: animal AI, detection, pursuit and retreat.
- **UI**: touch controls, inventory, crafting and status indicators.
- **Save**: later milestone; persist world seed, player and placed structures.

## Milestones
1. Playable vertical slice: move, gather, craft, build, day/night, one wolf.
2. Survival depth: hunger, health, more recipes, animal behaviors.
3. World progression: crash site, points of interest, rescue objective.
4. Polish: pixel art, sound, accessibility, Android export and performance.

## Technical conventions
Use small scripts with one responsibility. Keep game state changes in systems rather than UI nodes. Prefer signals for communication. Keep touch controls usable in landscape and portrait-safe layouts.
