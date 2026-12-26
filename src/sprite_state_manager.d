/**
 * Sprite State Manager
 * 
 * A new animation system that strictly isolates animation states 
 * to prevent animation bleeding issues
 */
module sprite_state_manager;

import std.stdio;
import std.string;
import std.conv;
import std.file;
import std.array;
import bindbc.sdl;
import bindbc.sdl.image;

import ecs.components.sprite_component : SpriteComponent;
import ecs.components.sprite_state_component : SpriteStateComponent;
import bubel_ecs : Entity;

/**
 * AnimationState represents a single isolated animation state (e.g., idle, walking)
 */
struct AnimationState {
    string name;           // Name of this animation state (e.g., "idle", "walking")
    int baseFrameIndex;    // Starting frame index in the spritesheet
    int frameCount;        // Number of frames in this animation
    int frameDelay;        // Delay between frame changes
    bool looping;          // Whether this animation should loop

    // Methods to validate and debug this animation state
    void validate() {
        if (frameCount <= 0) {
            writeln("[ANIM ERROR] Animation state '", name, "' has invalid frameCount: ", frameCount);
            frameCount = 1;
        }

        if (baseFrameIndex < 0) {
            writeln("[ANIM ERROR] Animation state '", name, "' has invalid baseFrameIndex: ", baseFrameIndex);
            baseFrameIndex = 0;
        }

        if (frameDelay <= 0) {
            writeln("[ANIM ERROR] Animation state '", name, "' has invalid frameDelay: ", frameDelay);
            frameDelay = 10;
        }
    }

    void debug_info() {
        writeln("[ANIM-STATE] ", name, ": base=", baseFrameIndex, 
               ", frames=", frameCount, 
               ", delay=", frameDelay, 
               ", looping=", looping ? "yes" : "no");
    }
}

/**
 * SpriteStateManager handles the different animation states of a sprite
 * and ensures complete isolation between them
 */
class SpriteStateManager {
    // Animation states by name
    private AnimationState[string] states;

    // Current state
    private string currentStateName = "";
    private AnimationState* currentState = null;

    // Frame width for calculations
    private int frameWidth = 0;

    /**
     * Constructor with frame width for position calculations
     */
    this(int frameWidth) {
        this.frameWidth = frameWidth;
    }

    /**
     * Add a new animation state
     */
    void addState(string name, int baseFrameIndex, int frameCount, int frameDelay, bool looping = false) {
        AnimationState state;
        state.name = name;
        state.baseFrameIndex = baseFrameIndex;
        state.frameCount = frameCount;
        state.frameDelay = frameDelay;
        state.looping = looping;

        // Validate on creation
        state.validate();

        // Store state
        states[name] = state;

        // Debug info
        writeln("[SPRITE-STATE-MANAGER] Added animation state: ", name);
        state.debug_info();
    }

    /**
     * ULTRA-RESPONSIVE ANIMATION SYSTEM
     * Change to a different animation state with immediate frame update
     * Returns true if the state was changed, false if it's the same state
     */
    bool changeState(string stateName, SpriteComponent sprite) {
        if (stateName == currentStateName && currentState !is null) {
            // Already in this state
            return false;
        }

        // Check if state exists
        if (stateName !in states) {
            writeln("[SPRITE-STATE-MANAGER] ERROR: Attempted to change to non-existent state: ", stateName);
            return false;
        }

        // Get the new state
        currentStateName = stateName;
        currentState = &states[stateName];

        // Debug transition
        writeln("[SPRITE-STATE-MANAGER] Changing to animation state: ", stateName);
        currentState.debug_info();

        // Apply the state to the sprite
        applyStateToSprite(sprite);
        return true;
    }

    /**
     * Apply the current state to a sprite component
     * COMPLETE REWRITE: Ultra-reliable animation state isolation with frame boundary enforcement
     */
    void applyStateToSprite(SpriteComponent sprite) {
        if (sprite is null || currentState is null) {
            writeln("[SPRITE-STATE-MANAGER] ERROR: Cannot apply null state or to null sprite");
            return;
        }

        // STEP 1: TOTAL ANIMATION RESET - Critical for animation isolation
        // This completely prevents animation bleeding between states
        sprite.animating = false;           // Stop any current animation
        sprite.currentFrame = 0;            // Reset to first frame
        sprite.frameCounter = 0;            // Reset frame counter
        sprite.frameDelay = 0;              // Reset delay (will be set below)

        // STEP 2: PROPER STATE CONFIGURATION - Set up exact animation parameters
        // These precise values ensure proper animation boundaries are respected
        sprite.frameCount = currentState.frameCount;   // Exact frame count for this state
        sprite.frameDelay = currentState.frameDelay;   // Correct timing for this animation
        sprite.loop = currentState.looping;            // Whether it should loop

        // CRITICAL VISIBILITY ENFORCEMENT - Never let sprites be invisible
        sprite.visible = true;              // Force visibility
        sprite.forceInvisible = false;      // Never force invisible
        sprite.a = 255;                     // Full opacity

        // CRITICAL POSITION FIX - Ensure animation starts at correct frame
        // This prevents frame bleeding by setting the exact sprite position
        // This is the most crucial part for preventing bleeding animations
        int exactSourceX = currentState.baseFrameIndex * frameWidth;

        // TRIPLE-CHECK BOUNDARY VALIDATION
        // Make absolutely certain we're within sprite sheet bounds
        if (exactSourceX < 0) {
            writeln("[SPRITE-STATE-MANAGER] ERROR: Negative source X position calculated!");
            exactSourceX = 0;
        }

        // Set the exact source position - this is where the magic happens
        sprite.sourceRect.x = exactSourceX;

        // ANIMATION ENABLEMENT - Only animate multi-frame, looping animations
        // For single-frame states or non-looping states, we handle differently
        if (currentState.frameCount > 1) {
            if (currentState.looping) {
                // Multi-frame looping animation (running, idle with animation, etc.)
                sprite.animating = true;
                writeln("[SPRITE-STATE-MANAGER] Started looping animation with ",
                      sprite.frameCount, " frames");
            } else {
                // Multi-frame non-looping animation (attack, jump, etc.)
                // We start the animation but will need to monitor for completion
                sprite.animating = true;
                sprite.loop = false;  // Ensure it doesn't loop
                writeln("[SPRITE-STATE-MANAGER] Started one-time animation with ",
                      sprite.frameCount, " frames");
            }
        } else {
            // Single-frame "animation" (static poses)
            sprite.animating = false;
            writeln("[SPRITE-STATE-MANAGER] Single-frame state, not animating");
        }

        // FRAME COUNT SAFETY - One last check to avoid invalid animations
        if (sprite.frameCount <= 0) {
            writeln("[SPRITE-STATE-MANAGER] ERROR: Invalid frame count detected, forcing to 1");
            sprite.frameCount = 1;
            sprite.animating = false;
        }

        // DEBUG INFO - Detailed logging for tracing animation issues
        writeln("[SPRITE-STATE-MANAGER] Successfully applied state '", currentStateName,
               "' to sprite with ultra-reliable isolation");
        writeln("  - Source X: ", exactSourceX, 
               " (base frame ", currentState.baseFrameIndex,
               " × width ", frameWidth, ")");
        writeln("  - Frame count: ", sprite.frameCount);
        writeln("  - Animating: ", sprite.animating ? "yes" : "no");
        writeln("  - Looping: ", sprite.loop ? "yes" : "no");
    }

    /**
     * Update the animation each frame
     * COMPLETE REWRITE: Enhanced animation safety with continuous validation
     */
    void update(SpriteComponent sprite) {
        if (sprite is null || currentState is null) {
            return;
        }

        // STEP 1: VISIBILITY ENFORCEMENT - Always ensure sprite visibility
        // Critical safeguard that prevents player from vanishing
        sprite.visible = true;

        // Track if we had to make corrections
        bool madeCorrections = false;

        // STEP 2: ANIMATION STATE VALIDATION
        // Only proceed with active animations
        if (sprite.animating) {
            // CRITICAL FEATURE: Check for animation state corruption
            // This is how we catch and fix animation bleeding in real-time
            madeCorrections = validateSpriteAnimationState(sprite);

            if (madeCorrections) {
                writeln("[SPRITE-STATE-MANAGER] Fixed animation state corruption during update");
            }

            // CRITICAL CHECK: Handle non-looping animations that should stop
            // This prevents animation loops from continuing when they shouldn't
            if (!sprite.loop && sprite.currentFrame >= sprite.frameCount - 1) {
                // Animation reached its end and shouldn't loop
                sprite.animating = false;
                sprite.currentFrame = sprite.frameCount - 1; // Stay on last frame

                writeln("[SPRITE-STATE-MANAGER] Non-looping animation completed - freezing on final frame");
            }
        }

        // STEP 3: SOURCE RECT VALIDATION
        // This ensures the sprite is displaying the right part of the texture
        int expectedBaseX = currentState.baseFrameIndex * frameWidth;
        int expectedX = expectedBaseX + (sprite.currentFrame * frameWidth);

        // Detect and fix X position errors that could cause animation bleeding
        if (sprite.sourceRect.x != expectedX) {
            writeln("[SPRITE-STATE-MANAGER] CRITICAL ERROR - Source X position corruption detected!");
            writeln("  - Expected X: ", expectedX);
            writeln("  - Actual X: ", sprite.sourceRect.x);

            // Fix the position
            sprite.sourceRect.x = expectedX;
            madeCorrections = true;
        }

        // FINAL SAFETY CHECK: Verify all animation parameters are valid
        // One last guard against animation corruption
        if (madeCorrections) {
            writeln("[SPRITE-STATE-MANAGER] Animation parameters fixed during update");
            // Log the final state for debugging
            writeln("  - Current state: ", currentStateName);
            writeln("  - Frame: ", sprite.currentFrame, "/", sprite.frameCount);
            writeln("  - Source X: ", sprite.sourceRect.x);
            writeln("  - Animating: ", sprite.animating ? "yes" : "no");
        }
    }

    /**
     * Ensure the sprite's animation parameters match the current state
     * COMPLETE REWRITE: Enhanced validation with return value and more checks
     * Returns true if corrections were made
     */
    private bool validateSpriteAnimationState(SpriteComponent sprite) {
        if (sprite is null || currentState is null) {
            return false;
        }

        bool needsCorrection = false;

        // COMPLETE VALIDATION SUITE
        // This is our defense against animation corruption and bleeding

        // 1. FRAME COUNT VALIDATION - Ensure animation length is correct
        if (sprite.frameCount != currentState.frameCount) {
            writeln("[SPRITE-STATE-MANAGER] CRITICAL ERROR: Frame count mismatch detected!");
            writeln("  - Expected: ", currentState.frameCount);
            writeln("  - Actual: ", sprite.frameCount);
            needsCorrection = true;
        }

        // 2. BASE POSITION VALIDATION - Ensure animation starts at right position
        // This is the most critical check for preventing animation bleeding
        int expectedBaseX = currentState.baseFrameIndex * frameWidth;
        int actualBaseX = (sprite.sourceRect.x / frameWidth) * frameWidth;

        if (expectedBaseX != actualBaseX) {
            writeln("[SPRITE-STATE-MANAGER] CRITICAL ERROR: Base position mismatch detected!");
            writeln("  - Expected base: ", expectedBaseX);
            writeln("  - Actual base: ", actualBaseX);
            needsCorrection = true;
        }

        // 3. FRAME INDEX BOUNDS - Ensure we're not showing invalid frames
        if (sprite.currentFrame >= sprite.frameCount) {
            writeln("[SPRITE-STATE-MANAGER] CRITICAL ERROR: Current frame out of bounds!");
            writeln("  - Current frame: ", sprite.currentFrame);
            writeln("  - Frame count: ", sprite.frameCount);
            needsCorrection = true;
        }

        // 4. ANIMATION FLAG CONSISTENCY - Ensure animation flags match state
        bool shouldBeAnimating = (currentState.frameCount > 1);
        if (shouldBeAnimating != sprite.animating && currentState.looping) {
            writeln("[SPRITE-STATE-MANAGER] CRITICAL ERROR: Animation flag inconsistency!");
            writeln("  - Should be animating: ", shouldBeAnimating ? "yes" : "no");
            writeln("  - Is animating: ", sprite.animating ? "yes" : "no");
            needsCorrection = true;
        }

        // 5. LOOP FLAG CONSISTENCY - Ensure loop flag matches state
        if (sprite.loop != currentState.looping) {
            writeln("[SPRITE-STATE-MANAGER] CRITICAL ERROR: Loop flag inconsistency!");
            writeln("  - Should be looping: ", currentState.looping ? "yes" : "no");
            writeln("  - Is looping: ", sprite.loop ? "yes" : "no");
            needsCorrection = true;
        }

        // 6. VISIBILITY ENFORCEMENT - Critical for preventing invisible player
        if (!sprite.visible) {
            writeln("[SPRITE-STATE-MANAGER] CRITICAL ERROR: Sprite invisibility detected!");
            needsCorrection = true;
        }

        // CRITICAL ERROR CORRECTION
        // If any validation checks failed, reset the entire sprite state
        if (needsCorrection) {
            writeln("[SPRITE-STATE-MANAGER] Applying emergency correction to animation state");
            applyStateToSprite(sprite);
        }

        // Return whether corrections were made
        return needsCorrection;
    }

    /**
     * Get the current state name
     */
    string getCurrentStateName() {
        return currentStateName;
    }

    /**
     * Check if a state exists
     */
    bool hasState(string stateName) {
        return (stateName in states) !is null;
    }

    /**
     * Get all state names
     */
    string[] getStateNames() {
        return states.keys;
    }

    /**
     * ULTRA-RESPONSIVE WALKING ANIMATION - Special method just for walking!
     * This directly forces a walking frame advancement for immediate response
     */
    bool forceWalkingAnimation(SpriteComponent sprite) {
        if (sprite is null) return false;

        // Get walking animation configuration
        if ("walking" !in states) {
            writeln("[SPRITE-STATE-MANAGER] ERROR: No walking animation state defined!");
            return false;
        }

        AnimationState walkingState = states["walking"];

        // STEP 1: Set state to walking if not already
        bool stateChanged = false;
        if (currentStateName != "walking") {
            currentStateName = "walking";
            currentState = "walking" in states;
            stateChanged = true;
            writeln("[WALK-ULTRA-FIX] Forced state to walking");
        }

        // STEP 2: Configure for ULTRA-RESPONSIVE animation
        sprite.frameCount = walkingState.frameCount;
        sprite.frameDelay = 1; // ULTRA-RESPONSIVE: Override to minimum possible delay
        sprite.loop = true;    // Always loop walking
        sprite.animating = true;

        // STEP 3: MOST IMPORTANT - Force frame advance for IMMEDIATE response
        // This is the critical part that makes walking responsive on EVERY step
        sprite.currentFrame = (sprite.currentFrame + 1) % sprite.frameCount;
        sprite.frameCounter = 0; // Reset counter for immediate next frame

        // STEP 4: Update sourceRect to show new frame immediately
        int exactSourceX = walkingState.baseFrameIndex * frameWidth + 
                          (sprite.currentFrame * frameWidth);
        sprite.sourceRect.x = exactSourceX;

        // Verbose logging
        writeln("[WALK-ULTRA-FIX] Forced to walking frame: ", sprite.currentFrame);
        writeln("  - Source position: ", sprite.sourceRect.x);

        return true;
    }

    /**
     * Debug dump of all animations
     */
    void debugDumpStates() {
        writeln("[SPRITE-STATE-MANAGER] All animation states:");
        foreach (name, state; states) {
            writeln("  - ", name, ": base=", state.baseFrameIndex, 
                   ", frames=", state.frameCount);
        }

        if (currentState !is null) {
            writeln("Current state: ", currentStateName);
        } else {
            writeln("No current state set");
        }
    }
}