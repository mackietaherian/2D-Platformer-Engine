/**
 * Animation System
 * 
 * Handles updating animations for entities.
 */
module ecs.systems.animation_system;

import std.stdio;
import bubel_ecs;
import ecs.components.animation_component;
import ecs.components.sprite_component;

/**
 * AnimationSystem updates animations and applies them to sprites
 */
class AnimationSystem {
    /**
     * Update all entity animations
     */
    void update(float deltaTime, 
               AnimationComponent[Entity] animations,
               SpriteComponent[Entity] sprites) {
        // Process each entity with animation component
        foreach (entity, animation; animations) {
            // Update animation
            animation.update(deltaTime);
            
            // Apply current frame to sprite if available
            if (entity in sprites) {
                auto sprite = sprites[entity];
                
                // CRITICAL FIX: Ensure sprite remains visible throughout animation
                // This prevents random invisibility due to animation state transitions
                sprite.visible = true;
                sprite.forceInvisible = false;
                
                auto frame = animation.getCurrentFrame();
                
                if (frame !is null) {
                    // Apply frame color to sprite
                    sprite.r = frame.r;
                    sprite.g = frame.g;
                    sprite.b = frame.b;
                    
                    // VISIBILITY FIX: Ensure alpha is never completely transparent
                    // Only set alpha if it won't make sprite completely invisible
                    if (frame.a > 0) {
                        sprite.a = frame.a;
                    } else {
                        sprite.a = 255; // Use full opacity as fallback
                    }
                    
                    // Debug output on first update
                    static bool firstRun = true;
                    if (firstRun) {
                        writeln("[ANIM-SYSTEM] Applied frame with color: ", 
                                sprite.r, ",", sprite.g, ",", sprite.b, ",", sprite.a);
                        firstRun = false;
                    }
                }
            }
        }
    }
}
