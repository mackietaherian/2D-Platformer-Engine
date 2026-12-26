/**
 * Position Component
 * 
 * Represents the position, size, and rotation of an entity in 2D space.
 * 
 * Author: Created for the 2D Platformer Engine
 */
module ecs.components.position_component;

import bubel_ecs;

/**
 * PositionComponent stores location and dimension data for an entity
 */
class PositionComponent : Component {
    // Position coordinates
    float x = 0.0f;
    float y = 0.0f;
    
    // Entity dimensions
    float width = 0.0f;
    float height = 0.0f;
    
    // Rotation in degrees
    float rotation = 0.0f;
    
    /**
     * Constructor for PositionComponent
     * 
     * Params:
     *   x = X-coordinate in world space
     *   y = Y-coordinate in world space
     *   width = Width of the entity
     *   height = Height of the entity
     */
    this(float x, float y, float width, float height) {
        this.x = x;
        this.y = y;
        this.width = width;
        this.height = height;
    }
    
    /**
     * Sets a new position for the entity
     * 
     * Params:
     *   x = New X-coordinate
     *   y = New Y-coordinate
     */
    void setPosition(float x, float y) {
        this.x = x;
        this.y = y;
    }
    
    /**
     * Moves the entity by the specified delta amounts
     * 
     * Params:
     *   deltaX = Change in X-position
     *   deltaY = Change in Y-position
     */
    void move(float deltaX, float deltaY) {
        this.x += deltaX;
        this.y += deltaY;
    }
    
    /**
     * Sets the dimensions of the entity
     * 
     * Params:
     *   width = New width
     *   height = New height
     */
    void setDimensions(float width, float height) {
        this.width = width;
        this.height = height;
    }
    
    /**
     * Sets the rotation of the entity in degrees
     * 
     * Params:
     *   rotation = Rotation angle in degrees
     */
    void setRotation(float rotation) {
        this.rotation = rotation;
    }
}
