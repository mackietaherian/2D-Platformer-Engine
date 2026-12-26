# Running Instructions for D Language Platformer

This document provides detailed instructions for setting up and running the D Language Platformer engine on different operating systems.

## Windows Setup

1. **Install D Language**
   - Download and install a D compiler (LDC2 recommended) from [dlang.org](https://dlang.org/download.html)
   - Make sure to add D to your PATH during installation
   - Open a command prompt and type `dub --version` to verify installation

2. **SDL2 Setup**
   - Download SDL2 development libraries for Windows from [libsdl.org](https://www.libsdl.org/download-2.0.php)
   - Extract the archive
   - Copy these files to your project directory:
     - `SDL2.dll` (from x86 or x64 folder depending on your system)
     - `SDL2.lib` (from lib folder)
     - `SDL2main.lib` (from lib folder)

3. **Running the Game**
   - Open a command prompt in the project directory
   - Run `dub run` to compile and run the game
   - Alternatively, run `dub build` to just compile the executable

## macOS M1/M2 Setup

1. **Install D Language**
   ```bash
   brew install ldc
   ```

2. **Install SDL2**
   ```bash
   brew install sdl2
   ```

3. **Configure the Project for macOS**
   - Ensure your `dub.json` file has the correct library paths for macOS:

   ```json
   "libs-osx": ["SDL2"],
   "lflags-osx": ["-L/opt/homebrew/lib"],
   ```

4. **Running the Game**
   ```bash
   dub run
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
- **Windows**: Ensure SDL2.dll is in the project directory or System32 folder
- **macOS**: Verify SDL2 is installed with `brew list sdl2`

#### Compilation Errors
- Make sure you are using a compatible D compiler (LDC2 recommended)
- Run `dub clean` before rebuilding
- Check dub.json configuration for correct dependencies

#### Multiple Main Functions Error
- If you encounter errors about multiple main functions, comment out the `main()` function in `headless.d` when running the graphical version
