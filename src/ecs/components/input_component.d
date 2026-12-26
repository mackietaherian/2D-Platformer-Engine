/**
 * Input Component
 * 
 * Stores input state for an entity.
 */
module ecs.components.input_component;

import bubel_ecs;

/**
 * InputComponent stores input state for an entity
 */
class InputComponent : Component {
    // Directional input (movement)
    bool left = false;
    bool right = false;
    bool up = false;
    bool down = false;
    
    // Actions
    bool jumpPressed = false;   // Z key pressed this frame
    bool jumpHeld = false;      // Z key held down
    bool jumpReleased = false;  // Z key released this frame
    
    bool attackPressed = false; // X key pressed this frame
    bool attackHeld = false;    // X key held down
    bool attackReleased = false; // X key released this frame
    
    bool dashPressed = false;   // Space key pressed this frame
    bool dashHeld = false;      // Space key held down
    bool dashReleased = false;  // Space key released this frame
    
    // Utility buttons
    bool resetPressed = false;  // R key pressed (reset position)
    bool debugPressed = false;  // F1 key pressed (toggle debug info)
    bool quitPressed = false;   // Escape key pressed (quit game)
    
    /**
     * Reset all input state
     */
    void reset() {
        left = false;
        right = false;
        up = false;
        down = false;
        
        jumpPressed = false;
        jumpHeld = false;
        jumpReleased = false;
        
        attackPressed = false;
        attackHeld = false;
        attackReleased = false;
        
        dashPressed = false;
        dashHeld = false;
        dashReleased = false;
        
        resetPressed = false;
        debugPressed = false;
        quitPressed = false;
    }
}
