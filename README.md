# 2D Platformer Engine

A 2D platformer engine written in D with SDL2, built around an entity-component system. It includes a playable demo with enemies, inspired by the NES game *Ninja Gaiden*.

Built by Mackie Taherian as a senior project at Yale University, January to May 2025.

![The player facing an enemy below three platforms](docs/screenshot.png)

## Features

**Movement**
- Variable jump height: hold the button longer to jump higher
- Wall sliding and wall jumping
- Dashing in any direction, with a cooldown

**Combat**
- Timed melee attack with its own hit area and cooldown
- Health, damage and brief invulnerability after being hit
- Enemies that move, attack and appear more often over time

**Engine**
- Entity-component system that separates data from behavior
- Physics and collision detection
- Sprite animation driven by player state
- Camera that follows the player
- Scene management
- Gameplay settings loaded from `config.ini`, so movement and enemies can be tuned without recompiling

## Controls

| Action | Key |
| --- | --- |
| Move | Left / Right arrows |
| Jump | Z |
| Attack | X |
| Dash | Space (hold an arrow key to aim) |
| Reset position | R |
| Show or hide debug information | F1 |
| Quit | Escape |

## Running it

You need a D compiler (LDC is recommended), SDL2 and SDL2_image. Then, from the project folder:

```
dub run
```

See [RUNNING_INSTRUCTIONS.md](RUNNING_INSTRUCTIONS.md) for setup steps and troubleshooting.

## Project structure

| Folder | Contents |
| --- | --- |
| `src/` | Game loop, scenes, player, enemies and sprite handling |
| `src/ecs/` | Entity-component system |
| `src/ecs/components/` | Data for each entity, such as physics, input and animation |
| `src/ecs/systems/` | Physics, collision, input, animation, camera and rendering |
| `assets/` | Character sprites |

## Credits

- Programming: Mackie Taherian
- Character artwork: created by a third-party artist
- AI tools were used to assist with parts of the code.

The MIT license covers the source code only. The character artwork in `assets/`, also shown in the screenshot, is not included in that license and may not be reused without the artist's permission.
