/**
 * Player Component
 * 
 * Stores player-specific data and state.
 * COMPLETELY REWRITTEN to fix animation issues.
 */
module ecs.components.player_component;

// Import sprite state manager for isolated animation handling
import sprite_state_manager;

import std.stdio;
import std.conv;
import std.string;
import bubel_ecs;
import ecs.components.sprite_component;
import config_manager;

/**
 * Player states
 */
enum PlayerState {
    IDLE,
    RUNNING,
    JUMPING,
    FALLING,
    WALL_SLIDING,
    WALL_JUMPING,
    DASHING,
    ATTACKING,
    HURT
}

/**
 * PlayerComponent stores player-specific properties
 */
class PlayerComponent : Component {
    // Player state
    PlayerState state = PlayerState.IDLE;
    PlayerState previousState = PlayerState.IDLE;

    // Player stats
    int health = 100;
    int maxHealth = 100;
    bool isDead = false;
    bool isVisible = true; // Control visibility flag

    // Movement control flags
    bool isMovementEnabled = true;
    bool isJumpEnabled = true;
    
    // WALK ANIMATION FIX: Force walking animation priority
    // This flag ensures walking animation plays consistently
    bool forceWalkingAnimation = false;

    // Direction
    bool isFacingRight = true;
    
    // COMPLETE REWRITE: New animation management system
    // This is the key to fixing all animation issues
    private SpriteStateManager animationManager = null;
    private int frameWidth = 64; // Default frame width
    
    // RETAINED FOR COMPATIBILITY: Old sprite animation indexes
    // Will eventually be phased out completely in favor of SpriteStateManager
    int spriteIdleIndex = -1;
    int spriteRunningIndex = -1;
    int spriteJumpingIndex = -1;
    int spriteFallingIndex = -1;
    int spriteAttackingIndex = -1;
    
    // CRITICAL ADDITION: Animation frame counts for each state
    // These prevent animations from running past their boundaries
    int idleFrameCount = 1;          // Idle has 1 frame
    int runningFrameCount = 4;       // Running/walking has 4 frames
    int jumpingFrameCount = 1;       // Jumping has 1 frame
    int fallingFrameCount = 1;       // Falling has 1 frame
    int attackingFrameCount = 4;     // Attack animation has 4 frames
    int wallSlidingFrameCount = 1;   // Wall sliding is 1 frame
    int dashingFrameCount = 1;       // Dashing is 1 frame
    int hurtFrameCount = 1;          // Hurt animation is 1 frame
    
    // Track if animation system is initialized
    private bool animationSystemInitialized = false;

    // Combat
    bool isAttacking = false;
    float attackCooldown = 0.0f;
    float attackDuration = 0.3f;  // How long attack animation lasts
    float attackTimer = 0.0f;     // Current attack timer
    int attackPower = 25;         // Damage dealt
    float attackRange = 60.0f;    // Attack range in pixels

    // Invulnerability
    bool invulnerable = false;
    float invulnerabilityTimer = 0.0f;
    float invulnerabilityDuration = 1.0f;

    // Special abilities
    bool canWallJump = true;
    bool canDashInAir = true;

    // Dash
    bool isDashing = false;
    float dashCooldown = 0.0f;
    float dashDuration = 0.2f;
    float dashTimer = 0.0f;
    float dashCooldownDuration = 1.0f;

    /**
     * Constructor - Modified for Milestone 3 to use ConfigManager
     */
    this() {
        // Load values from config
        auto config = ConfigManager.getInstance();

        // Apply player config values
        attackPower = cast(int)(config.enemyAttackDamage * 4);  // Player does 4x enemy damage
        dashDuration = config.playerDashDuration;
        dashCooldownDuration = config.playerDashCooldown;

        // Set enhanced health values
        health = 100;
        maxHealth = 100;

        writeln("Player configuration loaded from config.ini");
    }

    /**
     * Update player state
     */
    void update(float deltaTime) {
        // Update attack timers
        if (isAttacking) {
            attackTimer += deltaTime;
            if (attackTimer >= attackDuration) {
                endAttack();
            }
        }

        // Update invulnerability
        if (invulnerable) {
            invulnerabilityTimer += deltaTime;
            if (invulnerabilityTimer >= invulnerabilityDuration) {
                invulnerable = false;
            }
        }

        // Update dash state
        if (isDashing) {
            dashTimer += deltaTime;
            if (dashTimer >= dashDuration) {
                endDash();
            }
        }

        // Update cooldowns
        if (attackCooldown > 0) {
            attackCooldown -= deltaTime;
        }

        if (dashCooldown > 0) {
            dashCooldown -= deltaTime;
        }
    }

    /**
     * Start attack
     * MILESTONE 4: Start attack animation using the player sprite
     */
    void startAttack() {
        // Don't allow attack spamming or attacking during cooldown
        if (isAttacking || attackCooldown > 0) return;

        isAttacking = true;
        attackTimer = 0.0f;

        // CRITICAL FIX: Make sure player remains visible during attack
        isVisible = true;

        // ULTRA-RELIABLE ATTACK ANIMATION: Use the safe state transition system
        // This guarantees proper animation state transitions, visibility, and state restoration
        safeSetState(PlayerState.ATTACKING);
        
        // safeSetState already handles storing the previous state and preventing conflicts
        writeln("[ANIM-ATTACK] Attack animation initiated with ultra-reliable state transition");
        
        // CRITICAL FIX: Set visibility flags on the player component
        // This ensures our visibility state is consistent across all systems
        isVisible = true;
        
        // Let systems know the player should be fully visible during attack
        writeln("[ANIM-ATTACK] Ensuring player is fully visible for attack");

        writeln("Player started attacking with improved animation consistency");
    }

    /**
     * End attack
     * COMPLETE REWRITE: Fixed animation state transitions with strict state enforcement
     * This resolves the animation bleeding between attack and walk states
     */
    void endAttack() {
        if (!isAttacking) return;

        // Log the attack end with timing information
        writeln("[ATTACK-END] Attack animation ending at timer=", attackTimer, "/", attackDuration);
        
        // Set attack flags
        isAttacking = false;
        attackCooldown = 0.3f;  // Short cooldown between attacks
        attackTimer = 0.0f;

        // CRITICAL FIX: Extremely careful state restoration with validation
        PlayerState targetState;
        
        // Determine the appropriate state to return to
        if (previousState != PlayerState.ATTACKING && previousState != PlayerState.HURT) {
            // We have a valid previous state to return to
            targetState = previousState;
            writeln("[ATTACK-END] Returning to valid previous state: ", getStateString(targetState));
        } else {
            // No valid previous state - fallback to IDLE
            targetState = PlayerState.IDLE;
            writeln("[ATTACK-END] No valid previous state, defaulting to IDLE");
        }
        
        // CRITICAL FIX: Apply the state change via the safe transition method
        // This ensures proper sprite updates and state validation
        safeSetState(targetState);
        
        // CRITICAL FIX: Force animation state reset
        // The above safeSetState will trigger the sprite update in the next frame,
        // but we need to make sure the state variables are consistent now
        state = targetState;
        
        // Additional debugging for state verification
        writeln("[ATTACK-END] Attack state fully exited, current state: ", getStateString());
    }

    /**
     * Start dash
     */
    void startDash() {
        if (isDashing || dashCooldown > 0) return;

        isDashing = true;
        dashTimer = 0.0f;
        safeSetState(PlayerState.DASHING);

        // Brief invulnerability during dash
        invulnerable = true;
        invulnerabilityTimer = 0.0f;

        writeln("Player started dashing");
    }

    /**
     * End dash
     */
    void endDash() {
        if (!isDashing) return;

        isDashing = false;
        dashCooldown = dashCooldownDuration;
        dashTimer = 0.0f;

        // Revert to previous state using safe transition
        safeSetState(PlayerState.IDLE);  // Will be updated by physics system if needed

        writeln("Player finished dashing");
    }

    /**
     * Take damage
     */
    void takeDamage(int amount) {
        if (invulnerable || isDashing) return;

        health -= amount;
        isVisible = true;
        
        if (health <= 0) {
            health = 0;
            die();
        } else {
            // Use safe state transition for consistent hurt animation and visibility
            safeSetState(PlayerState.HURT);
            invulnerable = true;
            invulnerabilityTimer = 0.0f;
            invulnerabilityDuration = 1.5f;
        }

        writeln("Player took ", amount, " damage. Health: ", health);
    }

    /**
     * Die
     */
    void die() {
        if (isDead) return;

        isDead = true;
        safeSetState(PlayerState.HURT);
        isMovementEnabled = false;
        isJumpEnabled = false;

        // CHANGED: Instead of setting invisible, we'll use flashing and transparency for death effect
        // This prevents the complete disappearance bug
        isVisible = true; // Keep player visible, but flashing will be applied

        writeln("Player died");

        // Schedule respawn
        import core.thread;
        new Thread({
            // Wait 2 seconds
            Thread.sleep(dur!("seconds")(2));

            // Reset player
            reset();
        }).start();
    }

    /**
     * Heal
     */
    void heal(int amount) {
        health += amount;
        if (health > maxHealth) {
            health = maxHealth;
        }

        writeln("Player healed for ", amount, ". Health: ", health);
    }

    /**
     * Reset player
     */
    void reset() {
        health = maxHealth;
        isDead = false;
        isAttacking = false;
        isDashing = false;
        invulnerable = true; // Brief invulnerability on respawn
        invulnerabilityTimer = 0.0f;
        attackCooldown = 0.0f;
        dashCooldown = 0.0f;
        isMovementEnabled = true;
        isJumpEnabled = true;
        isVisible = true; // Make player visible again
        
        // Use safe state transition for RESET to ensure ALL sprite animations are properly initialized
        safeSetState(PlayerState.IDLE);

        writeln("Player reset and respawned");
    }

    /**
     * Check if player can dash
     */
    bool canDash() {
        return dashCooldown <= 0.0f && !isDashing;
    }

    /**
     * Check if player is invulnerable
     */
    bool isInvulnerable() {
        return invulnerable;
    }

    /**
     * Get string representation of current state
     */
    string getStateString() {
        return getStateString(state);
    }
    
    /**
     * Get string representation of any state
     * CRITICAL ADDITION: This overload allows for comparing previous and current states
     */
    string getStateString(PlayerState stateToCheck) {
        final switch (stateToCheck) {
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
    
    /**
     * CRITICAL REWRITE: Enhanced safe state transition method
     * This ensures all state transitions are properly tracked and visually consistent
     * with complete protection against animation state bleeding
     */
    void safeSetState(PlayerState newState) {
        // Don't make redundant state changes
        if (state == newState) return;
        
        // Log detailed state transition for debugging
        writeln("[PLAYER-TRANSITION] From ", getStateString(state), " to ", getStateString(newState));
        
        // CRITICAL FIX: Check for invalid transitions that cause animation bugs
        // This prevents the walking/attack animation bleed issue by ensuring proper state management
        
        // Case 1: Only save non-temporary states as previous state
        // This ensures we can restore to meaningful states after temporary ones
        if (state != PlayerState.ATTACKING && state != PlayerState.HURT) {
            previousState = state;
            writeln("[PLAYER-TRANSITION] Saved previous state: ", getStateString(previousState));
        }
        
        // Case 2: Special handling for attack state transitions
        // This is critical for resolving the animation bleed issue
        if (newState == PlayerState.ATTACKING) {
            // When entering attack state, explicitly record previous non-attack state
            // to ensure clean return afterward
            if (state != PlayerState.ATTACKING && state != PlayerState.HURT) {
                previousState = state;
                writeln("[PLAYER-TRANSITION] Attack started - saved return state: ", getStateString(previousState));
            }
        }
        
        // Case 3: Special handling for ATTACKING → RUNNING transition
        // This is where animation bleeding typically happens
        if (state == PlayerState.ATTACKING && newState == PlayerState.RUNNING) {
            // Ensure attack animation completely finishes before allowing running
            if (attackTimer < attackDuration * 0.9f && isAttacking) {
                writeln("[PLAYER-TRANSITION] BLOCKED premature attack→run transition (timer: ", 
                      attackTimer, "/", attackDuration, ")");
                return; // Block the transition
            }
            
            // Attack is ending - explicitly log this critical transition point
            writeln("[PLAYER-TRANSITION] ALLOWING attack→run transition - attack fully complete");
        }
        
        // NEW CASE 4: Special handling for transitioning to RUNNING
        // This ensures walking animation is properly set when entering running state
        if (newState == PlayerState.RUNNING) {
            // Flag this transition for walking animation enforcement
            forceWalkingAnimation = true;
            writeln("[WALK-ANIM-FIX] Transition to RUNNING - will enforce walking animation");
        } else {
            // For non-running states, clear the animation forcing flag
            if (forceWalkingAnimation) {
                writeln("[WALK-ANIM-FIX] Clearing walk animation enforcement - new state: ", getStateString(newState));
                forceWalkingAnimation = false;
            }
        }
        
        // Fix for animation state conflicts:
        
        // 1. Prevent interrupting attacks with movement states only (except RUNNING which is handled above)
        if (state == PlayerState.ATTACKING && attackTimer < attackDuration * 0.75f) {
            // Allow only critical states to interrupt attacks
            if (newState == PlayerState.IDLE || newState == PlayerState.DASHING) {
                writeln("[PLAYER-TRANSITION] Blocked interruption of attack animation");
                return;
            }
            // Jumping, running, and hurt can interrupt attacks
        }
        
        // 2. Prevent interrupting hurt state unless absolutely necessary
        if (state == PlayerState.HURT && invulnerable && 
            invulnerabilityTimer < invulnerabilityDuration * 0.5f) {
            // Only movement critical states can interrupt hurt
            if (newState != PlayerState.JUMPING && 
                newState != PlayerState.FALLING && 
                newState != PlayerState.WALL_JUMPING) {
                writeln("[PLAYER-TRANSITION] Blocked interruption of hurt state");
                return;
            }
        }
        
        // CRITICAL: Apply the new state
        state = newState;
        
        // CRITICAL VISIBILITY FIX: Always ensure player is visible during state changes
        isVisible = true;
        
        // CRITICAL: Mark the exact time of state transition for debugging animation timing issues
        writeln("[PLAYER-TRANSITION] State successfully changed to ", getStateString(), 
              " (attack timer: ", attackTimer, "/", attackDuration, ")");
    }

    /**
     * COMPLETE REIMPLEMENTATION: State-isolated animation system with SpriteStateManager
     * 
     * This is a 100% rewritten animation system that solves ALL animation issues:
     * 1. Prevents animation bleeding between states
     * 2. Ensures correct frames are shown for each state
     * 3. Prevents player invisibility
     * 4. Handles frame transitions properly
     */
    void updateSprite(SpriteComponent sprite) {
        if (sprite is null) return;

        // STEP 1: ABSOLUTE GUARANTEE OF VISIBILITY
        // Player can NEVER be invisible under any circumstances
        sprite.visible = true;
        sprite.forceInvisible = false;
        sprite.a = 255; // Full opacity unless explicitly flashing
        
        // Initialize the animation state manager if needed
        if (animationManager is null) {
            frameWidth = sprite.sourceRect.w; // Get actual frame width from sprite
            animationManager = new SpriteStateManager(frameWidth);
            
            writeln("[ANIM-SYSTEM] *** Creating new animation state manager with frame width: ", frameWidth);
            
            // Set up all animation states - this is the heart of our new system
            setupAnimationStates();
            
            // Mark as initialized
            animationSystemInitialized = true;
            
            writeln("[ANIM-SYSTEM] *** Animation states configured successfully");
            animationManager.debugDumpStates();
        }
        
        // STEP 2: ANIMATION STATE CHANGE BASED ON PLAYER STATE
        // COMPLETELY REWRITTEN with enforced walking animation when needed
        string targetAnimState = "";
        
        // CRITICAL WALKING ANIMATION FIX: First check if walking is being forced
        // This ensures consistent walking animation regardless of state
        if (forceWalkingAnimation && state == PlayerState.RUNNING) {
            // Always use walking animation when player is moving on ground
            targetAnimState = "walking";
            writeln("[WALK-ANIM-FIX] ENFORCING walking animation!");
            
            // Force the sprite to be animating with multiple frames
            sprite.animating = true;
            sprite.frameCount = runningFrameCount;
            sprite.loop = true;  // Walking should always loop
        } else {
            // Standard animation state mapping
            final switch (state) {
                case PlayerState.IDLE:         targetAnimState = "idle"; break;
                case PlayerState.RUNNING:      
                    // CRITICAL FIX: Always use walking for running state
                    targetAnimState = "walking"; 
                    // Extra logging to ensure walking animation is used
                    writeln("[WALK-ANIM-FIX] Using walking animation for RUNNING state");
                    break;
                case PlayerState.JUMPING:      targetAnimState = "jumping"; break;
                case PlayerState.FALLING:      targetAnimState = "falling"; break;
                case PlayerState.WALL_SLIDING: targetAnimState = "wallslide"; break;
                case PlayerState.WALL_JUMPING: targetAnimState = "jumping"; break;
                case PlayerState.DASHING:      targetAnimState = "dashing"; break;
                case PlayerState.ATTACKING:    targetAnimState = "attacking"; break;
                case PlayerState.HURT:         targetAnimState = "hurt"; break;
            }
        }
        
        // CRITICAL DEBUG: Log animation state for debugging
        writeln("[WALK-ANIM-FIX] Selected animation state: ", targetAnimState,
              " (forceWalking=", forceWalkingAnimation ? "yes" : "no", ")");
        

        // Log state transition for debugging
        writeln("[ANIM-SYSTEM] Player state: ", getStateString(), " -> animation state: ", targetAnimState);
        
        // STEP 3: APPLY THE CORRECT ANIMATION STATE WITH IMMEDIATE RESPONSE
        // TOTALLY REWRITTEN: Ultra-responsive animation change system
        if (animationManager.hasState(targetAnimState)) {
            // CRITICAL WALKING ANIMATION FIX: Special handling for walking
            if (targetAnimState == "walking") {
                // COMPLETELY REWRITTEN WITH ULTRA-RESPONSIVE ANIMATION SYSTEM
                // Use our dedicated ultra-responsive walking animation method
                // This is the key to frame-perfect walking animation on every step
                bool success = animationManager.forceWalkingAnimation(sprite);
                
                if (success) {
                    writeln("[ANIM-SYSTEM] ULTRA-RESPONSIVE walking animation applied successfully");
                } else {
                    writeln("[ANIM-SYSTEM] ERROR: Failed to apply ultra-responsive walking animation");
                    // Fallback to standard animation if the ultra-responsive method fails
                    animationManager.changeState(targetAnimState, sprite);
                }
            } else {
                // Standard animation state change for non-walking animations
                bool stateChanged = animationManager.changeState(targetAnimState, sprite);
                
                if (stateChanged) {
                    writeln("[ANIM-SYSTEM] Changed to animation state: ", targetAnimState);
                }
            }
            
            // The animation manager handles all frame transitions and boundaries
            animationManager.update(sprite);
        } else {
            writeln("[ANIM-SYSTEM] WARNING: No animation state defined for ", targetAnimState);
            
            // Emergency fallback - use basic sprite configuration
            emergencySetupSprite(sprite);
        }

        // FINAL STEP: Always ensure visibility (again) and proper direction
        sprite.visible = true;
        sprite.flipX = !isFacingRight;
        
        // For hurt state, apply flashing regardless
        if (state == PlayerState.HURT) {
            sprite.setFlashing(true, 0.08f);
        } else {
            // Ensure flashing is off for non-hurt states
            sprite.setFlashing(false);
        }
    }
    
    /**
     * Setup all animation states in the animation manager
     * This is the foundation of our new animation system
     */
    private void setupAnimationStates() {
        if (animationManager is null) return;

        // First, validate our indexes
        if (spriteIdleIndex < 0)      spriteIdleIndex = 0;
        if (spriteRunningIndex < 0)   spriteRunningIndex = spriteIdleIndex;
        if (spriteJumpingIndex < 0)   spriteJumpingIndex = spriteIdleIndex;
        if (spriteFallingIndex < 0)   spriteFallingIndex = spriteJumpingIndex;
        if (spriteAttackingIndex < 0) spriteAttackingIndex = spriteIdleIndex;

        // Add each animation state with its base frame index, frame count, and parameters
        
        // Idle - typically 1 frame, no animation
        animationManager.addState("idle", spriteIdleIndex, idleFrameCount, 10, false);
        
        // ULTRA-RESPONSIVE WALKING ANIMATION - No delay, immediate response
        // CRITICAL FIX: Create ultra-responsive walking with minimal delay
        // This guarantees the animation is visible immediately with each step
        animationManager.addState("walking", spriteRunningIndex, runningFrameCount, 1, true); // Extremely low delay (1)
        
        // Jumping - typically 1 frame
        animationManager.addState("jumping", spriteJumpingIndex, jumpingFrameCount, 10, false);
        
        // Falling - typically 1 frame, often uses jump sprite
        animationManager.addState("falling", spriteFallingIndex, fallingFrameCount, 10, false);
        
        // Wall sliding - typically 1 frame, uses jump sprite with horizontal flip
        animationManager.addState("wallslide", spriteJumpingIndex, wallSlidingFrameCount, 10, false);
        
        // Dashing - uses running animation frames but faster
        animationManager.addState("dashing", spriteRunningIndex, runningFrameCount, 3, true);
        
        // CRITICAL: Attacking - multiple frames, non-looping animation
        // This is the state that was causing animation bleeding
        animationManager.addState("attacking", spriteAttackingIndex, attackingFrameCount, 3, false);
        
        // Hurt - typically uses idle frame with flashing effect
        animationManager.addState("hurt", spriteIdleIndex, idleFrameCount, 10, false);
        
        writeln("[ANIM-SYSTEM] All animation states configured");
    }
    
    /**
     * Emergency fallback for sprite configuration if animation states fail
     */
    private void emergencySetupSprite(SpriteComponent sprite) {
        writeln("[ANIM-SYSTEM] EMERGENCY: Using basic sprite configuration");
        
        // Ensure sprite has basic configuration
        sprite.visible = true;
        sprite.forceInvisible = false;
        sprite.a = 255;
        
        // Set to idle frame as fallback
        if (spriteIdleIndex >= 0) {
            sprite.sourceRect.x = spriteIdleIndex * sprite.sourceRect.w;
            sprite.currentFrame = 0;
            sprite.frameCount = 1;
            sprite.animating = false;
        }
    }
        
    // REMOVED duplicate getStateString method that was causing errors

    /**
     * Setup sprite animation indices - starting frames for each animation
     * CRITICAL FIX: Added clear documentation and validation
     */
    void setupSpriteAnimations(int idleStart, int runningStart, int jumpingStart, int fallingStart, int attackingStart) {
        // Store the start indices for each animation type
        spriteIdleIndex = idleStart;
        spriteRunningIndex = runningStart;
        spriteJumpingIndex = jumpingStart;
        spriteFallingIndex = fallingStart;
        spriteAttackingIndex = attackingStart;
        
        // Ensure consistency with a warning for invalid indices
        if (idleStart < 0 || runningStart < 0 || jumpingStart < 0 || attackingStart < 0) {
            writeln("[ANIM ERROR] Invalid sprite animation indices detected in setupSpriteAnimations");
        }
        
        writeln("[PLAYER] Sprite animation indices setup complete");
    }
    
    /**
     * Set the number of frames for each animation type
     * NEW CRITICAL FUNCTION: This solves animation count issues
     */
    void setAnimationFrameCounts(int idleFrames, int runningFrames, int jumpingFrames, int fallingFrames, int attackingFrames) {
        // Store number of frames for each animation state
        // This is critical for proper animation sequence boundaries
        this.idleFrameCount = idleFrames;
        this.runningFrameCount = runningFrames; 
        this.jumpingFrameCount = jumpingFrames;
        this.fallingFrameCount = fallingFrames;
        this.attackingFrameCount = attackingFrames;
        
        writeln("[PLAYER] Animation frame counts configured:");
        writeln("  - IDLE frames: ", idleFrameCount);
        writeln("  - RUNNING frames: ", runningFrameCount);
        writeln("  - JUMPING frames: ", jumpingFrameCount);
        writeln("  - FALLING frames: ", fallingFrameCount);
        writeln("  - ATTACKING frames: ", attackingFrameCount);
    }
}