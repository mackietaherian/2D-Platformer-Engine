# D Language Platformer Engine - Milestone 2

A 2D platformer engine built in D language using Entity Component System (ECS) architecture with SDL integration, inspired by NES Ninja Gaiden.

## Features

### Milestone 1 Features (Completed)
- Entity Component System (ECS) architecture
- Basic player movement
- Physics and collision detection
- Jumping mechanics
- Simple rendering system

### Milestone 2 Features (New)
- Wall climbing and wall jumping mechanics
- Advanced movement with air control
- Combat system with combo attacks
- Different attack types (ground, air, wall, dash)
- Health and damage system
- Visual feedback for different states
- Improved animation system
- Target dummies for combat testing

## Controls

- **Movement**: Left/Right Arrow Keys
- **Jump**: Z Key
- **Attack**: X Key
- **Dash**: Space Bar
- **Reset Position**: R Key
- **Toggle Debug Info**: F1 Key
- **Exit**: Escape Key

## Running the Project

For detailed setup and running instructions, see [RUNNING_INSTRUCTIONS.md](RUNNING_INSTRUCTIONS.md)

## Game Mechanics

### Movement Mechanics
- Variable jump height (hold to jump higher)
- Wall sliding when against walls
- Wall jumping
- Air control
- Momentum-based movement

### Combat System
- Different attack types based on context (ground, air, wall)
- Combo system with multiple attacks
- Invulnerability frames
- Health system

## Project Structure

- `src/` - Main engine source code
- `src/ecs/` - Entity Component System implementation
- `src/ecs/components/` - Component definitions
- `src/ecs/systems/` - System implementations

## Credits

- Programming: Mackie Taherian
- Character artwork: created by a third-party artist

The MIT license covers the source code only. The character artwork in `assets/` is not included in that license and may not be reused without the artist's permission.
