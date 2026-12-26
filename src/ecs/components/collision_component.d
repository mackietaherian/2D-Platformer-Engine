/**
 * Collision Component
 * 
 * Handles collision information for entities.
 */
module ecs.components.collision_component;

import bubel_ecs;

/**
 * Enum for different collision types
 */
enum CollisionType {
    SOLID,       // Solid object that blocks movement
    PLATFORM,    // Platform that only blocks from above
    TRIGGER,     // Trigger zone that doesn't block movement
    HAZARD       // Hazard that damages the player
}

/**
 * Collision component for physics interactions
 */
class CollisionComponent : Component {
    // Collision type
    CollisionType type = CollisionType.SOLID;
    
    // Collision layer (for filtering)
    int layer = 0;
    
    // Collision flags
    bool isTrigger = false;
    bool isOneWay = false;  // One-way platform
    
    // Offset from physics component (if needed)
    float offsetX = 0.0f;
    float offsetY = 0.0f;
    
    // Custom size (if different from physics component)
    float width = 0.0f;
    float height = 0.0f;
    bool useCustomSize = false;
    
    /**
     * Constructor with collision type
     */
    this(CollisionType type) {
        this.type = type;
        
        // Set flags based on type
        if (type == CollisionType.TRIGGER) {
            isTrigger = true;
        }
        
        if (type == CollisionType.PLATFORM) {
            isOneWay = true;
        }
    }
    
    /**
     * Set custom collision size
     */
    void setCustomSize(float width, float height) {
        this.width = width;
        this.height = height;
        useCustomSize = true;
    }
}