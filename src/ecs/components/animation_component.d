/**
 * Animation Component
 * 
 * Handles sprite animations for entities.
 */
module ecs.components.animation_component;

import bubel_ecs;

/**
 * Animation frame data
 */
struct AnimationFrame {
    // Visual properties
    ubyte r, g, b, a;
    
    // Duration in seconds
    float duration = 0.1f;
}

/**
 * Animation data structure
 */
struct Animation {
    // Name of the animation
    string name;
    
    // Frames in the animation
    AnimationFrame[] frames;
    
    // Should the animation loop?
    bool loop = true;
    
    // Playback speed multiplier
    float speedMultiplier = 1.0f;
}

/**
 * AnimationComponent handles sprite animations
 */
class AnimationComponent : Component {
    // Available animations
    Animation[string] animations;
    
    // Current animation
    string currentAnimation = "";
    
    // Animation state
    int currentFrame = 0;
    float frameTimer = 0.0f;
    bool isPlaying = false;
    
    /**
     * Add a new animation
     */
    void addAnimation(string name, AnimationFrame[] frames, bool loop = true, float speedMultiplier = 1.0f) {
        Animation animation;
        animation.name = name;
        animation.frames = frames;
        animation.loop = loop;
        animation.speedMultiplier = speedMultiplier;
        
        animations[name] = animation;
    }
    
    /**
     * Play an animation
     */
    void play(string name, bool restart = false) {
        // Skip if already playing this animation and not restarting
        if (name == currentAnimation && isPlaying && !restart) {
            return;
        }
        
        // Check if animation exists
        if (name !in animations) {
            import std.stdio;
            writeln("Error: Animation '", name, "' does not exist");
            return;
        }
        
        // Set current animation
        currentAnimation = name;
        isPlaying = true;
        
        // Reset frame if restarting or switching animations
        if (restart || currentAnimation != name) {
            currentFrame = 0;
            frameTimer = 0.0f;
        }
    }
    
    /**
     * Stop the current animation
     */
    void stop() {
        isPlaying = false;
    }
    
    /**
     * Update the animation
     */
    void update(float deltaTime) {
        // Skip if not playing or no current animation
        if (!isPlaying || currentAnimation == "" || currentAnimation !in animations) {
            return;
        }
        
        // Get current animation
        Animation* animation = &animations[currentAnimation];
        
        // Update frame timer
        frameTimer += deltaTime * animation.speedMultiplier;
        
        // Get current frame duration
        float frameDuration = animation.frames[currentFrame].duration;
        
        // Advance to next frame if timer exceeds duration
        if (frameTimer >= frameDuration) {
            frameTimer -= frameDuration;
            currentFrame++;
            
            // Handle end of animation
            if (currentFrame >= animation.frames.length) {
                if (animation.loop) {
                    // Loop back to start
                    currentFrame = 0;
                } else {
                    // Stop at last frame
                    currentFrame = cast(int)animation.frames.length - 1;
                    isPlaying = false;
                }
            }
        }
    }
    
    /**
     * Get the current frame data
     */
    AnimationFrame* getCurrentFrame() {
        if (currentAnimation == "" || currentAnimation !in animations) {
            return null;
        }
        
        Animation* animation = &animations[currentAnimation];
        
        if (currentFrame >= animation.frames.length) {
            return null;
        }
        
        return &animation.frames[currentFrame];
    }
    
    /**
     * Check if an animation is complete
     */
    bool isComplete() {
        if (currentAnimation == "" || currentAnimation !in animations) {
            return true;
        }
        
        Animation* animation = &animations[currentAnimation];
        
        return !isPlaying && currentFrame == animation.frames.length - 1;
    }
}
