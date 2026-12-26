/**
 * Render System
 * 
 * Handles rendering of entities using SDL.
 */
module ecs.systems.render_system;

import std.stdio;
import bindbc.sdl;
import bubel_ecs;

import ecs.components.transform_component;
import ecs.components.sprite_component;
import ecs.components.player_component;

/**
 * RenderSystem handles drawing entities to the screen
 */
class RenderSystem {
    // SDL Renderer
    private SDL_Renderer* renderer;

    // Camera position
    private int cameraX = 0;
    private int cameraY = 0;

    // Screen dimensions
    private int screenWidth = 800;
    private int screenHeight = 600;

    /**
     * Constructor
     */
    this(SDL_Renderer* renderer) {
        this.renderer = renderer;
    }

    /**
     * Set camera position
     */
    void setCamera(int x, int y) {
        cameraX = x;
        cameraY = y;
    }

    /**
     * Render all entities
     */
    void render(TransformComponent[Entity] transforms, 
               SpriteComponent[Entity] sprites,
               PlayerComponent[Entity] players) {
        // First set a clear color and clear the screen
        SDL_SetRenderDrawColor(renderer, 0, 0, 0, 255);
        SDL_RenderClear(renderer);

        // IMPROVED BLUE GRADIENT: Using a two-part approach for guaranteed visibility
        // First fill entire screen with a base blue color
        SDL_SetRenderDrawColor(renderer, 80, 130, 200, 255);
        SDL_Rect fullScreenRect;
        fullScreenRect.x = 0;
        fullScreenRect.y = 0;
        fullScreenRect.w = screenWidth;
        fullScreenRect.h = screenHeight;
        SDL_RenderFillRect(renderer, &fullScreenRect);

        // Now draw a simplified gradient with multiple segments on top
        int segments = 12; // More segments for smoother transition
        int segmentHeight = screenHeight / segments;

        for (int i = 0; i < segments; i++) {
            float t = cast(float)i / segments;

            // Enhanced blue gradient with more vibrant colors
            // Interpolate between sky blue (top) and deep blue (bottom)
            ubyte r = cast(ubyte)(135 * (1-t) + 30 * t);  // 135 -> 30 (darker blue)
            ubyte g = cast(ubyte)(206 * (1-t) + 80 * t);  // 206 -> 80
            ubyte b = cast(ubyte)(250 * (1-t) + 170 * t); // 250 -> 170 (deeper blue)

            SDL_Rect rect;
            rect.x = 0;
            rect.y = i * segmentHeight;
            rect.w = screenWidth;
            rect.h = segmentHeight + 1; // +1 to prevent seams

            SDL_SetRenderDrawColor(renderer, r, g, b, 255);
            SDL_RenderFillRect(renderer, &rect);
        }


        // CRITICAL FIX: Pre-render check to guarantee player visibility
        // This ensures all player entities are forced visible before rendering
        foreach (entity, player; players) {
            if (entity in sprites) {
                // Guarantee visibility for all player sprites
                sprites[entity].visible = true;
                sprites[entity].forceInvisible = false;
                
                // Ensure alpha is never fully transparent
                if (sprites[entity].a < 30) sprites[entity].a = 255;
                
                // Debug: First frame log
                static bool firstFrame = true;
                if (firstFrame) {
                    writeln("[RENDER-SYSTEM] Pre-rendering visibility enforced for player entity: ", entity);
                    writeln("[RENDER-SYSTEM] Player state: ", player.getStateString());
                    firstFrame = false;
                }
            }
        }
        
        // Draw all entities
        foreach (entity, transform; transforms) {
            if (entity in sprites) {
                renderEntity(entity, transform, sprites[entity],
                            entity in players ? players[entity] : null);
            }
        }

        // Present the rendered frame
        SDL_RenderPresent(renderer);
    }

    /**
     * Render a single entity
     */
    private void renderEntity(Entity entity, 
                             TransformComponent transform, 
                             SpriteComponent sprite,
                             PlayerComponent player) {
        // Special handling for player entities
        if (player !is null) {
            // CRITICAL FIX: Always ensure player is visible except when explicitly meant to be invisible
            // This prevents the random invisibility bug that occurs during state transitions
            sprite.visible = true;
            sprite.forceInvisible = false;
            
            // Only modify visibility during death or specific states
            if (player.health <= 0 && !player.isAttacking) {
                // Use light transparency instead of complete invisibility during death
                sprite.flashing = true;
                sprite.a = 120;
            } else {
                // Ensure full opacity for all normal states
                sprite.a = 255;
                if (sprite.flashing && player.health > 0 && !player.invulnerable) {
                    // Turn off flashing for normal states
                    sprite.flashing = false;
                }
            }
        }

        // Skip if explicitly set to invisible (should never happen for player now)
        if (sprite.forceInvisible) {
            return;
        }

        // Calculate screen position (with camera offset)
        int screenX = cast(int)(transform.x) - cameraX;
        int screenY = cast(int)(transform.y) - cameraY;

        // Skip if completely outside viewport
        if (screenX + transform.width < 0 || 
            screenY + transform.height < 0 ||
            screenX > 800 || screenY > 600) {
            return;
        }

        // Create SDL rect
        SDL_Rect rect;
        rect.x = screenX;
        rect.y = screenY;
        rect.w = cast(int)transform.width;
        rect.h = cast(int)transform.height;

        // Set color
        SDL_SetRenderDrawColor(renderer, sprite.r, sprite.g, sprite.b, sprite.a);

        // Draw filled rectangle
        SDL_RenderFillRect(renderer, &rect);

        // Draw outline
        SDL_SetRenderDrawColor(renderer, 255, 255, 255, 255);
        SDL_RenderDrawRect(renderer, &rect);

        // Draw additional player visuals if this is a player entity
        // IMPORTANT: Always render attack effects when attacking, regardless of visibility
        if (player !is null) {
            if (player.isAttacking) {
                renderPlayerEffects(transform, player);
            } else if (player.isVisible) {
                renderPlayerEffects(transform, player);
            }
        }
    }

    /**
     * Render additional player effects
     */
    private void renderPlayerEffects(TransformComponent transform, PlayerComponent player) {
        // Draw attack effect if player is attacking
        if (player.isAttacking) {
            renderAttackEffect(transform, player);
        }

        // Draw dash effect if player is dashing
        if (player.isDashing) {
            renderDashEffect(transform, player);
        }
    }

    /**
     * Render attack effect
     */
    private void renderAttackEffect(TransformComponent transform, PlayerComponent player) {
        // Determine attack position based on player facing direction
        int attackX = cast(int)transform.x;
        int attackWidth = cast(int)player.attackRange;
        int attackHeight = cast(int)transform.height;

        if (player.isFacingRight) {
            attackX = cast(int)(transform.x + transform.width);
        } else {
            attackX = cast(int)(transform.x - player.attackRange);
        }

        // Create attack rectangle
        SDL_Rect attackRect;
        attackRect.x = attackX - cameraX;
        attackRect.y = cast(int)transform.y - cameraY;
        attackRect.w = attackWidth;
        attackRect.h = attackHeight;

        // Set semi-transparent red color for attack area
        SDL_SetRenderDrawColor(renderer, 255, 50, 50, 100);
        SDL_RenderFillRect(renderer, &attackRect);

        // Draw attack outline
        SDL_SetRenderDrawColor(renderer, 255, 200, 200, 150);
        SDL_RenderDrawRect(renderer, &attackRect);
    }

    /**
     * Render dash effect
     */
    private void renderDashEffect(TransformComponent transform, PlayerComponent player) {
        // Create a trail of rectangles behind the player
        SDL_SetRenderDrawColor(renderer, 255, 255, 100, 150);

        int numTrails = 5;
        for (int i = 1; i <= numTrails; i++) {
            // Calculate trail position
            int trailOffset = cast(int)(i * 10 * (player.isFacingRight ? -1 : 1));

            SDL_Rect trailRect;
            trailRect.x = cast(int)transform.x + trailOffset - cameraX;
            trailRect.y = cast(int)transform.y - cameraY;
            trailRect.w = cast(int)transform.width;
            trailRect.h = cast(int)transform.height;

            // Fade trail based on distance
            ubyte alpha = cast(ubyte)(150 / (i + 1));
            SDL_SetRenderDrawColor(renderer, 255, 255, 100, alpha);

            // Draw trail
            SDL_RenderFillRect(renderer, &trailRect);
        }
    }

    /**
     * Draw a sky gradient background
     */
    private void drawSkyGradient() {
        // Create a gradient from top (light blue) to bottom (deeper blue)
        SDL_Rect rect;
        rect.w = screenWidth;
        rect.h = 2; // Draw in larger chunks for efficiency

        for (int y = 0; y < screenHeight; y += 2) {
            // Calculate gradient colors - blend from light blue to deeper blue
            float blendFactor = cast(float)y / screenHeight;

            // Light blue (top) to darker blue (bottom)
            ubyte r = cast(ubyte)(135 - 95 * blendFactor);  // 135 -> 40
            ubyte g = cast(ubyte)(206 - 136 * blendFactor); // 206 -> 70
            ubyte b = cast(ubyte)(235 - 85 * blendFactor);  // 235 -> 150

            // Set color for this line
            SDL_SetRenderDrawColor(renderer, r, g, b, 255);

            // Set rect position
            rect.x = 0;
            rect.y = y;

            // Draw filled rectangle
            SDL_RenderFillRect(renderer, &rect);
        }

        // Make sure we reach the bottom of the screen
        if (screenHeight % 2 != 0) {
            rect.y = screenHeight - 1;
            SDL_RenderFillRect(renderer, &rect);
        }
    }
}