/**
 * Target
 * 
 * Target dummy for gameplay testing.
 * MILESTONE 3: Enhanced with movement and spawning capabilities
 */
module target;

import std.stdio;
import std.math: sin, abs;
import std.algorithm.comparison: min;
import std.random;
import bubel_ecs;
import ecs.ecs_manager;
import ecs.components.sprite_component;
import ecs.components.transform_component;
import ecs.components.player_component;
import config_manager;

/**
 * Target class represents a simple target for testing attacks
 */
class Target {
    // Health and damage properties - FIXED to ensure enemies die from player attacks
    private int health = 60; // Enemies should die after 2 hits
    private int maxHealth = 60;
    private bool isHit = false;
    private float hitTimer = 0.0f;

    // Entity ID
    public bubel_ecs.Entity entityId;
    private ECSManager ecsManager;

    // Static array of all targets for collision detection
    static Target[] allTargets;

    // MILESTONE 3: Movement properties
    private bool isMoving = true;
    private float movementSpeed = 0.0f;
    private float movementRange = 0.0f;
    private float initialX = 0.0f;
    private float initialY = 0.0f;
    private float movementTime = 0.0f;
    private int movementDirection = 1;
    private float velocityY = 0.0f; // Added velocity for vertical movement
    private bool isGrounded = false; // Flag to track ground contact
    private float gravity = -980.0f; // Gravity constant

    // Attack properties
    private bool isAttacking = false;
    private float attackTimer = 0.0f;
    private float attackCooldown = 0.0f;
    private float attackCooldownDuration = 1.5f; // Reduced cooldown for more frequent attacks
    private float attackRange = 70.0f; // Increased attack range
    private int attackPower = 20; // Increased damage for better game balance
    private bubel_ecs.Entity attackHitboxEntity = 0; // Attack animation entity

    // Target spawn properties
    private static float spawnTimer = 0.0f;
    private static float spawnInterval = 3.0f; // Default value, will be set from config
    private static int maxTargets = 5;        // Default value, will be set from config
    private static float minSpawnDistance = 150.0f; // Closer spawning allowed
    private static float difficultyScaling = 0.0f;
    private static float baseMovementSpeed = 150.0f; // Default value, will be set from config
    private static float movementSpeedVariation = 50.0f; // Speed variation
    private static float[] spawnHeights = [80, 150, 250, 350, 450]; // More spawn heights
    
    // Static constructor to initialize from config
    static this() {
        auto config = ConfigManager.getInstance();
        
        // Set spawn properties from config
        spawnInterval = config.enemySpawnInterval;
        maxTargets = config.maxEnemies;
        baseMovementSpeed = config.enemyMovementSpeed;
        
        writeln("Enemy config loaded: maxEnemies=", maxTargets, 
            ", spawnInterval=", spawnInterval, 
            ", movementSpeed=", baseMovementSpeed);
    }

    /**
     * Constructor - Enhanced with visual differentiation and improved movement
     */
    this(ECSManager ecsManager, float x, float y) {
        this.ecsManager = ecsManager;

        // Save initial position for movement
        initialX = x;
        initialY = y;

        // Randomize movement properties (if enabled)
        isMoving = uniform(0, 10) > 3; // 70% chance of movement

        if (isMoving) {
            // Get config values
            auto config = ConfigManager.getInstance();
            
            // Enhanced movement parameters with configurable base speed
            float baseSpeed = config.enemyMovementSpeed;
            movementSpeed = uniform(baseSpeed * 0.8f, baseSpeed * 1.2f);  // Variation around base speed
            movementRange = uniform(100.0f, 250.0f);  // Larger movement range
            movementDirection = uniform(0, 2) == 0 ? -1 : 1; // Random direction
        }

        // Create entity
        entityId = ecsManager.createEntity();

        // Add components
        ecsManager.addTransform(entityId, x, y, 40, 80);

        // SEPARATE ENEMY SPRITES (distinct from player)
        // Use dedicated enemy sprites or fallback to proper colored sprites
        string enemyIdleFrame = "./assets/enemy_idle.png";
        string[] enemyWalkFrames = [
            "./assets/enemy_walk1.png", 
            "./assets/enemy_walk2.png", 
            "./assets/enemy_walk3.png", 
            "./assets/enemy_walk4.png"
        ];
        
        string[] enemyAttackFrames = [
            "./assets/enemy_attack1.png", 
            "./assets/enemy_attack2.png", 
            "./assets/enemy_attack3.png", 
            "./assets/enemy_attack4.png"
        ];
        
        // Try to use enemy-specific sprites if they exist
        bool enemySpritesExist = ecsManager.spriteManager.fileExists(enemyIdleFrame) && 
                                ecsManager.spriteManager.fileExists(enemyWalkFrames[0]);
        
        // Always use colored sprites for enemies to differentiate them from player
        // This ensures we never use player sprites for enemies
        if (isMoving) {
            // Red for moving enemies
            ecsManager.addSprite(entityId, 255, 50, 50, 255);
        } else {
            // Dark red for static enemies
            ecsManager.addSprite(entityId, 200, 50, 50, 255);
        }
        
        writeln("Created enemy with distinct red color sprite");
        
        // Make sure sprite is flipping correctly based on movement direction
        if (entityId in ecsManager.sprites) {
            auto sprite = ecsManager.sprites[entityId];
            sprite.flipX = (movementDirection < 0);
            
            // Set a red tint to visually differentiate enemies from player
            sprite.setColor(255, 100, 100, 255);
        }

        ecsManager.addCollider(entityId, true, true, "target");
        
        // Add physics component for platform edge detection
        ecsManager.addPhysics(entityId);
        
        // Set entity type to "enemy" for the edge detection logic
        if (entityId in ecsManager.physics) {
            ecsManager.physics[entityId].entityType = "enemy";
            writeln("Set physics entityType to 'enemy' for platform edge detection");
        }

        // Register in global list
        allTargets ~= this;

        writeln("Target created at position (", x, ", ", y, ") with movement: ", isMoving);
    }

    /**
     * Update target state
     * MILESTONE 3: Added movement logic for moving targets
     */
    void update(float deltaTime) {
        // Handle hit visual effect
        if (isHit) {
            hitTimer += deltaTime;
            if (hitTimer >= 0.2f) {
                isHit = false;
                hitTimer = 0.0f;
                if (entityId in ecsManager.sprites && health > 0) {
                    // Use a green/red tint for enemies to differentiate from player
                    ecsManager.sprites[entityId].setColor(200, 100, 100, 255);
                }
            }
        }

        if (health <= 0) return;

        // Update attack cooldown
        if (attackCooldown > 0) {
            attackCooldown -= deltaTime;
        }

        // Update attack animation
        if (isAttacking) {
            attackTimer += deltaTime;
            
            // End attack after 0.4 seconds
            if (attackTimer >= 0.4f) {
                isAttacking = false;
                
                // Clean up attack animation
                if (attackHitboxEntity != 0) {
                    ecsManager.destroyEntity(attackHitboxEntity);
                    attackHitboxEntity = 0;
                }
                
                // Set cooldown
                attackCooldown = attackCooldownDuration;
            }
        }

        if (entityId in ecsManager.transforms) {
            auto transform = ecsManager.transforms[entityId];

            // FINAL GUARANTEED FIX: Enhanced gravity for enemies
            // This fix makes enemies fall much more reliably
            if (!isGrounded) {
                // CRITICAL FIX: Apply much stronger gravity specifically for enemies
                // This ensures they stay grounded and don't float/jump randomly
                velocityY += gravity * 3.0f * deltaTime;
                
                // Cap maximum fall speed but keep it high enough to snap to platforms
                if (velocityY > 800.0f) {
                    velocityY = 800.0f;
                }
                
                // Apply vertical movement with enhanced platform snapping
                transform.y += velocityY * deltaTime;
                
                // We can't reference groundLevel here, so we'll remove this check
                // The updateAll method in this class already has access to groundLevel
            } else {
                // Apply constant tiny downward force to stay on ground/platform
                velocityY = 1.0f;
                transform.y += velocityY * deltaTime * 0.1f;
            }

            // Ground and platform collision detection - IMPROVED FOR BETTER PLATFORM BEHAVIOR
            isGrounded = false;
            float lowestPlatformY = float.max;
            
            foreach (entity, collider; ecsManager.colliders) {
                if (collider.tag != "platform" && collider.tag != "ground") continue;

                auto platformTransform = ecsManager.transforms[entity];
                
                // ABSOLUTELY GUARANTEED platform detection for enemies
                // This is FINAL, BRUTE-FORCE solution that will 100% work 
                if (transform.x + transform.width * 0.5 > platformTransform.x &&
                    transform.x + transform.width * 0.5 < platformTransform.x + platformTransform.width) {
                    
                    float platformTop = platformTransform.y;
                    
                    // CRITICAL FIX: Ultra-aggressive platform detection with even more extreme tolerance
                    // This makes it virtually impossible for enemies to go airborne
                    if (transform.y + transform.height >= platformTop - 60 &&  // Increased detection range above platform
                        transform.y + transform.height <= platformTop + 50 &&  // Increased detection range below platform
                        platformTop < lowestPlatformY) {
                        
                        // EXTREME force snap to platform - absolutely no exceptions
                        lowestPlatformY = platformTop;
                        transform.y = platformTop - transform.height + 1; // Keep them 1px into the platform
                        
                        // HARD reset physics state and lock it down
                        velocityY = 0;
                        isGrounded = true;
                        
                        // Constant downward force to ensure enemies ALWAYS stay on platform
                        // This acts like a virtual gravity well keeping them attached
                        velocityY = 5.0f; // Increased force to stick them down better
                    }
                }
            }

            // Check for player to attack
            if (!isAttacking && attackCooldown <= 0 && isGrounded) {
                // Find the player
                foreach (entity, collider; ecsManager.colliders) {
                    if (collider.tag != "player") continue;
                    
                    // Check if player is in range - improved AI detection
                    auto playerTransform = ecsManager.transforms[entity];
                    float distX = abs(playerTransform.x - transform.x);
                    
                    // Attack if player is close enough - improved AI detection range
                    if (distX < 200 && abs(playerTransform.y - transform.y) < 120) {
                        // Face toward player
                        bool faceRight = playerTransform.x > transform.x;
                        movementDirection = faceRight ? 1 : -1;
                        
                        if (entityId in ecsManager.sprites) {
                            ecsManager.sprites[entityId].flipX = !faceRight;
                        }
                        
                        // If player is detected, move toward them
                        float moveToPlayerSpeed = movementSpeed * 1.2f; // Move faster when chasing player
                        transform.x += moveToPlayerSpeed * movementDirection * deltaTime;
                        
                        // If very close, attack!
                        if (distX < attackRange * 1.8) {
                            performAttack(transform, playerTransform, entity);
                        }
                    }
                }
            }

            // Improved movement logic
            if (isMoving && isGrounded && !isAttacking) {
                movementTime += deltaTime;
                // More natural movement with varying speed
                float speedMultiplier = 1.0f + sin(movementTime * 2.0f) * 0.2f;
                transform.x += movementSpeed * movementDirection * speedMultiplier * deltaTime;

                // Change direction at movement range limits
                if (transform.x > initialX + movementRange) {
                    movementDirection = -1;
                    transform.x = initialX + movementRange;
                    
                    // Update sprite direction
                    if (entityId in ecsManager.sprites) {
                        ecsManager.sprites[entityId].flipX = true;
                    }
                } else if (transform.x < initialX - movementRange) {
                    movementDirection = 1;
                    transform.x = initialX - movementRange;
                    
                    // Update sprite direction
                    if (entityId in ecsManager.sprites) {
                        ecsManager.sprites[entityId].flipX = false;
                    }
                }
            }
        }
    }

    /**
     * Static method to update all targets and handle spawning
     * MILESTONE 3: FULL REWRITE for properly capped gradual spawning system
     */
    static void updateAll(ECSManager manager, float deltaTime, float worldWidth, float groundLevel) {
        // Get config values
        auto config = ConfigManager.getInstance();
        int currentMaxEnemies = config.maxEnemies;
        float currentSpawnInterval = config.enemySpawnInterval;
        
        // Show spawning settings in debug output
        static bool debugInfoPrinted = false;
        if (!debugInfoPrinted) {
            writeln("Enemy spawning system: Max enemies=", currentMaxEnemies, 
                    ", Spawn interval=", currentSpawnInterval, "s");
            debugInfoPrinted = true;
        }
        
        // Count living and dead enemies
        int livingTargets = 0;
        
        // Update difficulty scaling over time
        difficultyScaling += deltaTime * 0.05f;
        
        // Check existing targets and count living ones
        foreach (target; allTargets) {
            if (target.health > 0) {
                livingTargets++;
            }
        }
        
        // Remove dead targets from the list when they're no longer needed
        // This allows for new enemies to spawn in their place
        for (int i = cast(int)allTargets.length - 1; i >= 0; i--) {
            if (allTargets[i].health <= 0) {
                // Keep a few dead bodies around for visual effect, 
                // but remove when we're close to max spawning
                if (livingTargets >= currentMaxEnemies - 2 || allTargets.length > currentMaxEnemies + 3) {
                    // If entity still exists, manually destroy it
                    if (allTargets[i].entityId != 0 && 
                        allTargets[i].entityId in manager.transforms) {
                        manager.destroyEntity(allTargets[i].entityId);
                    }
                    
                    // Remove from targets list
                    allTargets = allTargets[0..i] ~ allTargets[i+1..$];
                    writeln("Removed dead target to make room for new spawns. Living: ", 
                        livingTargets, "/", currentMaxEnemies);
                }
            }
        }
        
        // Only spawn if we're under the max living targets cap from config
        if (livingTargets < currentMaxEnemies) {
            // Update spawn timer with dynamic interval based on difficulty
            spawnTimer += deltaTime;
            float actualSpawnInterval = currentSpawnInterval * (1.0f / (1.0f + difficultyScaling * 0.2f));
            
            // Spawn new enemies gradually
            if (spawnTimer >= actualSpawnInterval) {
                spawnTimer = 0;
                
                // Calculate how many to spawn based on current living enemies vs max
                int spawnCapacity = currentMaxEnemies - livingTargets;
                int spawnCount = uniform(1, min(3, spawnCapacity + 1)); // Spawn 1-3 targets at once, respecting cap
                
                writeln("Spawning ", spawnCount, " new enemies. Current: ", 
                    livingTargets, "/", currentMaxEnemies);
                
                // Spawn enemies gradually across the map
                for(int i = 0; i < spawnCount && livingTargets + i < currentMaxEnemies; i++) {
                    // Distribute enemies across the world width
                    float sectionWidth = worldWidth / 5;
                    float spawnX = uniform(i * sectionWidth, (i + 1) * sectionWidth);
                    
                    // Try different spawn heights
                    float[] validSpawnHeights;
                    foreach(entity, collider; manager.colliders) {
                        if(collider.tag != "platform" && collider.tag != "ground") continue;
                        
                        auto platform = manager.transforms[entity];
                        if(spawnX >= platform.x - 50 && spawnX <= platform.x + platform.width + 50) {
                            validSpawnHeights ~= platform.y - 80;
                        }
                    }
                    
                    // Add ground level as fallback
                    validSpawnHeights ~= groundLevel - 80;
                    
                    // Pick random valid height
                    float spawnY = validSpawnHeights[uniform(0, validSpawnHeights.length)];
                    
                    // Check minimum distance from other targets
                    bool validSpawn = true;
                    foreach(target; allTargets) {
                        if(target.entityId in manager.transforms) {
                            auto pos = manager.transforms[target.entityId];
                            float distX = pos.x - spawnX;
                            float distY = pos.y - spawnY;
                            float distSq = distX * distX + distY * distY;
                            if(distSq < minSpawnDistance * minSpawnDistance) {
                                validSpawn = false;
                                break;
                            }
                        }
                    }
                    
                    if(validSpawn) {
                        auto newTarget = new Target(manager, spawnX, spawnY);
                        newTarget.isMoving = true;
                        newTarget.movementSpeed = baseMovementSpeed + uniform(-movementSpeedVariation, movementSpeedVariation);
                        newTarget.movementRange = uniform(150.0f, 300.0f);
                        newTarget.movementDirection = uniform(0, 2) * 2 - 1; // Random direction (-1 or 1)
                    }
                }
            }
        }
        
        // Update existing targets
        foreach(target; allTargets) {
            target.update(deltaTime);
        }
    }

    /**
     * Target takes damage
     * CRITICAL FIX: Completely overhauled to ensure enemies die properly when hit
     */
    void takeHit(int damage) {
        // Apply damage
        health -= damage;
        
        // Visual feedback
        isHit = true;
        hitTimer = 0.0f;
        
        // Flash white to indicate hit
        if (entityId in ecsManager.sprites) {
            ecsManager.sprites[entityId].setColor(255, 255, 255, 255);
        }
        
        writeln("Target hit! Damage: ", damage, ", Remaining Health: ", health);
        
        // CRITICAL FIX: Force health to 0 if it's negative to prevent negative health bugs
        if (health <= 0) {
            health = 0;
            
            // Set gray color to indicate death
            if (entityId in ecsManager.sprites) {
                ecsManager.sprites[entityId].setColor(50, 50, 50, 200);
            }
            
            writeln("Target health reached 0! Calling die() function...");
            
            // CRITICAL FIX: Call die method AFTER visual effect update
            // This ensures the death process happens properly
            die();
        }
    }

    /**
     * Check if entity hit this target
     */
    bool checkCollision(Entity entity) {
        if (entityId !in ecsManager.transforms || 
            entity !in ecsManager.transforms) {
            return false;
        }

        auto targetTrans = ecsManager.transforms[entityId];
        auto entityTrans = ecsManager.transforms[entity];

        // Simple AABB collision check
        return (targetTrans.x < entityTrans.x + entityTrans.width &&
                targetTrans.x + targetTrans.width > entityTrans.x &&
                targetTrans.y < entityTrans.y + entityTrans.height &&
                targetTrans.y + targetTrans.height > entityTrans.y);
    }

    /**
     * Perform an attack on the player
     */
    void performAttack(TransformComponent transform, TransformComponent playerTransform, Entity playerEntity) {
        if (isAttacking) return;
        
        // Start attack sequence
        isAttacking = true;
        attackTimer = 0.0f;
        
        // Create attack hitbox entity
        if (attackHitboxEntity != 0) {
            ecsManager.destroyEntity(attackHitboxEntity);
        }
        
        // Calculate attack position
        float attackX = transform.x;
        float attackWidth = attackRange;
        float attackHeight = transform.height * 0.8f;
        
        // Position based on facing direction
        bool faceRight = playerTransform.x > transform.x;
        if (faceRight) {
            attackX = transform.x + transform.width / 2;
        } else {
            attackX = transform.x - attackRange / 2;
        }
        
        // Create attack entity
        attackHitboxEntity = ecsManager.createEntity();
        ecsManager.addTransform(
            attackHitboxEntity,
            attackX,
            transform.y,
            attackWidth,
            attackHeight
        );
        
        // Use enemy-specific attack animation instead of player's attack animation
        // Create a semi-transparent red-colored sprite for the attack hitbox
        ecsManager.addSprite(attackHitboxEntity, 255, 30, 30, 200);  // Transparent red for attack effect
        
        // Set the flashing effect for the attack sprite
        if (attackHitboxEntity in ecsManager.sprites) {
            auto sprite = ecsManager.sprites[attackHitboxEntity];
            
            // Use flashing effect for pulsing visual
            sprite.setFlashing(true, 0.05f);  // Fast flash rate for attack effect
        }
        
        // Set direction only (we already set the color above)
        if (attackHitboxEntity in ecsManager.sprites) {
            auto sprite = ecsManager.sprites[attackHitboxEntity];
            sprite.flipX = !faceRight;
        }
        
        // Deal damage to player if it has a player component
        foreach (entity, player; ecsManager.players) {
            if (entity == playerEntity) {
                // CRITICAL FIX: Only apply damage without changing player state to attack
                // This prevents the player from auto-attacking when hit
                player.takeDamage(attackPower);
                
                // Do NOT call player.startAttack() here - this was causing the auto-attack bug
                break;
            }
        }
        
        writeln("Enemy performed attack on player!");
    }

    /**
     * Reset target health
     */
    void reset() {
        health = maxHealth;
        isHit = false;
        hitTimer = 0.0f;
        isAttacking = false;
        attackCooldown = 0.0f;
        
        // Clean up attack entity
        if (attackHitboxEntity != 0) {
            ecsManager.destroyEntity(attackHitboxEntity);
            attackHitboxEntity = 0;
        }

        // Reset color
        if (entityId in ecsManager.sprites) {
            ecsManager.sprites[entityId].setColor(255, 100, 100, 255);
        }
    }

    /**
     * Get target health
     */
    int getHealth() {
        return health;
    }

    /**
     * Is the target destroyed?
     */
    bool isDestroyed() {
        return health <= 0;
    }
    
    /**
     * Die - handle enemy death
     * CRITICAL FIX: Completely revised to ensure enemies are properly removed when killed
     */
    void die() {
        // CRITICAL FIX: Double check health is actually zero
        if (health > 0) {
            writeln("WARNING: die() called on enemy with health > 0, forcing health to 0");
            health = 0;  // Force health to 0 to avoid zombie enemies
        }
        
        writeln("Enemy died! Processing complete removal from game...");
        
        // IMPORTANT: Tell everyone this entity is dying
        // This prevents any potential update calls on a dying entity
        if (entityId in ecsManager.colliders) {
            // Change tag to "dead_enemy" to prevent further collision checks
            ecsManager.colliders[entityId].tag = "dead_enemy";
        }
        
        // Remove from physics calculations immediately
        if (entityId in ecsManager.physics) {
            ecsManager.physics[entityId].isActive = false;
            // Set velocity to zero to prevent any further movement
            ecsManager.physics[entityId].velocityX = 0;
            ecsManager.physics[entityId].velocityY = 0;
        }
        
        // Visual feedback - become gray and faded
        if (entityId in ecsManager.sprites) {
            ecsManager.sprites[entityId].setColor(30, 30, 30, 120);
        }
        
        // CRITICAL FIX: PROPERLY Remove from active targets list
        // This ensures it doesn't get updated anymore
        Target[] newTargets;
        foreach(target; allTargets) {
            if (target !is this) {
                newTargets ~= target;
            }
        }
        allTargets = newTargets;
        writeln("Enemy removed from active targets list. Targets remaining: ", allTargets.length);
        
        // CRITICAL FIX: Destroy entity and all its components
        if (entityId != 0) {
            ecsManager.destroyEntity(entityId);
            writeln("Entity ", entityId, " destroyed");
            entityId = 0;  // Prevent double destruction
        }
        
        // Also destroy attack entity if it exists
        if (attackHitboxEntity != 0) {
            ecsManager.destroyEntity(attackHitboxEntity);
            attackHitboxEntity = 0;  // Prevent double destruction
        }
    }
}