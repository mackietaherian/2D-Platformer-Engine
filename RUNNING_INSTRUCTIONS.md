# Running the 2D Platformer Engine

This document provides detailed instructions for setting up and running the engine on different operating systems.

## Windows Setup

1. **Install D Language**
   - Download and install a D compiler (LDC2 recommended) from [dlang.org](https://dlang.org/download.html)
   - Make sure to add D to your PATH during installation
   - Open a command prompt and type `dub --version` to verify installation

2. **SDL2 Setup**
   - Download the Windows runtime files for [SDL2](https://github.com/libsdl-org/SDL/releases) and [SDL2_image](https://github.com/libsdl-org/SDL_image/releases). Choose version 2 of each, not version 3.
   - Copy `SDL2.dll` and `SDL2_image.dll` into the project folder. Use the x64 versions on a 64-bit system.

3. **Running the Game**
   - Open a command prompt in the project directory
   - Run `dub run` to compile and run the game
   - Alternatively, run `dub build` to just compile the executable

## macOS Setup (Apple silicon)

1. **Install D Language**
   ```bash
   brew install ldc dub
   ```

2. **Install SDL2 and SDL2_image**
   ```bash
   brew install sdl2 sdl2_image
   ```

3. **Running the Game**
   ```bash
   DYLD_LIBRARY_PATH=/opt/homebrew/lib dub run
   ```

## Game Controls

- **Movement**: Left/Right Arrow Keys
- **Jump**: Z Key
- **Attack**: X Key
- **Dash**: Space Bar
- **Reset Position**: R Key
- **Toggle Debug Info**: F1 Key
- **Exit**: Escape Key

## Troubleshooting

### Common Issues

#### SDL2 Not Found
- **Windows**: Make sure `SDL2.dll` and `SDL2_image.dll` are in the project folder
- **macOS**: Check that both are installed with `brew list sdl2 sdl2_image`

#### Compilation Errors
- Make sure you are using a compatible D compiler (LDC2 recommended)
- Run `dub clean` before rebuilding
- Check dub.json configuration for correct dependencies
