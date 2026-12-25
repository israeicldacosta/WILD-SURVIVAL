# Playtest checklist

Use this checklist when opening the project in Godot 4.

## Core loop
- [ ] Player moves with keyboard arrows / WASD and mobile direction buttons.
- [ ] Camera follows the player without leaving the world bounds.
- [ ] Resource collection only works within interaction range.
- [ ] Trees require the improvised axe.
- [ ] Axe crafting consumes 2 branches and 2 stones.
- [ ] Walls consume 3 wood and block wolves.
- [ ] Campfires consume 2 wood and 2 branches and repel nearby wolves.
- [ ] Day/night cycle changes the threat level.
- [ ] Wolves pursue the player at night and damage on contact.
- [ ] Health reaching zero freezes movement and shows the restart button.
- [ ] Restart restores health, inventory, resources, wolves and structures.

## Mobile usability
- [ ] Test on a narrow portrait screen and a landscape screen.
- [ ] Confirm all action buttons remain visible and tappable.
- [ ] Hold each direction button; confirm movement stops on release.
- [ ] Confirm buttons do not cover the health / inventory information.
- [ ] Check text size and contrast on a phone.

## Stability
- [ ] Run the project and inspect the Godot debugger for parser/runtime errors.
- [ ] Play for at least two complete day/night cycles.
- [ ] Build and install an Android debug APK.
- [ ] Test pause/resume and app background/foreground behavior.

> This is a manual QA checklist. The repository code has been updated, but these checks still need to be run in Godot on desktop and Android.

## Save system
- [ ] Collect an item, close the game, reopen it, and confirm inventory and world state persist.
- [ ] Build a wall and campfire, reopen the game, and confirm both remain.
- [ ] Confirm the player position, health, time of day and axe state persist.
- [ ] Confirm a defeated save opens with the restart button visible.
- [ ] Restart and confirm a fresh run replaces the previous save.

## Display
- [ ] Confirm Android launches in landscape orientation.
- [ ] Confirm camera stops at the forest boundaries.


## Combat and food playtest
- [ ] Craft a spear with 3 branches and 2 stones.
- [ ] Attack a nearby wolf with the spear.
- [ ] Confirm defeated wolves drop 2 meat and bears drop 3 meat.
- [ ] Eat meat and confirm hunger increases by 40.
- [ ] Confirm attacks have a short cooldown and cannot hit animals outside range.


## Modular shelter playtest
- [ ] Build a door with 4 wood and 1 branch.
- [ ] Confirm a closed door blocks wolves and bears.
- [ ] Build a roof with 5 wood and 2 branches.
- [ ] Confirm walls, doors and roofs remain after saving and reloading.
- [ ] Confirm door and roof sprites remain visible at night.


## Mobile display playtest
- [ ] Check HUD at 960×540 landscape.
- [ ] Check HUD on a narrow Android landscape screen.
- [ ] Confirm action buttons remain visible and touchable after scaling.
- [ ] Rotate or resize the game window and confirm the HUD recenters.

- [ ] Open a nearby door with the ABRIR/FECHAR button and confirm animals can pass.
- [ ] Close the door again and confirm it blocks animals.


## Character animation and combat feedback
- [ ] Move with the touch pad and confirm the survivor has a subtle walking bob.
- [ ] Confirm wolves and bears have idle/movement bobbing during day and night.
- [ ] Attack an animal and confirm the slash and impact flash are visible.
- [ ] Confirm the attack effect fades quickly and does not remain on screen.


## Healing and recovery
- [ ] Craft a bandage using 2 berries and 2 branches.
- [ ] Confirm crafting consumes the required ingredients.
- [ ] Use a bandage below full health and confirm it restores up to 35 health without exceeding 100.
- [ ] Confirm bandage count persists after saving and loading.
