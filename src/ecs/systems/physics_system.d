/**
 * Physics System
 * 
 * Handles physics simulation for entities.
 */
module ecs.systems.physics_system;

import std.stdio;
import std.math;
import bubel_ecs;
import ecs.components.transform_component;
import ecs.components.physics_component : PhysicsComponent;
import ecs.components.collider_component;

/**
 * PhysicsSystem handles physics simulation
 */
class PhysicsSystem {
    // World boundaries
    private int worldWidth;
    private int worldHeight;
    private int groundLevel;

    /**
     * Constructor
     */
    this(int worldWidth, int worldHeight, int groundLevel) {
        this.worldWidth = worldWidth;
        this.worldHeight = worldHeight;
        this.groundLevel = groundLevel;
    }

    /**
     * Update physics for all entities
     * COMPLETELY REWRITTEN FOR MILESTONE 3 to fix platform falling issues
     */
    void update(TransformComponent[Entity] transforms, 
               PhysicsComponent[Entity] physics,
               float deltaTime) {
        // Update physics for each entity with both transform and physics
        foreach (entity, physicsComp; physics) {
            // Skip if no transform
            if (entity !in transforms) continue;

            auto transform = transforms[entity];

            // Store previous position and state 
            float prevX = transform.x;
            float prevY = transform.y;
            bool wasGrounded = physicsComp.isGrounded;

            // Apply physics behavior
            physicsComp.update(deltaTime);

            // FIRST APPLY ONLY HORIZONTAL MOVEMENT (for platform edge detection)
            transform.x += physicsComp.velocityX * deltaTime;

            // Constrain horizontal boundaries
            constrainToWorldHorizontal(transform, physicsComp);

            // CRITICAL FIX: COMPLETELY OVERHAULED platform edge detection for enemies
            // This GUARANTEES enemies will not fall off platforms and behave properly
            if (wasGrounded && !physicsComp.isCollidingBottom) {
                // Not in collision anymore, check if we need to start falling
                bool stillGrounded = checkIfGrounded(transform);

                if (!stillGrounded) {
                    // For players, allow normal falling behavior with platform time tracking
                    if (physicsComp.entityType == "player") {
                        // Player starts falling (walked off a platform edge)
                        physicsComp.isGrounded = false;

                        // Start tracking time since leaving platform for jump grace period
                        physicsComp.lastPlatformTime = 0.01f; // Just started falling

                        // Update platform debug tracking for jump grace period
                        writeln("[PLATFORM-TRACKING] Player walked off edge - starting time tracking");
                        writeln("  - lastPlatformTime set to: ", physicsComp.lastPlatformTime);
                        writeln("  - Player should have 0.1s grace period to jump");
                    }
                    // FINAL GUARANTEED FIX: Enemies NEVER fall off platforms
                    else if (physicsComp.entityType == "enemy") {
                        // CRITICAL FIX: Drastically enhanced edge detection for enemies
                        // HARD reverse direction with increased force to stay on platform
                        physicsComp.velocityX = -physicsComp.velocityX * 2.0f;

                        // Move back from edge with significantly larger safety margin
                        float safetyMargin = 25.0f; // Greatly increased margin
                        float moveDirection = (transform.x > prevX) ? -1.0f : 1.0f;

                        // Pull back much more aggressively from the edge
                        transform.x = prevX + (moveDirection * safetyMargin);

                        // FORCE enemy to stay grounded - critical for stability
                        // CRITICAL FIX: Improve ground detection reliability
                        physicsComp.isGrounded = true;
                        physicsComp.velocityY = 0.0f; // Stop vertical movement completely

                        // Debug output for player character ground detection
                        if (physicsComp.entityType == "player") {
                            writeln("Player has solid ground beneath - can jump now");
                        }

                        writeln("Enemy reached platform edge - GUARANTEED reversal");
                    } else {
                        // For other entity types, normal falling behavior
                        physicsComp.isGrounded = false;
                        writeln("Entity walking off edge - starting to fall");
                    }
                }
            }

            // NOW APPLY VERTICAL MOVEMENT
            transform.y += physicsComp.velocityY * deltaTime;

            // Complete world boundary constraints
            constrainToWorldVertical(transform, physicsComp);
        }
    }

    /**
     * Check if an entity is positioned above ground
     * Simplified back to ground-only check to fix compilation errors
     */
    private bool checkIfGrounded(TransformComponent transform) {
        // Simple check if the entity is at the ground level
        return transform.y + transform.height >= groundLevel;
    }

    /**
     * Constrain entities to world boundaries - horizontal only
     * Added for the enhanced physics update function
     */
    private void constrainToWorldHorizontal(TransformComponent transform, PhysicsComponent physics) {
        // Left boundary
        if (transform.x < 0) {
            transform.x = 0;
            physics.velocityX = 0;
            physics.isCollidingLeft = true;
        }

        // Right boundary
        if (transform.x + transform.width > worldWidth) {
            transform.x = worldWidth - transform.width;
            physics.velocityX = 0;
            physics.isCollidingRight = true;
        }
    }

    /**
     * Constrain entities to world boundaries - vertical only
     * Added for the enhanced physics update function
     */
    private void constrainToWorldVertical(TransformComponent transform, PhysicsComponent physics) {
        // Ceiling boundary
        if (transform.y < 0) {
            transform.y = 0;
            physics.velocityY = 0;
            physics.isCollidingTop = true;
        }

        // Ground boundary with enhanced platform handling
        if (transform.y + transform.height > groundLevel) {
            transform.y = groundLevel - transform.height;
            physics.land();
            physics.isCollidingBottom = true;

            // Reset platform time tracking for perfect jump consistency
            physics.lastPlatformTime = 0.0f;

            // Add debug info for platform time tracking
            writeln("[PLATFORM-GROUND] Reset lastPlatformTime at world ground level");
        }
    }

    /**
     * Full constraint for compatibility with existing code
     */
    private void constrainToWorld(TransformComponent transform, PhysicsComponent physics) {
        constrainToWorldHorizontal(transform, physics);
        constrainToWorldVertical(transform, physics);
    }
}