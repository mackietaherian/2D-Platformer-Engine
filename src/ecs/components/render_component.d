/**
 * Render Component
 * 
 * Handles rendering information for entities.
 */
module ecs.components.render_component;

import bubel_ecs;
import bindbc.sdl;

/**
 * Render component for visual representation
 */
class RenderComponent : Component {
    // Color
    ubyte r = 255;
    ubyte g = 255;
    ubyte b = 255;
    ubyte a = 255;
    
    // Sprite image (optional)
    SDL_Texture* texture = null;
    
    // Animation
    bool hasAnimation = false;
    int frameWidth = 0;
    int frameHeight = 0;
    int currentFrame = 0;
    int frameCount = 1;
    float frameTime = 0.0f;
    float frameDuration = 0.1f;
    
    // Rendering offsets (to adjust visual position from physics position)
    float offsetX = 0.0f;
    float offsetY = 0.0f;
    
    /**
     * Constructor with color
     */
    this(ubyte r, ubyte g, ubyte b, ubyte a = 255) {
        this.r = r;
        this.g = g;
        this.b = b;
        this.a = a;
    }
    
    /**
     * Constructor with texture
     */
    this(SDL_Texture* texture) {
        this.texture = texture;
    }
    
    /**
     * Set up animation
     */
    void setAnimation(int frameWidth, int frameHeight, int frameCount, float frameDuration) {
        hasAnimation = true;
        this.frameWidth = frameWidth;
        this.frameHeight = frameHeight;
        this.frameCount = frameCount;
        this.frameDuration = frameDuration;
    }
    
    /**
     * Update animation
     */
    void updateAnimation(float deltaTime) {
        if (hasAnimation) {
            frameTime += deltaTime;
            
            if (frameTime >= frameDuration) {
                frameTime -= frameDuration;
                currentFrame = (currentFrame + 1) % frameCount;
            }
        }
    }
    
    /**
     * Get current source rect for animation
     */
    SDL_Rect getSourceRect() {
        if (hasAnimation) {
            return SDL_Rect(
                frameWidth * currentFrame,
                0,
                frameWidth,
                frameHeight
            );
        }
        
        return SDL_Rect(0, 0, 0, 0);
    }
}