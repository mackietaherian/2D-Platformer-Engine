/**
 * Platformer Scene
 * 
 * Main game scene for the platformer game.
 */
module platformer_scene;

import std.stdio;
import std.string;
import std.datetime: MonoTime, Duration;
import std.conv;
import std.format;
import std.math: fmax, fmin; // Required for fmax/fmin functions
import bindbc.sdl;

import sdl_abstraction;
import scene_manager;
import render_text;
import ecs.ecs_manager;
import bubel_ecs;
import player;
import target;
import config_manager;

/**
 * PlatformerScene class implements Scene to provide platformer gameplay.
 */
class PlatformerScene : sdl_abstraction.Scene {
    // ECS Manager
    private ECSManager ecsManager;

    // Player reference
    private player.Player playerObj;

    // Targets for testing combat
    private target.Target[] targets;

    // Rendering resources
    private RenderText debugText;
    private bool showDebug = true;

    // Timing
    private MonoTime startTime;
    private float elapsedTime = 0.0f;
    private float deltaTime = 0.0f;
    private MonoTime lastFrameTime;

    // Screen dimensions
    private int screenWidth;
    private int screenHeight;
    private SDL_Renderer* renderer;

    // World dimensions and camera
    private int worldWidth;
    private int worldHeight;
    private int groundLevel;
    private int cameraX = 0;
    private int cameraY = 0;

    /**
     * Constructor - FULLY REWRITTEN to use config.ini values
     */
    this(SDL_Renderer* renderer, int screenWidth, int screenHeight) {
        this.renderer = renderer;
        
        // Load config values - using the config manager
        auto config = ConfigManager.getInstance();
        
        // Set screen dimensions from config (falling back to parameters if needed)
        this.screenWidth = config.screenWidth > 0 ? config.screenWidth : screenWidth;
        this.screenHeight = config.screenHeight > 0 ? config.screenHeight : screenHeight;
        
        // World dimensions from config - for enemy spawning system
        worldWidth = this.screenWidth * 3;  // 3 screens wide for milestone 3
        worldHeight = this.screenHeight;
        groundLevel = worldHeight - 100;
        
        writeln("Scene dimensions from config: ", this.screenWidth, "x", this.screenHeight);
        writeln("World width: ", worldWidth, " (3 screens wide for enemy spawning system)");
        
        // Initialize text renderer
        debugText = new RenderText();
        
        // Create ECS manager with world dimensions
        ecsManager = new ECSManager(worldWidth, worldHeight, groundLevel, renderer);
        
        // Print loaded config values
        writeln("Using config values:");
        writeln("- Maximum enemies: ", config.maxEnemies);
        writeln("- Enemy spawn interval: ", config.enemySpawnInterval);
        writeln("- Wall jump force: (", config.playerWallJumpForceX, ", ", config.playerWallJumpForceY, ")");
        writeln("- Wall jump control delay: ", config.playerWallJumpControlDelay);
    }

    /**
     * Initialize the scene
     */
    override void initialize() {
        writeln("Initializing Platformer Scene");

        // Create player directly ON the ground level (guaranteed spawn)
        float spawnX = 100.0f;
        float spawnY = groundLevel - 64.0f; // Exact player height (64px)
        
        // Force player to spawn properly on ground
        writeln("[SPAWN] Player spawning at (", spawnX, ", ", spawnY, ")");
        writeln("[SPAWN] Ground level is ", groundLevel);
        
        // Create player at precisely calculated position
        playerObj = new player.Player(ecsManager, spawnX, spawnY);
        
        // CRITICAL: Ensure physics is set up correctly at spawn
        if (playerObj.entityId in ecsManager.physics) {
            // Force initial grounded state
            ecsManager.physics[playerObj.entityId].isGrounded = true;
            ecsManager.physics[playerObj.entityId].isCollidingBottom = true;
            ecsManager.physics[playerObj.entityId].velocityY = 0;
            writeln("[SPAWN] Forced initial grounded state");
        }

        // Create some targets for testing combat
        targets ~= new target.Target(ecsManager, 500, groundLevel - 80);
        targets ~= new target.Target(ecsManager, 1000, groundLevel - 80);
        targets ~= new target.Target(ecsManager, 1500, groundLevel - 80);

        // Create multiple platforms at different positions
        writeln("[PLATFORM-CREATION] Creating SOLID platforms that player CANNOT pass through");
        
        // First platform - lower left
        auto platform1 = ecsManager.createEntity();
        ecsManager.addTransform(platform1, 300, groundLevel - 150, 200, 20);
        ecsManager.addSprite(platform1, 100, 100, 200);
        // CRITICAL FIX: Make platforms completely solid
        ecsManager.addCollider(platform1, true, false, "platform");
        writeln("[PLATFORM-CREATION] Platform 1: Created as solid platform");

        // Second platform - middle
        auto platform2 = ecsManager.createEntity();
        ecsManager.addTransform(platform2, 600, groundLevel - 250, 200, 20);
        ecsManager.addSprite(platform2, 100, 150, 100);
        // CRITICAL FIX: Make platforms completely solid
        ecsManager.addCollider(platform2, true, false, "platform");
        writeln("[PLATFORM-CREATION] Platform 2: Created as solid platform");

        // Third platform - upper right
        auto platform3 = ecsManager.createEntity();
        ecsManager.addTransform(platform3, 900, groundLevel - 350, 200, 20);
        ecsManager.addSprite(platform3, 150, 100, 100);
        // CRITICAL FIX: Make platforms completely solid
        ecsManager.addCollider(platform3, true, false, "platform");
        writeln("[PLATFORM-CREATION] Platform 3: Created as solid platform");

        // Fourth platform - far right
        auto platform4 = ecsManager.createEntity();
        ecsManager.addTransform(platform4, 1200, groundLevel - 200, 200, 20);
        ecsManager.addSprite(platform4, 100, 100, 150);
        // CRITICAL FIX: Make platforms completely solid
        ecsManager.addCollider(platform4, true, false, "platform");
        writeln("[PLATFORM-CREATION] Platform 4: Created as solid platform");

        // Fifth platform - very high
        auto platform5 = ecsManager.createEntity();
        ecsManager.addTransform(platform5, 500, groundLevel - 400, 150, 20);
        ecsManager.addSprite(platform5, 200, 100, 100);
        // CRITICAL FIX: Make platforms completely solid
        ecsManager.addCollider(platform5, true, false, "platform");
        writeln("[PLATFORM-CREATION] Platform 5: Created as solid platform");

        // Start timing
        startTime = MonoTime.currTime;
        lastFrameTime = startTime;
    }

    /**
     * Process user input
     */
    override void handleEvent(SDL_Event event) {
        // Pass event to ECS
        ecsManager.handleEvent(event);

        // Handle specific keys
        if (event.type == SDL_KEYDOWN) {
            switch (event.key.keysym.scancode) {
                case SDL_SCANCODE_F1:
                    // Toggle debug info
                    showDebug = !showDebug;
                    break;
                case SDL_SCANCODE_R:
                    // Reset player position
                    if (playerObj !is null) {
                        playerObj.reset(100, 350);
                    }
                    break;
                default:
                    break;
            }
        }
    }

    /**
     * Update game state
     */
    override void update() {
        // Calculate delta time
        MonoTime currentTime = MonoTime.currTime;
        deltaTime = (currentTime - lastFrameTime).total!"usecs" / 1_000_000.0f;
        lastFrameTime = currentTime;

        // Limit delta time in case of breakpoints
        if (deltaTime > 0.1f) deltaTime = 0.1f;

        // Update total elapsed time
        elapsedTime += deltaTime;

        // Update ECS world
        ecsManager.update(deltaTime);

        // Update player
        if (playerObj !is null) {
            playerObj.update(deltaTime);

            // Update camera to follow player
            updateCamera();
        }

        // Update existing targets and handle spawning (MILESTONE 3)
        foreach (target; targets) {
            target.update(deltaTime);
        }

        // Update target spawning system
        Target.updateAll(ecsManager, deltaTime, worldWidth, groundLevel);
    }

    /**
     * Render the scene
     * MILESTONE 3: Added blue gradient background
     */
    override void render() {
        // Clear the screen with a dark blue color (base of gradient)
        SDL_SetRenderDrawColor(renderer, 20, 40, 80, 255);
        SDL_RenderClear(renderer);
        
        // Draw blue gradient background (lighten toward the top)
        // This creates a much nicer visual effect than a solid background
        for (int y = 0; y < screenHeight; y++) {
            // Calculate gradient color (darker at bottom, lighter at top)
            ubyte blueValue = cast(ubyte)(80 + ((screenHeight - y) * 80) / screenHeight);
            ubyte greenValue = cast(ubyte)(40 + ((screenHeight - y) * 20) / screenHeight);
            
            // Set the color for this gradient line
            SDL_SetRenderDrawColor(renderer, 20, greenValue, blueValue, 255);
            
            // Draw horizontal line for gradient
            SDL_RenderDrawLine(renderer, 0, y, screenWidth, y);
        }
        
        // Set camera translation
        SDL_Rect viewport;
        viewport.x = -cameraX;
        viewport.y = -cameraY;
        viewport.w = screenWidth;
        viewport.h = screenHeight;

        // Render ECS world entities
        ecsManager.render();

        // Hide the red attack hitbox, we use the attack animation sprites now
        // The attack animation is handled by the animated sprite system

        // Render debug information
        if (showDebug) {
            renderDebugInfo();
        }
    }

    /**
     * Clean up resources
     */
    override void cleanup() {
        writeln("Cleaning up Platformer Scene");
    }

    /**
     * Update camera position to smoothly follow player
     * Uses the improved camera system
     */
    private void updateCamera() {
        if (playerObj is null) return;

        float playerX = playerObj.getPositionX();
        float playerY = playerObj.getPositionY();
        float playerVelX = 0;
        
        // Get player velocity if physics component exists
        if (playerObj.entityId in ecsManager.physics) {
            playerVelX = ecsManager.physics[playerObj.entityId].velocityX;
        }

        // Update camera position
        ecsManager.cameraSystem.updateCamera(cast(int)playerX, cast(int)playerY, cast(int)playerVelX);

        // Apply camera position to the scene
        cameraX = *ecsManager.cameraSystem.cameraX;
        cameraY = *ecsManager.cameraSystem.cameraY;
    }

    /**
     * Render debug information
     */
    private void renderDebugInfo() {
        // Calculate FPS
        float fps = 1.0f / deltaTime;

        // Create debug text
        string debugString = format(
            "FPS: %.1f\nTime: %.1f\nPos: (%d, %d)\n", 
            fps, elapsedTime, 
            playerObj !is null ? cast(int)playerObj.getPositionX() : 0,
            playerObj !is null ? cast(int)playerObj.getPositionY() : 0
        );

        // Add player state if available
        if (playerObj !is null) {
            debugString ~= format("Health: %d\nState: %s\n", 
                playerObj.getHealth(), playerObj.getStateString());
        }

        // Render text
        debugText.renderText(renderer, debugString, 10, 10);
    }
}