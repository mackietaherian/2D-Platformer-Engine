/**
 * Sprite Component
 * 
 * Handles visual representation of entities.
 */
module ecs.components.sprite_component;

import bubel_ecs;
import bindbc.sdl;
import std.stdio;

/**
 * SpriteComponent stores visual data for an entity
 */
class SpriteComponent : Component {
    // Color (RGBA)
    ubyte r = 255;
    ubyte g = 255; 
    ubyte b = 255;
    ubyte a = 255;
    
    // Visibility
    bool visible = true;
    
    // Flipping
    bool flipX = false;
    bool flipY = false;
    
    // Texture-based sprite properties
    SDL_Texture* texture = null;
    SDL_Rect sourceRect;     // Source rectangle (section of the texture to render)
    bool useTexture = false; // Whether to use texture or color
    
    // Animation properties
    int frameCount = 1;      // Total number of frames in the animation
    int currentFrame = 0;    // Current frame index
    int frameDelay = 10;     // Frames to wait before changing animation frame
    int frameCounter = 0;    // Counter for frame delay
    bool animating = false;  // Whether the animation is playing
    bool loop = true;        // Whether the animation should loop
    
    // Flashing effect (for hit/invulnerability)
    bool flashing = false;
    float flashTimer = 0.0f;
    float flashInterval = 0.1f; // Time between visibility toggles
    bool flashVisible = true;
    
    // Used for temporary invisiblity during death/hurt
    bool forceInvisible = false;
    
    /**
     * Default constructor (white)
     */
    this() {
    }
    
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
     * Set the color of the sprite
     */
    void setColor(ubyte r, ubyte g, ubyte b, ubyte a = 255) {
        this.r = r;
        this.g = g;
        this.b = b;
        this.a = a;
    }
    
    /**
     * Set the texture for this sprite
     */
    void setTexture(SDL_Texture* texture, int sourceX, int sourceY, int sourceWidth, int sourceHeight) {
        this.texture = texture;
        this.sourceRect = SDL_Rect(sourceX, sourceY, sourceWidth, sourceHeight);
        this.useTexture = true;
    }
    
    /**
     * Setup animation parameters
     */
    void setupAnimation(int frameCount, int frameDelay, bool looping = true, bool startAnimating = true) {
        // Validate parameters
        if (frameCount <= 0) {
            writeln("Invalid frameCount ", frameCount, " - defaulting to 1");
            frameCount = 1;
        }
        
        if (frameDelay <= 0) {
            writeln("Invalid frameDelay ", frameDelay, " - defaulting to 5");
            frameDelay = 5;
        }
        
        // Set animation parameters
        this.frameCount = frameCount;
        this.frameDelay = frameDelay;
        this.currentFrame = 0;
        this.frameCounter = 0;
        this.loop = looping;
        this.animating = startAnimating;
        
        // CRITICAL FIX: Ensure animation starts in a good state
        if (startAnimating) {
            // Force sprite to be visible when animation starts
            visible = true;
            forceInvisible = false;
            
            writeln("[ANIM] Setup animation: ", frameCount, " frames, delay=", 
                   frameDelay, ", loop=", looping ? "yes" : "no");
        }
    }
    
    /**
     * 100% Rewritten Animation System - GUARANTEED NO FLICKER
     */
    void updateAnimation() {
        // SAFETY: Never allow sprites to be invisible, no matter what
        visible = true;
        a = 255;
        forceInvisible = false;

        // Don't process frames if not animating
        if (!animating) {
            return;
        }
                
        // Increment frame counter for timing
        frameCounter++;
        
        // Safety checks for corrupt animation data
        if (sourceRect.w <= 0) sourceRect.w = 64;
        if (frameCount <= 0) frameCount = 1;
        
        // Calculate the correct starting X coordinate for this animation
        int baseX = sourceRect.w * (sourceRect.x / sourceRect.w);
        
        // Only advance frames on correct timing
        if (frameCounter >= frameDelay) {
            // Reset counter for next frame
            frameCounter = 0;
                        
            // Handle frame advancing with bounds checking
            if (currentFrame < frameCount - 1) {
                // Go to next frame
                currentFrame++;
            } 
            else if (loop) {
                // Loop back to beginning for looping animations
                currentFrame = 0;
            }
            else {
                // Stop on last frame for non-looping animations
                animating = false;
            }
            
            // Calculate the final position and apply it
            int finalX = baseX + (currentFrame * sourceRect.w);
            
            // Make sure the position is valid
            if (finalX >= 0) {
                sourceRect.x = finalX;
            }
        }
    }
    
    /**
     * Start animation
     */
    void startAnimation() {
        animating = true;
    }
    
    /**
     * Stop animation
     */
    void stopAnimation() {
        animating = false;
    }
    
    /**
     * Reset animation to first frame - Simple implementation
     */
    void resetAnimation() {
        // Reset frame counters
        currentFrame = 0;
        frameCounter = 0;
        
        // Reset to the first frame while preserving which animation we're on
        if (sourceRect.w > 0) {
            // Calculate the base X position (start of current animation in spritesheet)
            int baseX = (sourceRect.x / sourceRect.w) * sourceRect.w;
            sourceRect.x = baseX;
        }
        
        // Ensure visibility
        visible = true;
        a = 255;
    }
    
    /**
     * Set the current frame directly - Simple Implementation
     */
    void setCurrentFrame(int frameIndex) {
        // Validate input
        if (frameIndex < 0) {
            frameIndex = 0;
        }
        
        if (frameIndex >= frameCount && frameCount > 0) {
            frameIndex = frameCount - 1;
        }
        
        // Set frame and update sprite sheet position
        currentFrame = frameIndex;
        
        // Calculate the base position (which animation row we're on)
        int baseX = (sourceRect.x / sourceRect.w) * sourceRect.w;
        
        // Set position to the correct frame within current animation
        sourceRect.x = baseX + (currentFrame * sourceRect.w);
        
        // Ensure visibility
        visible = true;
    }
    
    /**
     * Enable or disable flashing effect (used for hit/invulnerability)
     */
    void setFlashing(bool enable, float interval = 0.1f) {
        flashing = enable;
        flashInterval = interval;
        flashTimer = 0.0f;
        
        // If disabling flashing, ensure sprite is visible
        if (!enable) {
            flashVisible = true;
            visible = true;
        }
    }
    
    /**
     * Original Sprite Update Method - Completely Stable
     */
    void update(float deltaTime) {
        // FORCE visibility - never be invisible under any circumstances
        visible = true;
        
        // Keep transparency values in a reasonable range
        if (forceInvisible) {
            a = 128;  // Semi-transparent but still easily visible 
        } else if (a < 50) {
            a = 255;  // If alpha is too low, reset to fully opaque
        }
        
        // Handle flashing effect with guaranteed visibility
        if (flashing) {
            flashTimer += deltaTime;
            if (flashTimer >= flashInterval) {
                flashTimer = 0.0f;
                flashVisible = !flashVisible;
                
                // IMPORTANT: Never go below 120 alpha for flashing
                this.a = flashVisible ? 255 : 150;
                
                // Always ensure visibility during flashing
                visible = true;
            }
        }
        
        // Update animation frames if we're animating
        if (animating) {
            updateAnimation();
        }

        // Final safety check to guarantee visibility
        visible = true;
    }
    
    /**
     * Clean up resources
     */
    void cleanup() {
        // Note: We don't destroy the texture here as it might be shared
        // Texture management should be handled by a resource manager
        texture = null;
    }
}
