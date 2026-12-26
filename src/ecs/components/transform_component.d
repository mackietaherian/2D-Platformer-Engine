/**
 * Transform Component
 * 
 * Handles position and size for entities.
 */
module ecs.components.transform_component;

import bubel_ecs;

/**
 * TransformComponent stores position and dimensions for an entity
 */
class TransformComponent : Component {
    // Position
    float x = 0.0f;
    float y = 0.0f;
    
    // Dimensions
    float width = 32.0f;
    float height = 64.0f;
    
    // Rotation (in degrees)
    float rotation = 0.0f;
    
    // Scale
    float scaleX = 1.0f;
    float scaleY = 1.0f;
    
    // Z-order for rendering layers
    int zOrder = 0;
    
    /**
     * Default constructor
     */
    this() {
    }
    
    /**
     * Constructor with position
     */
    this(float x, float y) {
        this.x = x;
        this.y = y;
    }
    
    /**
     * Constructor with position and size
     */
    this(float x, float y, float width, float height) {
        this.x = x;
        this.y = y;
        this.width = width;
        this.height = height;
    }
    
    /**
     * Get center X position
     */
    float centerX() {
        return x + width / 2;
    }
    
    /**
     * Get center Y position
     */
    float centerY() {
        return y + height / 2;
    }
    
    /**
     * Set position to center the entity at the given coordinates
     */
    void setCenter(float centerX, float centerY) {
        this.x = centerX - width / 2;
        this.y = centerY - height / 2;
    }
    
    /**
     * Get right edge X position
     */
    float right() {
        return x + width;
    }
    
    /**
     * Get bottom edge Y position
     */
    float bottom() {
        return y + height;
    }
}
