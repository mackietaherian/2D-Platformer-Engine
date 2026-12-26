/**
 * Collision System
 * 
 * Handles collision detection and resolution between entities.
 */
module ecs.systems.collision_system;

import std.stdio;
import std.math;
import bubel_ecs;
import ecs.components.transform_component;
import ecs.components.physics_component;
import ecs.components.collider_component;
import ecs.components.player_component;
import bubel_ecs;
import target;

/**
 * Collider types
 */
enum ColliderType {
    STATIC,    // Immovable objects like walls, floors
    DYNAMIC,   // Regular movable objects
    PLATFORM,  // One-way platforms (collide only from top)
    TRIGGER    // Trigger areas that don't resolve collisions
}

/**
 * CollisionSystem handles collision detection and resolution
 */
class CollisionSystem {
    // Component references
    private PlayerComponent[Entity] players;
    
    // Sweep and prune optimization data structures
    private Entity[] activeEntities;

    /**
     * Update method processes collisions between entities
     */
    void update(TransformComponent[Entity] transforms, 
               PhysicsComponent[Entity] physics,
               ColliderComponent[Entity] colliders,
               PlayerComponent[Entity] playerComponents) {
        this.players = playerComponents;
        // Reset collision flags for physics entities
        foreach (entity, physComp; physics) {
            physComp.resetCollisionFlags();
        }

        // Build active entities list
        activeEntities.length = 0;
        foreach (entity, _; colliders) {
            if (entity in transforms) {
                activeEntities ~= entity;
            }
        }

        // Process platforms - special handling for one-way platforms
        processPlatformCollisions(transforms, physics, colliders, players);

        // Check collisions between all active entities
        for (int i = 0; i < activeEntities.length; i++) {
            Entity entityA = activeEntities[i];

            // Skip entities without physics
            if (entityA !in physics) continue;

            auto transformA = transforms[entityA];
            auto physicsA = physics[entityA];
            auto colliderA = colliders[entityA];

            // Skip static objects
            if (colliderA.type == ColliderType.STATIC) continue;

            // Process collisions with other entities
            for (int j = 0; j < activeEntities.length; j++) {
                if (i == j) continue; // Skip self

                Entity entityB = activeEntities[j];

                // Skip if B doesn't have required components
                if (entityB !in transforms || entityB !in colliders) continue;

                auto transformB = transforms[entityB];
                auto colliderB = colliders[entityB];

                // CRITICAL FIX: Don't skip platform collisions anymore
                // Check for platform tag but process it like any other solid object
                if (colliderB.tag == "platform") {
                    writeln("[COLLISION] Processing platform collision as SOLID object");
                    // Continue normal collision processing - platforms are solid from all directions
                }

                // Process collision
                if (checkAABBCollision(transformA, transformB)) {
                    // Get physics for B if it exists
                    PhysicsComponent physicsB = null;
                    if (entityB in physics) physicsB = physics[entityB];

                    // Resolve collision
                    resolveCollision(entityA, transformA, physicsA, colliderA,
                                    entityB, transformB, physicsB, colliderB);
                }
            }
        }
    }

    /**
     * Specialized handling for platform collisions
     * MAJOR CRITICAL FIX: All platforms are now COMPLETELY SOLID from all directions
     */
    private void processPlatformCollisions(TransformComponent[Entity] transforms, 
                                         PhysicsComponent[Entity] physics,
                                         ColliderComponent[Entity] colliders,
                                         PlayerComponent[Entity] players) {
        // This section processes any entities that USED to be marked as PLATFORM type
        // They're now static but still have the "platform" tag for identification
        foreach (entity, collider; colliders) {
            if (collider.tag == "platform" && entity in transforms) {
                // CRITICAL FIX: No special handling needed - platforms are now STATIC type
                // and fully solid from all directions
                writeln("[PLATFORM-COLLIDE] Processing solid platform entity: ", entity);
                auto platformTransform = transforms[entity];

                // Check against all entities with physics
                foreach (otherEntity, physicsComp; physics) {
                    // Skip if entity doesn't have transform or collider
                    if (otherEntity !in transforms || otherEntity !in colliders) continue;

                    auto otherTransform = transforms[otherEntity];
                    auto otherCollider = colliders[otherEntity];

                    // Skip static objects
                    if (otherCollider.type == ColliderType.STATIC) continue;

                    // Check if there's a full collision between entity and platform
                    bool fullCollision = checkAABBCollision(otherTransform, platformTransform);
                    
                    // CRITICAL FIX: Always treat platforms as solid objects
                    // This ensures the player never passes through platforms from any direction
                    if (fullCollision) {
                        // Calculate overlap on each axis to determine best resolution direction
                        float overlapX = calculateXOverlap(otherTransform, platformTransform);
                        float overlapY = calculateYOverlap(otherTransform, platformTransform);
                        
                        // Resolve collision based on minimum displacement
                        if (abs(overlapX) < abs(overlapY)) {
                            // Resolve on X axis
                            otherTransform.x += overlapX;
                            
                            // Update physics flags
                            if (overlapX > 0) {
                                physicsComp.isCollidingLeft = true;
                                physicsComp.velocityX = 0;
                            } else {
                                physicsComp.isCollidingRight = true;
                                physicsComp.velocityX = 0;
                            }
                            
                            writeln("[SOLID-PLATFORM] X-axis collision resolved");
                        } else {
                            // Resolve on Y axis
                            otherTransform.y += overlapY;
                            
                            // Update physics flags
                            if (overlapY > 0) {
                                // Hitting platform from below
                                physicsComp.isCollidingTop = true;
                                physicsComp.velocityY = 0;
                                writeln("[SOLID-PLATFORM] Bottom collision - player cannot pass through");
                            } else {
                                // Landing on platform from above (normal case)
                                otherTransform.y = platformTransform.y - otherTransform.height;
                                physicsComp.isGrounded = true;
                                physicsComp.isCollidingBottom = true;
                                physicsComp.velocityY = 0;
                                
                                // Debug output
                                writeln("[SOLID-PLATFORM] Landed on platform from above");
                            }
                        }
                        
                        // For player entities, handle additional player state updates
                        if (otherEntity in players) {
                            auto player = players[otherEntity];
                            writeln("[PLAYER-PLATFORM] Player collided with solid platform");
                            
                            // Ensure player is visible
                            player.isVisible = true;
                            
                            // If player is on top of platform, set grounded state properly
                            if (overlapY < 0 && abs(overlapY) < abs(overlapX)) {
                                physicsComp.isGrounded = true;
                                physicsComp.isJumping = false;
                                physicsComp.jumpTimer = 0.0f;
                                writeln("[PLAYER-PLATFORM] Player landed on platform - grounded state set");
                            }
                        }
                        
                        // Skip checking additional conditions for this entity-platform pair
                        continue;
                    }
                    
                    // The code below handles platform edge detection for falling off
                    // Calculate previous position (before physics update)
                    float prevY = otherTransform.y - physicsComp.velocityY * 0.016f;
                    float prevBottom = prevY + otherTransform.height;

                    // Check if was above platform in the previous frame
                    bool wasAbove = prevBottom <= platformTransform.y + 5.0f;

                    // Check if there's horizontal overlap
                    bool horizontalOverlap = 
                        otherTransform.x + otherTransform.width > platformTransform.x &&
                        otherTransform.x < platformTransform.x + platformTransform.width;
                    
                    // Define vertical collision check - fixed undefined identifier error
                    bool verticalCollision = 
                        otherTransform.y + otherTransform.height >= platformTransform.y - 5.0f && // Small margin above
                        otherTransform.y + otherTransform.height <= platformTransform.y + 10.0f;  // Small margin below
                    
                    // The player will never pass through platforms from any direction

                    // CRITICAL FIX: Completely revamped platform landing logic
                    // This fix ensures the player can always jump from platforms correctly
                    if (horizontalOverlap && verticalCollision) {
                        // Land on platform with proper positioning
                        otherTransform.y = platformTransform.y - otherTransform.height;
                        
                        // SUPER ULTRA RELIABLE PLATFORM LANDING SYSTEM:
                        // Triple redundant state setting to ensure 100% reliable jumping from platforms
                        
                        // 1. PRIMARY LANDING STATE SETTING
                        physicsComp.land();            // Basic landing function
                        
                        // 2. CRITICAL STATE FLAGS - Used by jump detection systems
                        physicsComp.isGrounded = true;       // Primary ground detection flag
                        physicsComp.isCollidingBottom = true; // Secondary collision flag
                        
                        // 3. CLEARING ALL CONFLICTING STATES
                        physicsComp.isJumping = false;       // Reset jump state
                        physicsComp.jumpTimer = 0.0f;        // Reset jump timer
                        physicsComp.isCollidingTop = false;  // Clear any ceiling collision
                        
                        // 4. ENFORCING PROPER PHYSICS
                        physicsComp.velocityY = 0;           // Zero vertical velocity for stability
                        
                        // 5. EMERGENCY DEBUGGING FLAG - Used for tracing platform jump issues
                        physicsComp.lastPlatformTime = 0.0f; // Reset platform timer
                        
                        // Detailed debug output for player platform landing
                        if (otherEntity in players) {
                            auto player = players[otherEntity];
                            writeln("[PLATFORM] Player landed with enhanced jump support:");
                            writeln("  - Current state: ", player.getStateString());
                            writeln("  - isGrounded: ", physicsComp.isGrounded);
                            writeln("  - isCollidingBottom: ", physicsComp.isCollidingBottom);
                            writeln("  - velocityY zeroed: ", physicsComp.velocityY);
                        }
                        
                        // ENHANCED MILESTONE 3: COMPLETE OVERHAUL of platform state detection
                        // This properly fixes the idle state detection bug on all platform types
                        if (otherEntity in players) {
                            PlayerComponent player = players[otherEntity];
                            
                            // COMPLETELY REWRITTEN: No automatic state changes
                            // Only update physics properties, not animation states
                            // This lets the input system handle all animations based on user input
                            
                            // Update physics flags only - FIXED: removed canJump which doesn't exist
                            physicsComp.isGrounded = true;
                            physicsComp.isJumping = false;
                            physicsComp.jumpTimer = 0.0f;
                            
                            // Debug output
                            writeln("[PLATFORM] Physics flags updated but animation state unchanged");
                            
                            // Important: Zero out small velocities to prevent micro-sliding on platforms
                            if (abs(physicsComp.velocityX) < 10.0f) {
                                physicsComp.velocityX = 0;
                            }
                        }

                        writeln("Landed on platform!");

                        // ULTRA-RELIABLE PLAYER STATE UPDATE ON PLATFORM LANDING
                        // This is a critical fix for both state transitions and jumping
                        if (otherEntity in players) {
                            auto player = players[otherEntity];
                            
                            // DETAILED PLATFORM STATE DIAGNOSTICS
                            writeln("[PLATFORM-DEBUG] Detailed platform landing diagnostics:");
                            writeln("  - Current player state: ", player.getStateString());
                            writeln("  - isGrounded: ", physicsComp.isGrounded);
                            writeln("  - isCollidingBottom: ", physicsComp.isCollidingBottom);  
                            writeln("  - velocityX: ", physicsComp.velocityX);
                            writeln("  - velocityY: ", physicsComp.velocityY);
                            
                            // GUARANTEED JUMP READINESS - Reset ALL states that could interfere with jumping
                            physicsComp.isJumping = false;
                            physicsComp.jumpTimer = 0.0f;
                            physicsComp.isCollidingTop = false;
                            physicsComp.velocityY = 0;
                            
                            // COMPLETELY REWRITTEN: No automatic state transitions
                            // This fixes animations playing without player input
                            
                            // Only ensure player visibility but DO NOT change animation state
                            player.isVisible = true;
                            
                            // Ensure physics is properly set up for the next player input
                            physicsComp.velocityY = 0;
                            
                            // Let player state be driven ONLY by input
                            writeln("[PLATFORM] Player landed - ready for input-driven state transitions");
                        }
                    } else if (wasAbove && !horizontalOverlap && physicsComp.isGrounded) {
                        // No longer horizontally overlapping with platform - start falling
                        physicsComp.isGrounded = false;
                        writeln("Walking off platform edge - starting to fall");
                    }
                }
            }
        }
    }

    /**
     * Check if two AABBs are colliding
     */
    private bool checkAABBCollision(TransformComponent a, TransformComponent b) {
        return (a.x < b.x + b.width &&
                a.x + a.width > b.x &&
                a.y < b.y + b.height &&
                a.y + a.height > b.y);
    }

    /**
     * Resolve collision between two entities
     */
    private void resolveCollision(Entity entityA, TransformComponent transformA, PhysicsComponent physicsA, ColliderComponent colliderA,
                                 Entity entityB, TransformComponent transformB, PhysicsComponent physicsB, ColliderComponent colliderB) {
        // Handle enemy-player collision
        // CRITICAL FIX: Update tag detection to properly handle both "enemy" and "target" tags
        // Some code might be using "enemy" while others use "target" for the same entities
        bool isPlayerCollidingWithEnemy = 
            (colliderA.tag == "player" && (colliderB.tag == "enemy" || colliderB.tag == "target")) ||
            ((colliderA.tag == "enemy" || colliderA.tag == "target") && colliderB.tag == "player");
            
        if (isPlayerCollidingWithEnemy) {
            // Get the player and enemy/target entities
            Entity playerEntity = colliderA.tag == "player" ? entityA : entityB;
            Entity targetEntity = (colliderA.tag == "target" || colliderA.tag == "enemy") ? entityA : entityB;
            
            // If this is the player attacking the target
            if (playerEntity in players && colliderA.tag != colliderB.tag) {
                auto player = players[playerEntity];
                
                // If player is attacking, damage the target
                if (player.state == PlayerState.ATTACKING) {
                    // Find target instance
                    foreach (target; Target.allTargets) {
                        if (target.entityId == targetEntity) {
                            // FIXED: Reduced damage to 30 so enemies don't die instantly
                            // This makes combat more interesting and gives enemies a chance
                            target.takeHit(30); // Now takes ~2 hits to kill enemy
                            writeln("Target hit by player attack! Dealing 30 damage.");
                            break;
                        }
                    }
                }
                // If enemy/target hits player, damage player
                else if (player.state != PlayerState.ATTACKING) {
                    // Deal 20% damage to player
                    int damageAmount = cast(int)(player.maxHealth * 0.2);
                    player.takeDamage(damageAmount);
                    player.isVisible = true;
                    writeln("Player took ", damageAmount, " damage! Health: ", player.health);
                }
            }
        }

        // Skip if either collider is a trigger
        if (colliderA.type == ColliderType.TRIGGER || colliderB.type == ColliderType.TRIGGER) {
            // Handle trigger logic here
            return;
        }

        // Calculate overlap on each axis
        float overlapX = calculateXOverlap(transformA, transformB);
        float overlapY = calculateYOverlap(transformA, transformB);

        // Determine which collision axis is smallest for minimal resolution
        bool resolveOnX = abs(overlapX) < abs(overlapY);

        // Special handling for dashing entities when colliding with walls
        // This fixes the wall collision bug where players get stuck mid-air when dashing
        bool isPlayerDashing = physicsA.isDashing;

        // Resolve static collision (B doesn't move)
        if (colliderB.type == ColliderType.STATIC) {
            if (resolveOnX) {
                // Resolve X-axis collision
                transformA.x += overlapX;

                // Update physics flags
                if (overlapX > 0) {
                    physicsA.isCollidingLeft = true;
                    physicsA.velocityX = fmax(0, physicsA.velocityX);  // Stop leftward motion

                    // Special handling for dash into left wall
                    if (isPlayerDashing && physicsA.dashDirection < 0) {
                        // End dash immediately
                        physicsA.endDash();
                        // Add small vertical velocity to prevent getting stuck
                        physicsA.velocityY = fmin(physicsA.velocityY, 100.0f);
                    }
                } else {
                    physicsA.isCollidingRight = true;
                    physicsA.velocityX = fmin(0, physicsA.velocityX);  // Stop rightward motion

                    // Special handling for dash into right wall
                    if (isPlayerDashing && physicsA.dashDirection > 0) {
                        // End dash immediately
                        physicsA.endDash();
                        // Add small vertical velocity to prevent getting stuck
                        physicsA.velocityY = fmin(physicsA.velocityY, 100.0f);
                    }
                }
            } else {
                // Resolve Y-axis collision
                transformA.y += overlapY;

                // Update physics flags
                if (overlapY > 0) {
                    physicsA.isCollidingTop = true;
                    physicsA.velocityY = fmax(0, physicsA.velocityY);  // Stop upward motion

                    // If hitting ceiling while dashing upward, end dash
                    if (isPlayerDashing && physicsA.velocityY < 0) {
                        physicsA.endDash();
                    }
                } else {
                    // VITAL FIX: Completely reliable landing and jump behavior
                    physicsA.land();  // Mark as grounded and stop downward motion
                    physicsA.isCollidingBottom = true;  // Set bottom collision flag
                    
                    // MUST EXPLICITLY SET isGrounded to ensure jumps work
                    physicsA.isGrounded = true;
                    
                    // This is crucial to make platform jumping work 100% of the time
                    physicsA.velocityY = 0;
                    
                    // If dashing and hitting ground, end dash
                    if (isPlayerDashing) {
                        physicsA.endDash();
                    }
                }
            }
        } 
        // Dynamic vs. dynamic collision with physics response
        else if (physicsB !is null) {
            // Simplified physics response - share the resolution
            if (resolveOnX) {
                float moveA = overlapX * 0.5f;
                float moveB = -overlapX * 0.5f;

                transformA.x += moveA;
                transformB.x += moveB;

                // Transfer momentum
                float tempVelocity = physicsA.velocityX;
                physicsA.velocityX = physicsA.velocityX * 0.5f + physicsB.velocityX * 0.5f;
                physicsB.velocityX = physicsB.velocityX * 0.5f + tempVelocity * 0.5f;
            } else {
                float moveA = overlapY * 0.5f;
                float moveB = -overlapY * 0.5f;

                transformA.y += moveA;
                transformB.y += moveB;

                // Transfer momentum
                float tempVelocity = physicsA.velocityY;
                physicsA.velocityY = physicsA.velocityY * 0.5f + physicsB.velocityY * 0.5f;
                physicsB.velocityY = physicsB.velocityY * 0.5f + tempVelocity * 0.5f;
            }
        }
    }

    /**
     * Calculate X-axis overlap between two transforms
     */
    private float calculateXOverlap(TransformComponent a, TransformComponent b) {
        float aCenterX = a.x + a.width / 2;
        float bCenterX = b.x + b.width / 2;
        float halfWidthA = a.width / 2;
        float halfWidthB = b.width / 2;

        float distanceX = aCenterX - bCenterX;
        float minDistance = halfWidthA + halfWidthB;

        if (abs(distanceX) >= minDistance) return 0;

        return distanceX > 0 ? 
            minDistance - distanceX : -minDistance - distanceX;
    }

    /**
     * Calculate Y-axis overlap between two transforms
     */
    private float calculateYOverlap(TransformComponent a, TransformComponent b) {
        float aCenterY = a.y + a.height / 2;
        float bCenterY = b.y + b.height / 2;
        float halfHeightA = a.height / 2;
        float halfHeightB = b.height / 2;

        float distanceY = aCenterY - bCenterY;
        float minDistance = halfHeightA + halfHeightB;

        if (abs(distanceY) >= minDistance) return 0;

        return distanceY > 0 ? 
            minDistance - distanceY : -minDistance - distanceY;
    }
}