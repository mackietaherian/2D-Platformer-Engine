/**
 * Game Object
 * 
 * Base class for game objects, which wraps an Entity and provides common functionality.
 * 
 * Author: Created for the 2D Platformer Engine
 */
module ecs.game_object;

import std.stdio;
import bubel_ecs;
import ecs.ecs_manager;

/**
 * GameObject class provides a base for game objects that use ECS
 */
class GameObject {
    // Entity ID
    protected bubel_ecs.Entity entityId;
    
    // ECS manager reference
    protected ECSManager ecsManager;
    
    /**
     * Constructor
     */
    this(ECSManager ecsManager) {
        this.ecsManager = ecsManager;
    }
    
    /**
     * Initialize the game object
     */
    void initialize() {
        // Default implementation does nothing
    }
    
    /**
     * Update game object state
     */
    void update(float deltaTime) {
        // Default implementation does nothing
    }
    
    /**
     * Get the entity ID
     */
    bubel_ecs.Entity getEntityId() {
        return entityId;
    }
}
