/**
 * Main Application
 * 
 * Entry point for the 2D platformer engine.
 */
module main;

import std.stdio;
import std.string;
import std.datetime;
import std.conv;
import core.time;

import bindbc.sdl;
import bindbc.sdl.image;

import sdl_abstraction;
import scene_manager;
import platformer_scene;
import config_manager;

/**
 * Application class handles SDL initialization and game loop
 */
class Application {
    // Window properties
    private {
        string title = "D-Quest: The Platformer Adventure - Professional Edition";
        int width;
        int height;
        bool fullscreen;
        bool running = true;
    }
    
    // Config reference
    private ConfigManager config;
    
    // SDL objects
    private {
        SDL_Window* window;
        SDL_Renderer* renderer;
    }
    
    // Game objects
    private {
        SceneManager sceneManager;
    }
    
    /**
     * Constructor - sets up the application with the config settings
     */
    this() {
        // Load configuration
        config = ConfigManager.getInstance();
        
        // Set window properties from config
        width = config.screenWidth;
        height = config.screenHeight;
        fullscreen = config.fullscreen;
        
        writeln("Application initialized with screen size: ", width, "x", height, 
                ", fullscreen: ", fullscreen);
    }
    
    /**
     * Run the application
     */
    int run() {
        // Initialize SDL
        if (!initSDL()) {
            return 1;
        }
        
        // Create window and renderer
        if (!createWindow()) {
            cleanup();
            return 1;
        }
        
        // Initialize game
        init();
        
        // Run game loop
        gameLoop();
        
        // Clean up
        cleanup();
        
        return 0;
    }
    
    /**
     * Initialize SDL libraries
     */
    private bool initSDL() {
        // Load the SDL shared library
        SDLSupport ret = loadSDL();
        
        if (ret != sdlSupport) {
            if (ret == SDLSupport.noLibrary) {
                writeln("SDL shared library failed to load");
            } else if (ret == SDLSupport.badLibrary) {
                writeln("SDL shared library failed to load due to missing symbols");
            }
            return false;
        }
        
        // Initialize SDL
        if (SDL_Init(SDL_INIT_VIDEO | SDL_INIT_TIMER) < 0) {
            writeln("SDL initialization failed: ", fromStringz(SDL_GetError()));
            return false;
        }
        
        // Load SDL_image shared library
        SDLImageSupport sdlImageRet = loadSDLImage();
        if (sdlImageRet != sdlImageSupport) {
            if (sdlImageRet == SDLImageSupport.noLibrary) {
                writeln("SDL_image shared library failed to load");
            } else if (sdlImageRet == SDLImageSupport.badLibrary) {
                writeln("SDL_image shared library failed to load due to missing symbols");
            }
            return false;
        }
        
        // Initialize SDL_image
        if (IMG_Init(IMG_INIT_PNG | IMG_INIT_JPG) == 0) {
            writeln("SDL_image initialization failed: ", fromStringz(IMG_GetError()));
            return false;
        }
        
        writeln("SDL and SDL_image initialized successfully");
        return true;
    }
    
    /**
     * Create SDL window and renderer
     */
    private bool createWindow() {
        // Set rendering quality
        SDL_SetHint(SDL_HINT_RENDER_SCALE_QUALITY, "1");
        
        // Window flags
        SDL_WindowFlags flags = SDL_WINDOW_SHOWN;
        if (fullscreen) {
            flags |= SDL_WINDOW_FULLSCREEN;
        }
        
        // Create window
        window = SDL_CreateWindow(
            toStringz(title),
            SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED,
            width, height,
            flags
        );
        
        if (window is null) {
            writeln("Window creation failed: ", fromStringz(SDL_GetError()));
            return false;
        }
        
        // Create renderer with explicit settings
        renderer = SDL_CreateRenderer(
            window, -1,
            SDL_RENDERER_ACCELERATED | SDL_RENDERER_PRESENTVSYNC
        );
        
        // Initialize renderer color and clear the screen
        SDL_SetRenderDrawColor(renderer, 40, 44, 52, 255);
        SDL_RenderClear(renderer);
        SDL_RenderPresent(renderer);
        
        if (renderer is null) {
            writeln("Renderer creation failed: ", fromStringz(SDL_GetError()));
            return false;
        }
        
        // Set blend mode for transparency
        SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND);
        
        return true;
    }
    
    /**
     * Initialize game components
     */
    private void init() {
        // Create scene manager
        sceneManager = new SceneManager(renderer);
        
        // Add platformer scene
        auto platformerScene = new PlatformerScene(renderer, width, height);
        sceneManager.addScene("platformer", platformerScene);
        sceneManager.setActiveScene("platformer");
        
        // Initialize active scene
        sceneManager.initializeActiveScene();
    }
    
    /**
     * Main game loop
     */
    private void gameLoop() {
        MonoTime lastTime = MonoTime.currTime;
        MonoTime currentTime;
        Duration frameTime;
        
        // Target time per frame for 60 FPS
        auto targetFrameTime = dur!"msecs"(16);
        
        // Event handling
        SDL_Event event;
        
        // Main loop
        while (running) {
            // Calculate delta time
            currentTime = MonoTime.currTime;
            frameTime = currentTime - lastTime;
            lastTime = currentTime;
            
            float deltaTime = frameTime.total!"usecs" / 1_000_000.0f;
            
            // Cap delta time to avoid spiral of death
            if (deltaTime > 0.25f) deltaTime = 0.25f;
            
            // Process events
            while (SDL_PollEvent(&event)) {
                if (event.type == SDL_QUIT) {
                    running = false;
                } else if (event.type == SDL_KEYDOWN && event.key.keysym.sym == SDLK_ESCAPE) {
                    running = false;
                } else {
                    // Pass event to scene manager
                    sceneManager.handleEvent(event);
                }
            }
            
            // Update game state
            if (!sceneManager.update(deltaTime)) {
                running = false;
            }
            
            // Render
            sceneManager.render();
            
            // Delay to maintain frame rate
            auto elapsed = MonoTime.currTime - currentTime;
            if (elapsed < targetFrameTime) {
                SDL_Delay(cast(uint)((targetFrameTime - elapsed).total!"msecs"));
            }
        }
    }
    
    /**
     * Clean up resources
     */
    private void cleanup() {
        // Clean up scene manager
        if (sceneManager !is null) {
            sceneManager.cleanup();
        }
        
        // Destroy renderer and window
        if (renderer !is null) {
            SDL_DestroyRenderer(renderer);
        }
        
        if (window !is null) {
            SDL_DestroyWindow(window);
        }
        
        // Quit SDL_image and SDL
        IMG_Quit();
        SDL_Quit();
    }
}

/**
 * Main entry point
 */
int main(string[] args) {
    writeln("2D Platformer Engine - Milestone 3");
    writeln("Starting application...");
    
    // Initialize config system first
    writeln("Loading configuration...");
    auto config = ConfigManager.getInstance();
    writeln("Configuration loaded successfully");
    
    auto app = new Application();
    return app.run();
}
