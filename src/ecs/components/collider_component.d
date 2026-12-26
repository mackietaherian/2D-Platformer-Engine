/**
 * Collider Component
 * 
 * Defines collision properties for an entity.
 */
module ecs.components.collider_component;

import bubel_ecs;
import ecs.systems.collision_system : ColliderType;

/**
 * ColliderComponent defines the collision properties of an entity
 */
class ColliderComponent : Component {
    // Collider properties
    bool isActive = true;           // Whether this collider is active
    int layer = 0;                  // Collision layer
    ColliderType type = ColliderType.DYNAMIC;  // Collider type
    
    // Tag for collision groups
    string tag = "default";
    
    // Offset from transform
    float offsetX = 0.0f;
    float offsetY = 0.0f;
    
    // Size override (if 0, use transform size)
    float width = 0.0f;
    float height = 0.0f;
    
    /**
     * Constructor with defaults
     */
    this() {
    }
    
    /**
     * Constructor with type
     */
    this(ColliderType type) {
        this.type = type;
    }
    
    /**
     * Constructor with type and layer
     */
    this(ColliderType type, int layer) {
        this.type = type;
        this.layer = layer;
    }
    
    /**
     * Constructor with type, layer, and tag
     */
    this(ColliderType type, int layer, string tag) {
        this.type = type;
        this.layer = layer;
        this.tag = tag;
    }
    
    /**
     * Constructor with full customization
     */
    this(ColliderType type, int layer, string tag, float offsetX, float offsetY, float width, float height) {
        this.type = type;
        this.layer = layer;
        this.tag = tag;
        this.offsetX = offsetX;
        this.offsetY = offsetY;
        this.width = width;
        this.height = height;
    }
}
