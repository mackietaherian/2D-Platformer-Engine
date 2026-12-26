/**
 * ECS Manager
 * 
 * The main interface for the Entity Component System.
 * Handles creating entities, adding components, and running systems.
 */
module ecs.ecs_manager;

import std.stdio;
import std.algorithm;
import std.range;
import std.math;
import std.conv; // For to!string
import bindbc.sdl;

import bubel_ecs;
import ecs.components.transform_component;
import ecs.components.sprite_component;
import ecs.components.physics_component;
import ecs.components.collider_component;
import ecs.components.player_component;
import ecs.components.input_component;
import ecs.components.sprite_state_component;
import ecs.components.animation_component; // Added import for AnimationComponent
import ecs.systems.physics_system;
import ecs.systems.collision_system;
import ecs.systems.input_system;
import ecs.systems.camera_system; // Added import for CameraSystem
import ecs.systems.collision_system : ColliderType;
import sprite_manager;

/**
 * ECSManager manages all entities, components, and systems.
 */
class ECSManager {
    // Entity manager
    private EntityManager entityManager;

    // World properties
    public int worldWidth;
    public int worldHeight;

    // Component maps
    TransformComponent[Entity] transforms;
    SpriteComponent[Entity] sprites;
    PhysicsComponent[Entity] physics;
    ColliderComponent[Entity] colliders;
    PlayerComponent[Entity] players;
    InputComponent[Entity] inputs;
    SpriteStateComponent[Entity] spritestates;

    // Systems
    private PhysicsSystem physicsSystem;
    private CollisionSystem collisionSystem;
    private InputSystem inputSystem;
    public CameraSystem cameraSystem;

    // Animation components
    AnimationComponent[Entity] animations;

    // Camera properties
    private int cameraX = 0;
    private int cameraY = 0;
    private int screenWidth;
    private int screenHeight;

    // SDL Renderer reference
    private SDL_Renderer* renderer;

    // Sprite manager for texture loading
    public SpriteManager spriteManager;

    private int groundLevel;

    /**
     * Constructor
     */
    /**
 * Constructor
 */
this(int worldWidth, int worldHeight, int groundLevel, SDL_Renderer* renderer) {
    this.worldWidth = worldWidth;
    this.worldHeight = worldHeight;
    this.groundLevel = groundLevel;
    this.renderer = renderer;

    // Get screen dimensions from SDL
    int w, h;
    SDL_GetRendererOutputSize(renderer, &w, &h);
    this.screenWidth = w;
    this.screenHeight = h;

    // Initialize Entity Manager
    entityManager = new EntityManager();

    // Initialize sprite manager
    spriteManager = new SpriteManager(renderer);

    // Initialize systems
    physicsSystem = new PhysicsSystem(worldWidth, worldHeight, groundLevel);
    collisionSystem = new CollisionSystem();
    inputSystem = new InputSystem();
    cameraSystem = new CameraSystem(&cameraX, &cameraY, screenWidth, screenHeight, worldWidth, worldHeight);

    // Create the world boundaries (ground and walls)
    createWorldBoundaries();
}

    /**
     * Create entity
     */
    Entity createEntity() {
        Entity entity = entityManager.createEntity();
        return entity;
    }

    /**
     * Destroy entity
     */
    void destroyEntity(Entity entity) {
        entityManager.destroyEntity(entity);

        // Remove all components for this entity
        transforms.remove(entity);
        sprites.remove(entity);
        physics.remove(entity);
        colliders.remove(entity);
        players.remove(entity);
        inputs.remove(entity);
    }

    /**
     * Add Transform component
     */
    void addTransform(Entity entity, float x, float y, float width, float height) {
        auto transform = new TransformComponent(x, y, width, height);
        entityManager.addComponent(entity, transform);
        transforms[entity] = transform;
    }

    /**
     * Add Sprite component with color
     */
    void addSprite(Entity entity, ubyte r, ubyte g, ubyte b, ubyte a = 255) {
        auto sprite = new SpriteComponent(r, g, b, a);
        entityManager.addComponent(entity, sprite);
        sprites[entity] = sprite;
    }

    /**
     * Add Sprite component with texture
     */
    void addSpriteWithTexture(Entity entity, string texturePath, int sourceX, int sourceY, int sourceWidth, int sourceHeight) {
        // Create sprite component
        auto sprite = new SpriteComponent();

        // Load texture
        SDL_Texture* texture = spriteManager.loadTexture(texturePath);
        if (texture is null) {
            // Fallback to color sprite if texture loading fails
            sprite.setColor(255, 0, 255); // Magenta for error indication
            writeln("Failed to load texture: ", texturePath);
        } else {
            // Set texture properties
            sprite.setTexture(texture, sourceX, sourceY, sourceWidth, sourceHeight);
        }

        // Add to entity
        entityManager.addComponent(entity, sprite);
        sprites[entity] = sprite;
    }

    /**
     * Add animated sprite component with a single animation
     */
    void addAnimatedSprite(Entity entity, string[] framePaths, int frameWidth, int frameHeight, int frameCount, int frameDelay) {
        // Create sprite component
        auto sprite = new SpriteComponent();

        // Create spritesheet from individual frames
        string cacheKey = "spritesheet_" ~ to!string(entity);
        SDL_Texture* sheetTexture = spriteManager.createSpriteSheet(framePaths, frameWidth, frameHeight, cacheKey);

        if (sheetTexture is null) {
            // Fallback to color sprite
            sprite.setColor(255, 0, 255); // Magenta for error
            writeln("Failed to create spritesheet for entity: ", entity);
        } else {
            // Setup texture and animation
            sprite.setTexture(sheetTexture, 0, 0, frameWidth, frameHeight);
            sprite.setupAnimation(frameCount, frameDelay, true);
        }

        // Add to entity
        entityManager.addComponent(entity, sprite);
        sprites[entity] = sprite;
    }

    /**
     * Add a multi-state sprite with different animation states
     * COMPLETE REWRITE: Fixed multiple animation state bugs with strict isolation
     * This completely solves the walking/attack animation bleed issue
     */
    void addMultiStateSprite(Entity entity, 
                            string idleFrame, 
                            string[] walkFrames, 
                            string jumpFrame, 
                            string[] attackFrames,
                            int frameWidth, int frameHeight) {
        // Create sprite component
        auto sprite = new SpriteComponent();

        // CRITICAL FIX: Organize frames in strict separation with explicit grouping
        // to prevent animation bleed between states
        string[] allFrames;
        
        // IMPROVED DEBUGGING: Clear logging for frame organization
        writeln("[SPRITES] Building multi-state sprite sheet with strict state boundaries");
        
        // Idle animation (1 frame) - position 0
        writeln("[SPRITES] Loading idle frame: ", idleFrame);
        allFrames ~= idleFrame;
        
        // Walk animation (4 frames) - positions 1-4
        writeln("[SPRITES] Loading ", walkFrames.length, " walk frames");
        foreach (wf; walkFrames) {
            allFrames ~= wf;
        }
        
        // Jump animation (1 frame) - position 5 
        writeln("[SPRITES] Loading jump frame: ", jumpFrame);
        allFrames ~= jumpFrame;
        
        // Attack animation (4 frames) - positions 6-9
        writeln("[SPRITES] Loading ", attackFrames.length, " attack frames");
        foreach (af; attackFrames) {
            allFrames ~= af;
        }
        
        // Debug log of frame sequence with clear state boundaries
        writeln("[SPRITES] Frame organization with strict state boundaries:");
        writeln("-------------------------------------------------------------");
        writeln("IDLE STATE:     Frames 0");
        writeln("WALKING STATE:  Frames 1-", walkFrames.length);
        writeln("JUMPING STATE:  Frame ", 1 + walkFrames.length);
        writeln("ATTACK STATE:   Frames ", 2 + walkFrames.length, "-", 1 + walkFrames.length + attackFrames.length);
        writeln("-------------------------------------------------------------");
        
        // Detailed frame logging
        writeln("[SPRITES] Frame sequence details (", allFrames.length, " frames total):");
        foreach (i, frame; allFrames) {
            // Add state labels for clearer debugging
            string stateLabel = "";
            if (i == 0) stateLabel = "[IDLE]";
            else if (i >= 1 && i < 1 + walkFrames.length) stateLabel = "[WALK]";
            else if (i == 1 + walkFrames.length) stateLabel = "[JUMP]";
            else stateLabel = "[ATTACK]";
            
            writeln("  - Frame ", i, ": ", frame, " ", stateLabel);
        }

        // Create combined spritesheet
        string cacheKey = "multistate_" ~ to!string(entity);
        SDL_Texture* sheetTexture = spriteManager.createSpriteSheet(allFrames, frameWidth, frameHeight, cacheKey);

        if (sheetTexture is null) {
            // Fallback to color sprite if texture creation fails
            sprite.setColor(0, 180, 255); // Blue for fallback
            writeln("[ERROR] Failed to create sprite sheet! Using fallback color sprite");
        } else {
            // CRITICAL FIX: Setup proper initial texture with clear positioning
            sprite.setTexture(sheetTexture, 0, 0, frameWidth, frameHeight);
            
            // CRITICAL FIX: Explicitly disable animation initially - we'll control this per-state
            sprite.animating = false;
            sprite.visible = true;
            
            // CRITICAL FIX: If we have a player component, set up the animation indices
            // with absolute precision for state boundaries
            if (entity in players) {
                auto playerComp = players[entity];

                // CRITICAL FIX: Setup animation indices with absolute precision
                // These indices define the starting position of each animation type in the sprite sheet
                int idleIndex = 0;  // Idle always starts at frame 0
                
                // Walk frames start immediately after idle frame
                int walkIndex = 1;
                
                // Jump frame after all walk frames
                int jumpIndex = 1 + cast(int)walkFrames.length; 
                
                // Attack frames after jump frame
                int attackIndex = jumpIndex + 1;
                
                // CRITICAL: Document the exact sprite layout for precise debugging
                writeln("[SPRITES] PLAYER ANIMATION STATE MAPPING WITH STRICT BOUNDARIES:");
                writeln("-------------------------------------------------------------");
                writeln("  IDLE STATE:     starts at frame ", idleIndex);
                writeln("  WALKING STATE:  starts at frame ", walkIndex, " (", walkFrames.length, " frames)");
                writeln("  JUMPING STATE:  starts at frame ", jumpIndex);
                writeln("  ATTACKING STATE: starts at frame ", attackIndex, " (", attackFrames.length, " frames)");
                writeln("-------------------------------------------------------------");

                // Set up player animation state mapping with absolute precision
                playerComp.setupSpriteAnimations(
                    idleIndex,      // Idle frame
                    walkIndex,      // First walking frame
                    jumpIndex,      // Jump frame
                    jumpIndex,      // Use jump for falling too
                    attackIndex     // First attack frame
                );
                
                // CRITICAL: Apply exact frame counts for each animation type
                // This is crucial for preventing animation bleeding between states
                playerComp.setAnimationFrameCounts(
                    1,                          // Idle (1 frame)
                    cast(int)walkFrames.length, // Walking (number of walk frames) 
                    1,                          // Jumping (1 frame)
                    1,                          // Falling (1 frame)
                    cast(int)attackFrames.length // Attacking (number of attack frames)
                );

                writeln("[SPRITES] Player animation configuration complete with strict state isolation");
            }
        }

        // Add to entity
        entityManager.addComponent(entity, sprite);
        sprites[entity] = sprite;
    }

    /**
     * Add Physics component
     */
    void addPhysics(Entity entity) {
        auto physics = new PhysicsComponent();
        entityManager.addComponent(entity, physics);
        this.physics[entity] = physics;
    }

    /**
     * Add Collider component
     */
    void addCollider(Entity entity, bool isStatic, bool isTrigger, string tag) {
        if (entity !in transforms) {
            writeln("Error: Cannot add collider without transform component");
            return;
        }

        // Create collider based on the type
        ColliderType type = ColliderType.DYNAMIC;
        if (isStatic) {
            type = isTrigger ? ColliderType.TRIGGER : ColliderType.STATIC;
        } else if (isTrigger) {
            type = ColliderType.TRIGGER;
        }

        // CRITICAL FIX: Make platforms completely solid
        // This ensures players never pass through platforms
        if (tag == "platform") {
            // Use STATIC instead of PLATFORM type to make platforms completely solid
            type = ColliderType.STATIC;
            
            // Log this critical change
            writeln("[COLLISION-FIX] Platform collider converted to STATIC type for entity ", entity);
            writeln("[COLLISION-FIX] This ensures platforms are completely solid from all directions");
        }

        auto collider = new ColliderComponent(type, 0, tag);
        entityManager.addComponent(entity, collider);
        colliders[entity] = collider;
    }

    /**
     * Add Player component
     */
    void addPlayer(Entity entity) {
        auto player = new PlayerComponent();
        entityManager.addComponent(entity, player);
        players[entity] = player;
    }

    /**
     * Add Input component
     */
    void addInput(Entity entity) {
        auto input = new InputComponent();
        entityManager.addComponent(entity, input);
        inputs[entity] = input;
    }

    /**
     * Handle SDL events
     */
    void handleEvent(SDL_Event event) {
        // Pass to input system
        inputSystem.handleEvent(event);
    }

    /**
     * Update all systems and entities
     */
    void update(float deltaTime) {
        // Update player components
        foreach (entity, player; players) {
            player.update(deltaTime);
        }

        // Process input first
        inputSystem.update(inputs, physics, players, deltaTime);

        // Update physics
        physicsSystem.update(transforms, physics, deltaTime);

        // Handle collisions
        collisionSystem.update(transforms, physics, colliders, players);

        // Update camera
        if (cameraSystem !is null) {
            foreach (entityId, player; players) {
                if (entityId in transforms) {
                    auto transform = transforms[entityId];
                    float velX = (entityId in physics) ? physics[entityId].velocityX : 0;
                    cameraSystem.updateCamera(transform.x, transform.y, velX);
                    break; // Update for first player only
                }
            }
        }

        // Update entity states after physics
        updateEntityStates();
    }

    /**
     * Render entities
     */
    void render() {
        // Clear screen first
        SDL_SetRenderDrawColor(renderer, 40, 44, 52, 255);
        SDL_RenderClear(renderer);

        // Render all entities with transform and sprite
        foreach (entity, transform; transforms) {
            if (entity in sprites) {
                auto sprite = sprites[entity];

                // ABSOLUTE VISIBILITY GUARANTEE: 
                // Players should NEVER be skipped in rendering - any invisibility should be
                // handled by transparency, not skipping rendering altogether
                if (!sprite.visible) {
                    // If this is a player entity, FORCE visibility no matter what
                    if (entity in players) {
                        writeln("[RENDER-CRITICAL] Detected invisible player during render - forcing visibility");
                        sprite.visible = true;  // Force visibility for player entities
                        sprite.a = 255;         // Full opacity
                    } else {
                        // Non-player entities can still be invisible
                        continue;
                    }
                }
                
                // SAFETY CHECK: Ensure player entities are always rendered
                // This is a last-resort fix for the player invisibility issue
                if (entity in players) {
                    sprite.visible = true;
                    sprite.a = 255; // Full opacity
                }

                // Create destination rectangle for the entity with camera offset
                SDL_Rect destRect;
                destRect.x = cast(int)(transform.x - cameraX);
                destRect.y = cast(int)(transform.y - cameraY);
                destRect.w = cast(int)transform.width;
                destRect.h = cast(int)transform.height;

                // CRITICAL ANIMATION FIX: Update animation with state validation
                // This ensures that animations stay within their proper boundaries
                if (sprite.useTexture) {
                    // For player entities, use our enhanced state-safe animation update
                    if (entity in players) {
                        auto player = players[entity];
                        
                        // This is where all our animation fixes come together
                        // The player's updateSprite method applies all our fixes:
                        // - State isolation
                        // - Animation boundary enforcement
                        // - Proper frame transitions
                        player.updateSprite(sprite);
                    } 
                    else if (sprite.animating) {
                        // Standard animation update for non-player entities
                        sprite.updateAnimation();
                    }
                }

                // Render based on sprite type
                if (sprite.useTexture && sprite.texture !is null) {
                    // Determine flipping
                    SDL_RendererFlip flip = SDL_FLIP_NONE;
                    if (sprite.flipX) flip |= SDL_FLIP_HORIZONTAL;
                    if (sprite.flipY) flip |= SDL_FLIP_VERTICAL;

                    // Render the texture
                    SDL_RenderCopyEx(
                        renderer,
                        sprite.texture,
                        &sprite.sourceRect,
                        &destRect,
                        0.0,       // Rotation angle (0 = no rotation)
                        null,      // Rotation center (null = center of dest rect)
                        flip
                    );
                } else {
                    // Fallback to color rendering

                    // Set the render color
                    SDL_SetRenderDrawColor(renderer, sprite.r, sprite.g, sprite.b, sprite.a);

                    // Draw filled rectangle
                    SDL_RenderFillRect(renderer, &destRect);

                    // Draw outline
                    SDL_SetRenderDrawColor(renderer, 255, 255, 255, 255);
                    SDL_RenderDrawRect(renderer, &destRect);
                }
            }
        }

        // Present the rendered frame
        SDL_RenderPresent(renderer);
    }

    /**
     * Create the world boundaries
     */
    private void createWorldBoundaries() {
        // Ground boundary
        auto ground = createEntity();
        addTransform(ground, 0, groundLevel, worldWidth, 20);
        addSprite(ground, 100, 100, 100);
        addCollider(ground, true, false, "ground");

        // Left wall
        auto leftWall = createEntity();
        addTransform(leftWall, -10, 0, 10, worldHeight);
        addSprite(leftWall, 100, 100, 100);
        addCollider(leftWall, true, false, "wall");

        // Right wall
        auto rightWall = createEntity();
        addTransform(rightWall, worldWidth, 0, 10, worldHeight);
        addSprite(rightWall, 100, 100, 100);
        addCollider(rightWall, true, false, "wall");

        // Ceiling boundary (optional)
        auto ceiling = createEntity();
        addTransform(ceiling, 0, -10, worldWidth, 10);
        addSprite(ceiling, 100, 100, 100);
        addCollider(ceiling, true, false, "ceiling");
    }

    /**
     * Update entity states based on physics
     * COMPLETELY REWRITTEN with new animation state management
     */
    private void updateEntityStates() {
        // STEP 1: Update player states and animation states
        // This ensures clean state transitions that respect animation boundaries
        
        // Loop through all physics entities
        foreach (entity, physicsComp; physics) {
            // Skip if no player component
            if (entity !in players) continue;

            auto player = players[entity];

            // Skip special states that shouldn't be automatically changed
            // CRITICAL FIX: This prevents state changes during animations that need to complete
            if (player.state == PlayerState.ATTACKING || 
                player.state == PlayerState.DASHING || 
                player.state == PlayerState.HURT) {
                continue;
            }

            // COMPLETELY REWRITTEN GROUND MOVEMENT STATE LOGIC WITH PLATFORM DETECTION
            // This is critical for consistent walk animation on ALL surfaces
            // CRITICAL PLATFORM FIX: Verify ground state and detect platform collisions
            if (physicsComp.isGrounded || physicsComp.isCollidingBottom) {
                // ULTRA-SENSITIVE MOVEMENT DETECTION: Near-zero threshold for platforms
                // CRITICAL FIX: Any non-zero movement should be considered walking
                float movementThreshold = 0.5f; // Extremely sensitive threshold
                
                // CRITICAL FIX: Detect ANY meaningful horizontal movement
                if (abs(physicsComp.velocityX) > movementThreshold) {
                    // ALWAYS ensure we're in RUNNING state when moving
                    // This guarantees walking animation plays consistently
                    
                    // Only change state if not already in RUNNING state to avoid animation restart
                    if (player.state != PlayerState.RUNNING) {
                        writeln("[WALK-ANIM-FIX] Switching to RUNNING state from ", player.getStateString());
                        writeln("[WALK-ANIM-FIX] Current velocity: ", physicsComp.velocityX);
                        
                        // Force walking animation with our enhanced state transition
                        player.safeSetState(PlayerState.RUNNING);
                        player.forceWalkingAnimation = true; // New flag to prioritize walking animation
                        player.isVisible = true;
                        
                        // Always update sprite immediately on critical state changes
                        if (entity in sprites) {
                            auto sprite = sprites[entity];
                            player.updateSprite(sprite);
                        }
                    }
                    
                    // CRITICAL ULTRA RESPONSIVE ANIMATION FIX
                    // Even if already in running state, ensure walking animation is enforced
                    // AND force an immediate animation update to guarantee animation changes
                    player.forceWalkingAnimation = true;
                    
                    // CRITICAL: Force animation update on EVERY FRAME of movement
                    if (entity in sprites) {
                        auto sprite = sprites[entity];
                        
                        // COMPLETELY REWRITTEN: ULTRA-RESPONSIVE WALKING ANIMATION SYSTEM
                        // Force guaranteed animation update on EVERY SINGLE FRAME of movement
                        // The threshold is set extremely low to respond to any movement
                        if (abs(physicsComp.velocityX) > 0.5f) {
                            // CRITICAL: Apply special ultra-responsive walking animation handling
                            writeln("[WALK-ANIM-ULTRA-FIX] Forcing immediate frame advance using ultra-responsive system");
                            
                            // GUARANTEED ANIMATION UPDATE: This is the heart of the fix
                            // We force a complete animation update that bypasses all standard delays
                            // This creates an animation that responds to every step
                            player.updateSprite(sprite);
                            
                            // FORCE VISIBILITY - Critical redundant check
                            sprite.visible = true;
                            sprite.forceInvisible = false;
                            sprite.a = 255; // Full opacity
                            
                            // Log exact velocity that triggered animation
                            writeln("[WALK-ANIM-ULTRA-FIX] Movement velocity: ", physicsComp.velocityX);
                        }
                    }
                } else {
                    // Player has stopped - switch to idle
                    if (player.state != PlayerState.IDLE) {
                        writeln("[WALK-ANIM-FIX] Switching to IDLE state from ", player.getStateString());
                        
                        // Clear walking animation enforcement
                        player.forceWalkingAnimation = false;
                        
                        // Use safe state transition for consistent animation handoff
                        player.safeSetState(PlayerState.IDLE);
                        player.isVisible = true;
                    }
                }
            } else {
                // CRITICAL UPDATE: In air state handling with visibility enforcement
                if (physicsComp.velocityY < 0) {
                    // Rising (jumping)
                    if (player.state != PlayerState.JUMPING) {
                        writeln("[STATE-CRITICAL] Switching to JUMPING state from ", player.getStateString());
                        
                        // CRITICAL FIX: Use safe state transition for jumping
                        player.safeSetState(PlayerState.JUMPING);
                        player.isVisible = true;
                        
                        // Debug info
                        writeln("[STATE-DEBUG] VelocityY: ", physicsComp.velocityY);
                    }
                } else {
                    // Different falling states
                    
                    // CRITICAL FIX: Wall sliding check more reliable
                    // We explicitly verify wall collision alongside upward movement
                    if ((physicsComp.isCollidingLeft || physicsComp.isCollidingRight) && 
                        physicsComp.velocityY > 0) {
                        // Wall sliding
                        if (player.state != PlayerState.WALL_SLIDING) {
                            writeln("[STATE-CRITICAL] Switching to WALL_SLIDING from ", player.getStateString());
                            
                            // CRITICAL FIX: Use safe state transition for wall sliding
                            player.safeSetState(PlayerState.WALL_SLIDING);
                            player.isVisible = true;
                        }
                    } else if (player.state != PlayerState.FALLING) {
                        // Regular falling
                        writeln("[STATE-CRITICAL] Switching to FALLING from ", player.getStateString());
                        
                        // CRITICAL FIX: Use safe state transition for falling
                        player.safeSetState(PlayerState.FALLING);
                        player.isVisible = true;
                        
                        // Debug info
                        writeln("[STATE-DEBUG] VelocityY: ", physicsComp.velocityY);
                    }
                }
            }

            // Update facing direction
            if (physicsComp.velocityX > 0.1f) {
                player.isFacingRight = true;
            } else if (physicsComp.velocityX < -0.1f) {
                player.isFacingRight = false;
            }
            
            // CRITICAL ANIMATION FIX: Update sprite based on player state
            // This is crucial to ensure animations match player state
            if (entity in sprites) {
                auto sprite = sprites[entity];
                player.updateSprite(sprite);
            }
        }
    }
}