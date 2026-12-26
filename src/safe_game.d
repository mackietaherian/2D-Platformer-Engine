/**
 * Safe Game Module
 *
 * A simplified, stripped-down version of the game that initializes only the essential components
 * to validate that the core SDL functionality works.
 *
 * Author: Created for the 2D Platformer Engine
 */
module safe_game;

import std.stdio;
import std.string;
import std.datetime;
import bindbc.sdl;
import bubel_ecs;
import ecs.ecs_manager;

// Screen dimensions
enum SCREEN_WIDTH = 800;
enum SCREEN_HEIGHT = 600;

// Target frame rate
enum FPS = 60;
enum FRAME_DELAY = 1000 / FPS;

/**
 * Run a simple game loop with basic rendering
 *
 * Returns: 0 on success, error code on failure
 */
int runSafeGame() {
    writeln("=== Starting Safe Game Mode ===");
    
    // Load SDL dynamically
    SDLSupport sdlSupport = loadSDL();
    if (sdlSupport == SDLSupport.noLibrary) {
        writeln("Error: SDL shared library failed to load");
        return 1;
    }
    
    writeln("SDL loaded successfully with version: ", sdlSupport);
    
    // Initialize SDL
    if (SDL_Init(SDL_INIT_VIDEO) < 0) {
        writeln("SDL could not initialize! SDL_Error: ", fromStringz(SDL_GetError()));
        return 2;
    }
    
    writeln("SDL initialized successfully");
    
    // Create window
    SDL_Window* window = SDL_CreateWindow("2D Platformer Engine - Safe Mode",
                                         SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED,
                                         SCREEN_WIDTH, SCREEN_HEIGHT,
                                         SDL_WINDOW_SHOWN);
    
    if (!window) {
        writeln("Window could not be created! SDL_Error: ", fromStringz(SDL_GetError()));
        SDL_Quit();
        return 3;
    }
    
    writeln("Window created successfully");
    
    // Create renderer - try software rendering first (most compatible)
    SDL_Renderer* renderer = SDL_CreateRenderer(window, -1, SDL_RENDERER_SOFTWARE);
    if (!renderer) {
        writeln("Software renderer could not be created! SDL_Error: ", fromStringz(SDL_GetError()));
        writeln("Trying with default renderer...");
        
        // Try again with default flags
        renderer = SDL_CreateRenderer(window, -1, 0);
        if (!renderer) {
            writeln("Default renderer could not be created! SDL_Error: ", fromStringz(SDL_GetError()));
            SDL_DestroyWindow(window);
            SDL_Quit();
            return 4;
        }
    }
    
    writeln("Renderer created successfully");
    
    // Initialize ECS system
    ECSManager ecsManager;
    try {
        writeln("Creating ECS Manager...");
        // World dimensions and ground level for Safe Game mode
        int worldWidth = SCREEN_WIDTH;
        int worldHeight = SCREEN_HEIGHT;
        int groundLevel = SCREEN_HEIGHT - 100;
        
        ecsManager = new ECSManager(worldWidth, worldHeight, groundLevel, renderer);
        writeln("ECS Manager created successfully");
    } catch (Exception e) {
        writeln("Failed to create ECS Manager: ", e.msg);
        SDL_DestroyRenderer(renderer);
        SDL_DestroyWindow(window);
        SDL_Quit();
        return 5;
    }
    
    // Timing variables
    MonoTime lastFrameTime = MonoTime.currTime;
    
    // Game loop
    bool quit = false;
    SDL_Event e;
    
    // Create a test entity
    auto testEntity = ecsManager.createEntity();
    ecsManager.addTransform(testEntity, SCREEN_WIDTH / 2 - 50, SCREEN_HEIGHT / 2 - 50, 100, 100);
    ecsManager.addSprite(testEntity, 0, 100, 200);
    
    writeln("Starting game loop...");
    
    while (!quit) {
        // Handle events
        while (SDL_PollEvent(&e) != 0) {
            // User requests quit
            if (e.type == SDL_QUIT) {
                quit = true;
            } else if (e.type == SDL_KEYDOWN) {
                // Press escape to quit
                if (e.key.keysym.sym == SDLK_ESCAPE) {
                    quit = true;
                }
            }
        }
        
        // Calculate delta time
        MonoTime currentTime = MonoTime.currTime;
        Duration frameDuration = currentTime - lastFrameTime;
        float deltaTime = frameDuration.total!"msecs" / 1000.0f;
        lastFrameTime = currentTime;
        
        // Simple animation - rotate the test entity's color
        if (testEntity in ecsManager.sprites) {
            auto sprite = ecsManager.sprites[testEntity];
            ubyte r = sprite.r;
            ubyte g = sprite.g;
            ubyte b = sprite.b;
            
            // Simple color rotation
            sprite.r = g;
            sprite.g = b;
            sprite.b = r;
        }
        
        // Clear screen
        SDL_SetRenderDrawColor(renderer, 40, 44, 52, 255);
        SDL_RenderClear(renderer);
        
        // Render the entities
        ecsManager.render();
        
        // Update screen
        SDL_RenderPresent(renderer);
        
        // Cap framerate
        SDL_Delay(16); // ~60 FPS
    }
    
    // Clean up
    SDL_DestroyRenderer(renderer);
    SDL_DestroyWindow(window);
    SDL_Quit();
    
    writeln("=== Safe Game Mode Completed ===");
    return 0;
}
