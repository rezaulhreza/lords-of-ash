# Lords of Ash

A dark medieval fantasy action RPG, built in Godot 4 for the Mac. This is a vertical slice: one journey from an underground crypt to the throne of **Vorgan, the Iron Tyrant**.

![Vorgan rises from the broken throne](docs/vorgan.jpg)

You wake in a tomb below a ruined sanctuary. Above it lie a forest, a dead village, a bridge held by a headless castellan, and a castle whose king has not moved in a hundred years.

| | |
|---|---|
| ![The sanctuary](docs/sanctuary.jpg) | ![The village](docs/village.jpg) |
| ![The castle](docs/castle.jpg) | ![The second phase](docs/phase2.jpg) |

## What is in it

- Weighty melee combat: light, heavy, charged, running, jumping and directional attacks, blocking, parrying, shield bash, criticals, stamina and poise
- Enemies that patrol, listen, investigate, take turns, block, retreat and call to each other
- Physical bodies: hits push limbs, knockdowns fall as ragdolls and blend back into the get-up
- An elite, a miniboss, and a two-phase boss about five metres tall
- Doors, barrels, pottery, scaffolds and pillars that break
- Weapons, armour, upgrades, attributes, a healing flask, a spell and secrets
- Sanctuaries to rest, level up, reforge and travel; death leaves your ash where you fell
- An original score that follows the fight, rendered from orchestral samples

## Controls

The game is made for a PS5 DualSense controller. Keyboard and mouse also work, and every control can be changed in the menu.

| Action | DualSense | Keyboard and mouse |
|---|---|---|
| Move / camera | Left stick / right stick | W A S D / mouse |
| Light attack | R1 | Left mouse |
| Heavy attack (hold to charge) | R2 | Q |
| Block | L1 | Right mouse |
| Parry (hold for the weapon ability) | L2 | V |
| Dodge / sprint (hold) | Circle | Space / Shift |
| Jump | Cross | F |
| Use item | Square | R |
| Interact | Triangle | E |
| Lock on | R3 | Tab |
| Map / menu | Touchpad / Options | M / Esc |

## Play

Download the Mac app from [Releases](../../releases). The app is not notarised by Apple. The first time, macOS will refuse to open it: go to System Settings, Privacy & Security, and choose Open Anyway.

## Build from source

You need Godot 4.7 with its export templates.

```bash
godot --headless --path . --import
godot --path .
godot --headless --path . --export-release "macOS" build/LordsOfAsh.zip
```

The characters, weapons and castle pieces are built in Blender by the scripts in `art/scripts`. The editable files are in `art/blend`.

## Checks

`tools/play.tscn` plays scripted scenes in the real game and saves screenshots. It uses its own save slot.

```bash
godot --path . res://tools/play.tscn -- --auto <output folder> <scenario>
```

## Credits and licences

See [CREDITS.md](CREDITS.md). Third-party assets keep their own licences.
