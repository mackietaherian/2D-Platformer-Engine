/**
 * Physics Component
 * 
 * Handles physics properties and behavior for an entity.
 */
module ecs.components.physics_component;

import std.stdio;
import std.math;
import bubel_ecs;
import config_manager;

/**
 * PhysicsComponent defines the physical properties of an entity
 */
class PhysicsComponent : Component {
    // Position and movement
    float velocityX = 0.0f;
    float velocityY = 0.0f;

    // Standard physics values that work reliably
    float accelerationX = 1500.0f;  // Moderate acceleration for smooth control
    float fricGroundX = 800.0f;     // Medium ground friction for responsive stopping 
    float fricAirX = 50.0f;         // Light air friction for good air control
    float platformFriction = 500.0f; // REDUCED platform friction to allow more sliding

    // Gravity and jump
    float gravity = 2000.0f;        // Higher gravity for better feel
    float maxFallSpeed = 1000.0f;   // Higher fall speed for snappier movement
    float jumpForce = 800.0f;       // Higher jump force
    float jumpGravityMult = 0.45f;  // Lower gravity while jumping for better control

    // Variable jump height (NEW)
    float jumpTimer = 0.0f;
    float maxJumpTime = 0.3f;       // How long player can hold jump button
    bool jumpButtonHeld = false;    // Tracks if jump button is being held

    // Wall sliding and jumping - IMPROVED FOR MILESTONE 3
    float wallSlideFriction = 0.80f;  // Friction when sliding on wall
    float wallJumpForceX = 500.0f;    // Wall jump horizontal force (increased for more momentum)
    float wallJumpForceY = 650.0f;    // Wall jump vertical force (increased for higher jumps)
    bool canWallJumpMidAir = true;    // Allows wall jumping even when airborne
    float wallJumpControlDelay = 0.15f; // Short delay before player regains full control after wall jump
    float wallJumpControlTimer = 0.0f;  // Timer for tracking control delay

    // Active state for physics (used when destroying entities)
    bool isActive = true;

    // Entity type for behavior differentiation
    string entityType = "default";  // Can be "player", "enemy", or "default"

    // Dash
    float dashForce = 1000.0f;      // Dash speed
    float dashDuration = 0.2f;      // Dash duration in seconds
    float dashTimer = 0.0f;         // Track dash time
    int dashDirection = 0;          // Track dash direction for collision fixes

    // Movement parameters
    float moveSpeed = 300.0f;       // Maximum horizontal speed
    float moveControlAir = 0.6f;    // Air control multiplier

    // State flags
    bool isGrounded = false;
    bool isJumping = false;
    bool isDashing = false;
    bool wasWallColliding = false;  // Track if we were colliding with a wall last frame

    // Collision flags
    bool isCollidingTop = false;
    bool isCollidingRight = false;
    bool isCollidingLeft = false;
    bool isCollidingBottom = false;  // Added to track bottom collisions

    // Platform tracking - Used for debugging jump issues
    float lastPlatformTime = 0.0f;   // Time since last platform contact

    /**
     * Constructor with default values
     */
    this() {
        // Load config values
        auto config = ConfigManager.getInstance();

        // Set physics parameters from config
        gravity = config.gravity;
        fricGroundX = config.friction * 1000.0f; // Scale for proper feel
        fricAirX = config.airFriction * 80.0f;   // Scale for proper feel

        // Set player movement parameters from config
        jumpForce = config.playerJumpForce;
        moveSpeed = config.playerMoveSpeed;
        maxJumpTime = config.playerMaxJumpHoldTime;

        // Set wall jump parameters from config
        wallJumpForceX = config.playerWallJumpForceX;
        wallJumpForceY = config.playerWallJumpForceY;
        wallJumpControlDelay = config.playerWallJumpControlDelay;

        // Set dash parameters from config
        dashForce = config.playerDashForce;
        dashDuration = config.playerDashDuration;
    }

    /**
     * Reset collision flags before each physics update
     */
    void resetCollisionFlags() {
        wasWallColliding = isCollidingLeft || isCollidingRight;
        isCollidingTop = false;
        isCollidingRight = false;
        isCollidingLeft = false;
        isCollidingBottom = false;
    }

    /**
     * Apply horizontal movement input - TOTALLY REWRITTEN
     */
    void moveX(float direction) {
        // Skip if no input
        if (direction == 0) {
            return;
        }

        // Simple direct velocity approach works best in practice
        float targetSpeed = direction * moveSpeed;

        // Different acceleration based on grounded state for better feel
        float accelRate = isGrounded ? 0.25f : 0.15f;

        // Apply movement with proper acceleration 
        velocityX += (targetSpeed - velocityX) * accelRate;

        // Enforce very strong speed cap
        float speedCap = moveSpeed;
        if (abs(velocityX) > speedCap) {
            velocityX = (velocityX > 0) ? speedCap : -speedCap;
        }

        writeln("[MOVE] velocityX=", velocityX, " grounded=", isGrounded);
    }

    /**
     * Apply a jump - Fixed reliable version
     * Simple and effective jumping from any surface
     */
    void jump() {
        // Apply immediate jump velocity - no complex checks
        velocityY = -jumpForce * 1.1f;

        // Set jumping flag and reset timers
        isJumping = true;
        jumpTimer = 0.0f;
        jumpButtonHeld = true;

        // Clear collision flags to avoid physics interference
        isGrounded = false;
        isCollidingBottom = false;

        writeln("[JUMP SUCCESS] Jump applied with velocity: ", velocityY);
    }

    /**
     * Set the jump button state - NEW
     */
    void setJumpButton(bool held) {
        jumpButtonHeld = held;

        // If button is released while jumping, cut the jump short
        if (!held && isJumping && velocityY < 0) {
            // Apply a small damping to vertical velocity when button is released
            velocityY *= 0.5f;
            writeln("Jump released early - cutting jump height");
        }
    }

    /**
     * Apply a wall jump with enhanced push-away effect
     * MILESTONE 3: SIGNIFICANTLY ENHANCED with better feel and controls
     */
    void wallJump(float direction) {
        // Get wall jump parameters from config
        auto config = ConfigManager.getInstance();

        // Store these locally to allow for runtime modification through boosting
        wallJumpForceX = config.playerWallJumpForceX;
        wallJumpForceY = config.playerWallJumpForceY;
        wallJumpControlDelay = config.playerWallJumpControlDelay;
        velocityX = direction * wallJumpForceX * 1.2f;
        velocityY = -wallJumpForceY;

        // Add a slight boost based on current velocity for more natural movement
        // This prevents the "stuck on wall" feeling when repeatedly wall jumping
        if (abs(velocityX) > 50.0f) {
            // If we already have momentum, preserve some of it
            velocityX += velocityX * 0.2f * direction;
        }

        // Cap the maximum force for predictable wall jumping
        float maxWallJumpForce = wallJumpForceX * 1.5f;
        if (abs(velocityX) > maxWallJumpForce) {
            velocityX = (velocityX > 0 ? 1.0f : -1.0f) * maxWallJumpForce;
        }

        // Update state
        isGrounded = false;
        isJumping = true;
        jumpTimer = 0.0f;
        jumpButtonHeld = true;

        // Set the control delay timer to create a brief moment where the player 
        // momentum continues in the wall jump direction
        // This creates the push-away effect requested in the requirements
        wallJumpControlTimer = wallJumpControlDelay;

        writeln("Greatly enhanced wall jump applied with force: (", velocityX, ", ", velocityY, ")");
    }

    /**
     * Apply a dash in the specified direction
     */
    void dash(float dirX, float dirY) {
        // Normalize direction
        float length = sqrt(dirX * dirX + dirY * dirY);
        if (length > 0) {
            dirX /= length;
            dirY /= length;
        } else {
            dirX = 1.0f;  // Default to right if no direction
            dirY = 0.0f;
        }

        // Store dash direction for collision handling
        dashDirection = dirX > 0 ? 1 : (dirX < 0 ? -1 : 0);

        // Apply dash velocity
        velocityX = dirX * dashForce;
        velocityY = dirY * dashForce;
        isDashing = true;
        dashTimer = 0.0f;

        writeln("Dash applied with velocity: (", velocityX, ", ", velocityY, ")");
    }

    /**
     * End dash state
     */
    void endDash() {
        isDashing = false;

        // Fix for wall collision bug: if ending dash while colliding with wall, 
        // adjust position slightly away from the wall and zero the velocity in that direction
        if (isCollidingLeft || isCollidingRight) {
            if (isCollidingLeft) {
                velocityX = fmax(0, velocityX); // Zero negative X velocity
            } else if (isCollidingRight) {
                velocityX = fmin(0, velocityX); // Zero positive X velocity
            }
            velocityY = fmin(abs(velocityY * 0.5f), 100.0f); // Reduce vertical speed when hitting wall
        }

        // Cap velocity after dash
        float maxPostDashSpeed = moveSpeed * 1.2f;

        if (abs(velocityX) > maxPostDashSpeed) {
            velocityX = velocityX > 0 ? maxPostDashSpeed : -maxPostDashSpeed;
        }

        dashDirection = 0;
        writeln("Dash ended");
    }

    /**
     * Stop all movement - NEW (used for attack)
     */
    void stopMovement() {
        velocityX = 0.0f;
        writeln("Movement stopped");
    }

    /**
     * Called when landing on a surface - COMPLETELY OVERHAULED for jump stability
     * This ensures consistent landing behavior across all surfaces
     */
    void land() {
        // Skip if already landed to prevent redundant state changes
        if (isGrounded && velocityY == 0) {
            writeln("[LAND] Already landed - skipping redundant landing");
            return;
        }

        // SUPER RELIABLE LANDING SEQUENCE
        // Reset ALL physics states related to being in the air
        velocityY = 0;             // Zero vertical velocity
        isGrounded = true;         // Set primary ground flag
        isCollidingBottom = true;  // Set secondary ground flag for redundancy
        isJumping = false;         // Reset jumping state
        jumpTimer = 0.0f;          // Reset jump timer
        jumpButtonHeld = false;    // Reset button state for safety
        isCollidingTop = false;    // Clear any ceiling collisions

        // Detailed landing diagnostics
        writeln("[LAND-DEBUG] Complete landing sequence applied:");
        writeln("  - velocityY: ", velocityY);
        writeln("  - isGrounded: ", isGrounded);
        writeln("  - isCollidingBottom: ", isCollidingBottom);
        writeln("  - isJumping: ", isJumping);
        writeln("  - jumpTimer: ", jumpTimer);

        // Eliminate small horizontal velocities for stable stance
        if (abs(velocityX) < 15.0f) {
            velocityX = 0.0f;
            writeln("  - Small horizontal velocity zeroed for stability");
        }

        writeln("[LAND-SUCCESS] Entity successfully landed on surface");
    }

    /**
     * Update method to apply physics each frame
     */
    void update(float deltaTime) {
        // Platform transition stabilization - prevents jitter
        if (isGrounded || isCollidingBottom) {
            // Reset timer when definitely on a surface
            lastPlatformTime = 0.0f;

            // Always ensure consistent grounded state when on a platform
            isGrounded = true;
            isCollidingBottom = true;
        } else {
            // Platform transition handling
            lastPlatformTime += deltaTime;

            // Classic platform grace period - considered standard in platformers
            // This eliminates jitter when moving between platforms
            if (lastPlatformTime < 0.09f && velocityY >= 0) {
                // Keep player grounded for a small time after leaving platform edge
                // Only if we're not actively jumping/falling (velocityY >= 0)
                isGrounded = true;
                isCollidingBottom = true;
            }
        }

        // Update wall jump control timer
        if (wallJumpControlTimer > 0) {
            wallJumpControlTimer -= deltaTime;
            if (wallJumpControlTimer <= 0) {
                wallJumpControlTimer = 0;
                // No need to do anything else when timer expires
            }
        }

        // Update dash timer and state
        if (isDashing) {
            dashTimer += deltaTime;
            if (dashTimer >= dashDuration) {
                endDash();
            }

            // Fix for wall collision bug: if dashing into a wall, end dash early
            if ((dashDirection < 0 && isCollidingLeft) || 
                (dashDirection > 0 && isCollidingRight)) {
                endDash();
            }

            // During dash, don't apply other physics
            return;
        }

        // Update variable jump height
        if (isJumping) {
            jumpTimer += deltaTime;

            // Allow variable jump height based on button hold
            if (jumpButtonHeld && jumpTimer < maxJumpTime && velocityY < 0) {
                // Add additional upward force while button is held and within max time
                float jumpFactor = 1.0f - (jumpTimer / maxJumpTime);
                velocityY -= gravity * jumpFactor * 0.4f * deltaTime;
            }

            // If hit ceiling or max time reached, stop variable jump
            if (isCollidingTop || jumpTimer >= maxJumpTime) {
                isJumping = false;
            }
        }

        // Apply gravity if not grounded
        if (!isGrounded) {
            // Variable gravity - lower when ascending for better jump feel
            float gravityMultiplier = (velocityY < 0 && isJumping) ? jumpGravityMult : 1.0f;
            velocityY += gravity * gravityMultiplier * deltaTime;

            // Limit fall speed
            if (velocityY > maxFallSpeed) {
                velocityY = maxFallSpeed;
            }

            // Wall sliding
            if ((isCollidingLeft || isCollidingRight) && velocityY > 0) {
                velocityY *= wallSlideFriction;
            }
        }

        // Simple friction system with normalized values
        if (abs(velocityX) > 0.01f) {
            // Use medium friction on ground, very low in air
            float friction = isGrounded ? 800.0f : 50.0f;

            // Calculate friction amount for this frame
            float frictionAmount = friction * deltaTime;

            // Apply friction in the opposite direction of movement
            if (abs(velocityX) <= frictionAmount) {
                // If friction would stop us completely, just set to zero
                velocityX = 0;
            } else {
                // Otherwise apply appropriate friction
                velocityX -= frictionAmount * (velocityX > 0 ? 1 : -1);
            }

            // Zero out very small velocities to prevent micro-movements
            if (isGrounded && abs(velocityX) < 5.0f) {
                velocityX = 0;
            }
        }
    }
}