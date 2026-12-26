/**
 * Player
 * 
 * Player character implementation using the ECS architecture.
 * 
 * Author: Created for the 2D Platformer Engine
 */
module player;

import std.stdio;
import std.math;

import bindbc.sdl;
import bubel_ecs;

import ecs.ecs_manager;
import ecs.components.transform_component;
import ecs.components.physics_component;
import ecs.components.sprite_component;
import ecs.components.collider_component;
import ecs.components.player_component;
import ecs.components.input_component;
import target;

/**
 * Player class provides player-specific functionality
 */
class Player {
    // Movement properties
    private float moveSpeed = 300.0f;
    private float jumpForce = 500.0f;

    // Player dimensions - UPDATED to match GameFoundation-2 version
    private float playerWidth = 40.0f;
    private float playerHeight = 64.0f;  // Reduced height to match older version

    // Entity ID
    public bubel_ecs.Entity entityId;
    private ECSManager ecsManager;

    // State tracking
    private bool facingRight = true;
    private bool attacking = false;
    private float attackCooldown = 0.0f;

    // Attack animation state
    private float attackAnimationDuration = 0.4f; // Duration of attack animation in seconds
    private float attackAnimationTimer = 0.0f;    // Timer for current attack animation

    /**
     * Check if player is attacking
     */
    public bool isAttacking() {
        if (entityId !in ecsManager.players) {
            return false;
        }
        return ecsManager.players[entityId].state == PlayerState.ATTACKING;
    }

    /**
     * Check if player is facing right
     */
    public bool isFacingRight() {
        if (entityId !in ecsManager.players) {
            return true;
        }
        return facingRight;
    }

    // MILESTONE 4: Attack animation
    private Entity attackHitboxEntity = 0;  // 0 represents no entity
    private float hitboxVisibleTime = 0.3f;  // How long to show the attack animation
    private float hitboxTimer = 0.0f;
    private int attackDirection = 1;  // 1 = right, -1 = left

    /**
     * Constructor
     * 
     * Params:
     *   ecsManager = The ECS manager
     *   x = Initial X position
     *   y = Initial Y position
     */
    this(ECSManager ecsManager, float x, float y) {
        this.ecsManager = ecsManager;

        // Create entity
        entityId = ecsManager.createEntity();

        // Add components with updated dimensions
        ecsManager.addTransform(entityId, x, y, playerWidth, playerHeight);

        // Add physics and other components first
        ecsManager.addPhysics(entityId);

        // Set entity type for proper physics behavior and platform edge detection
        if (entityId in ecsManager.physics) {
            ecsManager.physics[entityId].entityType = "player";
            writeln("Set player physics entityType for proper behavior");
        }

        ecsManager.addCollider(entityId, false, false, "player");
        ecsManager.addInput(entityId);
        ecsManager.addPlayer(entityId);

        // Define all sprite animation frames
        string idleFrame = "./assets/idle.png";
        string jumpFrame = "./assets/jump.png";
        string[] walkFrames = [
            "./assets/walk1.png", 
            "./assets/walk2.png", 
            "./assets/walk3.png", 
            "./assets/walk4.png"
        ];
        string[] attackFrames = [
            "./assets/attack1.png", 
            "./assets/attack2.png", 
            "./assets/attack3.png", 
            "./assets/attack4.png"
        ];

        // Check if sprite files exist before proceeding
        bool spritesExist = ecsManager.spriteManager.fileExists(idleFrame) && 
                          ecsManager.spriteManager.fileExists(walkFrames[0]) &&
                          ecsManager.spriteManager.fileExists(jumpFrame) &&
                          ecsManager.spriteManager.fileExists(attackFrames[0]);

        if (spritesExist) {
            // Add multi-state sprite with all animations combined
            ecsManager.addMultiStateSprite(
                entityId, 
                idleFrame,
                walkFrames,
                jumpFrame,
                attackFrames,
                64, 64
            );

            writeln("Player sprite with multi-state animations set up successfully");
        } else {
            // Fallback to simple color-based sprite if assets not found
            ecsManager.addSprite(entityId, 0, 180, 255);  // Blue for player
            writeln("Warning: Player sprite assets not found, using color sprite");
        }

        writeln("Player created at position (", x, ", ", y, ")");
    }

    /**
     * Update player state
     * 
     * Params:
     *   deltaTime = Time elapsed since last frame
     */
    void update(float deltaTime) {
        if (entityId !in ecsManager.players || 
            entityId !in ecsManager.transforms || 
            entityId !in ecsManager.sprites) {
            return;
        }

        // Get required components
        auto player = ecsManager.players[entityId];
        auto sprite = ecsManager.sprites[entityId];
        auto transform = ecsManager.transforms[entityId];

        // Update attack cooldown
        if (attackCooldown > 0) {
            attackCooldown -= deltaTime;
        }

        // Handle attack animation timing
        if (player.state == PlayerState.ATTACKING) {
            // Track attack animation duration
            attackAnimationTimer += deltaTime;

            // If attack animation is complete, return to idle/previous state
            if (attackAnimationTimer >= attackAnimationDuration) {
                attackAnimationTimer = 0.0f;

                // Only reset state if we're still in attacking state
                // (another system might have already changed it)
                if (player.state == PlayerState.ATTACKING) {
                    if (entityId in ecsManager.physics && ecsManager.physics[entityId].isGrounded) {
                        player.state = PlayerState.IDLE;
                    } else {
                        player.state = PlayerState.FALLING;
                    }
                    player.isAttacking = false;
                    writeln("Attack animation complete");
                }
            }
        }

        // MILESTONE 4: Update hitbox collision timer
        if (hitboxTimer > 0) {
            hitboxTimer -= deltaTime;
        }

        // Check for new attack input
        if (player.isAttacking && attackAnimationTimer == 0.0f) {
            performAttack(transform, player);
        }

        // Update color based on player state
        updateVisualState(player, sprite);
    }

    /**
     * Perform attack and check for hits
     * MILESTONE 4: Create proper player attack animation using player's sprite
     */
    private void performAttack(TransformComponent transform, PlayerComponent player) {
        // Set attack state and trigger animation
        if (entityId in ecsManager.players) {
            auto playerComp = ecsManager.players[entityId];
            playerComp.state = PlayerState.ATTACKING;
            playerComp.attackTimer = 0.0f; // Reset attack timer

            // Ensure animation plays
            if (entityId in ecsManager.sprites) {
                auto sprite = ecsManager.sprites[entityId];
                // Use the attack frames directly
                sprite.resetAnimation();
                sprite.frameCount = 4; // Number of attack frames
                sprite.frameDelay = 5; // Make attack animation faster
                sprite.startAnimation();
                sprite.animating = true;
                sprite.visible = true;
                sprite.forceInvisible = false;

            }
        }

        // Calculate attack area (for collision detection only, invisible)
        float attackX = transform.x;
        float attackWidth = player.attackRange;
        float attackHeight = transform.height * 0.8f;

        // Adjust attack position based on facing direction
        if (player.isFacingRight) {
            attackX = transform.x + playerWidth * 0.5f;
            attackDirection = 1;
        } else {
            attackX = transform.x - player.attackRange * 0.5f;
            attackDirection = -1;
        }


        // Important: We still need to track the hitbox for collision detection
        // but it will be invisible

        // Set hitbox timer
        hitboxTimer = hitboxVisibleTime * 1.5f;

        // Check for collision with targets and enemies
        import std.algorithm : each;
        import std.array : array;

        // Scan all entities with colliders
        foreach (entity, collider; ecsManager.colliders) {
            // Skip if entity has no transform
            if (entity !in ecsManager.transforms) continue;

            auto targetTransform = ecsManager.transforms[entity];

            // Check for overlap with attack area
            bool hitTarget = 
                attackX < targetTransform.x + targetTransform.width &&
                attackX + attackWidth > targetTransform.x &&
                transform.y < targetTransform.y + targetTransform.height &&
                transform.y + transform.height > targetTransform.y;

            if (hitTarget) {
                // Handle different enemy types
                if (collider.tag == "target") {
                    // Find target instance
                    foreach (target; target.Target.allTargets) {
                        if (target.entityId == entity) {
                            target.takeHit(player.attackPower);
                            writeln("Hit target with attack!");
                            break;
                        }
                    }
                } else if (collider.tag == "enemy") {
                    // Deal damage to enemy
                    if (entity in ecsManager.physics) {
                        auto enemyPhysics = ecsManager.physics[entity];
                        
                        // Apply knockback
                        float knockbackForce = 300.0f;
                        enemyPhysics.velocityX = (player.isFacingRight ? 1 : -1) * knockbackForce;
                        enemyPhysics.velocityY = -150.0f; // Small upward bounce
                        
                        // Deal damage to enemy
                        if (entity in ecsManager.players) {
                            auto enemyComponent = ecsManager.players[entity];
                            // Instant kill for enemies
                            enemyComponent.health = 0;
                            enemyComponent.die();
                            writeln("Enemy defeated in one hit!");
                        }
                    }
                }
            }
        }

        // Stop player momentum when attacking on ground
        if (entityId in ecsManager.physics && ecsManager.physics[entityId].isGrounded) {
            ecsManager.physics[entityId].stopMovement();
        }
    }

    /**
     * Reset player to a position - PROPERLY FIXED
     */
    void reset(float x, float y) {
        if (entityId !in ecsManager.transforms || 
            entityId !in ecsManager.physics) {
            return;
        }

        // Get components
        auto transform = ecsManager.transforms[entityId];
        auto physics = ecsManager.physics[entityId];

        // CRITICAL: Get ground level from ECS manager for proper positioning
        float groundLevel = ecsManager.worldHeight - 100;
        
        // Force player to reset directly on ground level
        transform.x = x;
        transform.y = groundLevel - transform.height; 
        
        writeln("[RESET] Positioned player directly on ground level: y=", transform.y);
        
        // Zero all velocities
        physics.velocityX = 0;
        physics.velocityY = 0;
        
        // Force grounded state to prevent mid-air respawn
        physics.isGrounded = true;
        physics.isCollidingBottom = true;
        physics.lastPlatformTime = 0.0f;
        physics.isJumping = false;
        
        // Reset attack state completely
        if (entityId in ecsManager.players) {
            ecsManager.players[entityId].isAttacking = false;
            ecsManager.players[entityId].state = PlayerState.IDLE;
        }
        
        // Reset sprite component if exists (prevent animation issues)
        if (entityId in ecsManager.sprites) {
            auto sprite = ecsManager.sprites[entityId];
            sprite.visible = true;
            sprite.a = 255;
            sprite.forceInvisible = false;
            
            // Reset to idle animation
            if (entityId in ecsManager.spritestates) {
                auto state = ecsManager.spritestates[entityId];
                sprite.frameCount = state.frames;
                sprite.setupAnimation(state.frames, 8, true, true);
            }
        }

        // Clean up any lingering attack hitbox entity (legacy code)
        if (attackHitboxEntity != 0) {
            ecsManager.destroyEntity(attackHitboxEntity);
            attackHitboxEntity = 0;
        }

        // Reset all attack timers
        hitboxTimer = 0.0f;
        attackAnimationTimer = 0.0f;
        attackCooldown = 0.0f;
    }

    /**
     * Update player visuals based on state
     */
    private void updateVisualState(PlayerComponent player, SpriteComponent sprite) {
        // Update facing direction
        sprite.flipX = !player.isFacingRight;
        
        // Configure animation based on state
        sprite.frameDelay = 5; // Default animation speed
        sprite.loop = true;    // Default to looping
        
        // Debug log state changes to diagnose animation issues
        writeln("[SPRITE-UPDATE] Updating sprite for player state: ", player.getStateString());
        
        // Set up appropriate animation for current state
        final switch (player.state) {
            case PlayerState.IDLE:
                sprite.frameCount = 1;
                sprite.animating = false;
                break;
                
            case PlayerState.RUNNING:
                // CRITICAL ANIMATION FIX: Guarantee running animation plays correctly 
                sprite.frameCount = 4;
                sprite.animating = true;  // Ensure animation is playing
                sprite.loop = true;       // Always loop walking animation
                
                // Force animation to be visible and active
                sprite.visible = true;
                
                // Reset animation frame if just starting to walk
                if (player.previousState == PlayerState.IDLE) {
                    sprite.currentFrame = 0; // Start from first frame
                    sprite.frameCounter = 0; // Reset animation counter
                }
                
                // Keep frame in valid range
                sprite.currentFrame = (sprite.currentFrame % sprite.frameCount);
                
                // Debug output to track animation state
                writeln("[SPRITE-RUN-CRITICAL-FIX] Running animation activated: frames=", 
                        sprite.frameCount, ", currentFrame=", sprite.currentFrame);
                break;
                
            case PlayerState.JUMPING:
            case PlayerState.FALLING:
                sprite.frameCount = 1;
                sprite.animating = false;
                break;
                
            case PlayerState.WALL_SLIDING:
                sprite.frameCount = 1;
                sprite.animating = false;
                break;
                
            case PlayerState.WALL_JUMPING:
                sprite.frameCount = 1;
                sprite.animating = false;
                break;
                
            case PlayerState.DASHING:
                sprite.frameCount = 2;
                sprite.animating = true;
                break;
                
            case PlayerState.ATTACKING:
                sprite.frameCount = 4;
                sprite.animating = true;
                sprite.loop = false;
                sprite.frameDelay = 3; // Faster attack animation
                break;
                
            case PlayerState.HURT:
                sprite.frameCount = 1;
                sprite.animating = false;
                break;
        }
        
        // Let the player component update the sprite state
        player.updateSprite(sprite);

        // If we're using the legacy color-based rendering, update colors
        if (!sprite.useTexture) {
            // Legacy color-based state visualization (as fallback)
            switch (player.state) {
                case PlayerState.IDLE:
                    sprite.setColor(0, 180, 255);  // Blue
                    break;
                case PlayerState.RUNNING:
                    sprite.setColor(0, 200, 120);  // Green-blue
                    break;
                case PlayerState.JUMPING:
                    sprite.setColor(0, 120, 255);  // Brighter blue
                    break;
                case PlayerState.FALLING:
                    sprite.setColor(80, 80, 255);  // Purple-blue
                    break;
                case PlayerState.WALL_SLIDING:
                    sprite.setColor(180, 100, 255);  // Purple
                    break;
                case PlayerState.WALL_JUMPING:
                    sprite.setColor(255, 100, 255);  // Pink
                    break;
                case PlayerState.DASHING:
                    sprite.setColor(255, 255, 0);  // Yellow
                    break;
                case PlayerState.ATTACKING:
                    sprite.setColor(255, 100, 100);  // Red
                    break;
                case PlayerState.HURT:
                    sprite.setColor(255, 0, 0);  // Bright red
                    break;
                default:
                    sprite.setColor(0, 180, 255);  // Default blue
                    break;
            }

            // Flash if invulnerable
            if (player.isInvulnerable()) {
                // Flash between white and current color
                static float flashTimer = 0.0f;
                flashTimer += 0.1f;
                if ((cast(int)(flashTimer * 10)) % 2 == 0) {
                    sprite.setColor(255, 255, 255);  // White flash
                }
            }
        }
    }

    /**
     * Get player's current position X
     */
    float getPositionX() {
        if (entityId !in ecsManager.transforms) {
            return 0;
        }

        return ecsManager.transforms[entityId].x;
    }

    /**
     * Get player's current position Y
     */
    float getPositionY() {
        if (entityId !in ecsManager.transforms) {
            return 0;
        }

        return ecsManager.transforms[entityId].y;
    }

    /**
     * Get player health
     */
    int getHealth() {
        if (entityId !in ecsManager.players) {
            return 0;
        }

        return ecsManager.players[entityId].health;
    }

    /**
     * Get player state as string
     */
    string getStateString() {
        if (entityId !in ecsManager.players) {
            return "Unknown";
        }

        // Convert state enum to string
        final switch (ecsManager.players[entityId].state) {
            case PlayerState.IDLE:
                return "Idle";
            case PlayerState.RUNNING:
                return "Running";
            case PlayerState.JUMPING:
                return "Jumping";
            case PlayerState.FALLING:
                return "Falling";
            case PlayerState.WALL_SLIDING:
                return "WallSliding";
            case PlayerState.WALL_JUMPING:
                return "WallJumping";
            case PlayerState.DASHING:
                return "Dashing";
            case PlayerState.ATTACKING:
                return "Attacking";
            case PlayerState.HURT:
                return "Hurt";
        }
    }
}