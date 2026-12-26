/**
 * Input System
 * 
 * Handles user input for entities with input components.
 */
module ecs.systems.input_system;

import std.stdio;
import bindbc.sdl;
import bubel_ecs;

import ecs.components.input_component;
import ecs.components.physics_component;
import ecs.components.player_component;

/**
 * Input system processes input events and updates entity states
 */
class InputSystem {
    private bool[int] keyboardState;    // Stores the state of keyboard keys
    private bool[int] previousKeyboardState; // Previous frame's keyboard state
    
    // Track input history for combos
    private int[] inputHistory;
    private float inputHistoryTimer = 0.0f;
    
    /**
     * Constructor
     */
    this() {
        // Initialize input history
        inputHistory.reserve(10);
    }
    
    /**
     * Handle SDL event
     */
    void handleEvent(SDL_Event event) {
        if (event.type == SDL_KEYDOWN) {
            int keyCode = event.key.keysym.scancode;
            keyboardState[keyCode] = true;
            
            // Record significant inputs for combo detection
            switch (keyCode) {
                case SDL_SCANCODE_LEFT:
                case SDL_SCANCODE_RIGHT:
                case SDL_SCANCODE_UP:
                case SDL_SCANCODE_DOWN:
                case SDL_SCANCODE_Z: // Jump
                case SDL_SCANCODE_X: // Attack
                case SDL_SCANCODE_SPACE: // Dash
                    addToInputHistory(keyCode);
                    break;
                default:
                    break;
            }
        } 
        else if (event.type == SDL_KEYUP) {
            keyboardState[event.key.keysym.scancode] = false;
        }
    }
    
    /**
     * Update input state
     */
    void update(InputComponent[Entity] inputs, 
               PhysicsComponent[Entity] physics, 
               PlayerComponent[Entity] players,
               float deltaTime) {
        // Update input history timer
        inputHistoryTimer += deltaTime;
        if (inputHistoryTimer > 1.0f) {
            // Clear old input history after 1 second
            inputHistoryTimer = 0.0f;
            inputHistory.length = 0;
        }
        
        // Process input for each entity with input component
        foreach (entity, input; inputs) {
            // Skip if no physics component
            if (entity !in physics) continue;
            
            auto physicsComp = physics[entity];
            
            // Calculate move direction
            float moveX = 0.0f;
            if (keyboardState.get(SDL_SCANCODE_LEFT, false)) moveX -= 1.0f;
            if (keyboardState.get(SDL_SCANCODE_RIGHT, false)) moveX += 1.0f;
            
            // Apply horizontal movement with respect to wall jump control timer
            if (moveX != 0) {
                // If there is a wall jump control timer active, reduce player's ability to change direction
                if (physicsComp.wallJumpControlTimer > 0) {
                    // During wall jump control period, reduce horizontal control significantly
                    // This creates the "push away" effect from the wall by delaying player control
                    float controlFactor = 0.2f; // Only allow 20% control during wall jump push phase
                    physicsComp.moveX(moveX * controlFactor);
                } else {
                    // Normal movement control
                    physicsComp.moveX(moveX);
                    
                    // CRITICAL ANIMATION FIX: Always set RUNNING state when player is moving horizontally
                    // This ensures player animations always change from idle to running when input is detected
                    if (entity in players) {
                        auto playerComp = players[entity]; // Get player component for this entity
                        
                        // Only update state if we're not in a special state that takes priority
                        if (playerComp.state != PlayerState.JUMPING && 
                            playerComp.state != PlayerState.ATTACKING && 
                            playerComp.state != PlayerState.DASHING && 
                            playerComp.state != PlayerState.WALL_SLIDING && 
                            playerComp.state != PlayerState.WALL_JUMPING) {
                            
                            // Only update to RUNNING if we're currently IDLE or FALLING but now grounded
                            if (playerComp.state == PlayerState.IDLE || 
                                (playerComp.state == PlayerState.FALLING && physicsComp.isGrounded)) {
                                
                                // Force set to RUNNING state
                                playerComp.state = PlayerState.RUNNING; // Direct state change
                                
                                // Extra debugging
                                writeln("[CRITICAL-ANIM-FIX] DIRECTLY SET STATE TO RUNNING, moveX=", moveX,
                                      " previous state=", playerComp.previousState);
                            }
                        }
                    }
                }
            } else if (physicsComp.isGrounded) {
                // FIXED: Set player to IDLE when not moving on ground
                if (entity in players) {
                    auto playerComp = players[entity];
                    if (playerComp.state != PlayerState.JUMPING && 
                        playerComp.state != PlayerState.ATTACKING && 
                        playerComp.state != PlayerState.DASHING &&
                        playerComp.state != PlayerState.HURT) {
                        
                        playerComp.safeSetState(PlayerState.IDLE);
                    }
                }
            }
            
            // Check if this is a player entity
            if (entity in players) {
                auto playerComp = players[entity];
                
                // Handle player-specific controls
                
                // Jump (Z key)
                bool jumpPressed = keyboardState.get(SDL_SCANCODE_Z, false);
                bool jumpJustPressed = jumpPressed && !previousKeyboardState.get(SDL_SCANCODE_Z, false);
                
                // Update jump button state for variable jump height
                physicsComp.setJumpButton(jumpPressed);
                
                // Attack (X key)
                bool attackPressed = keyboardState.get(SDL_SCANCODE_X, false);
                bool attackJustPressed = attackPressed && !previousKeyboardState.get(SDL_SCANCODE_X, false);
                
                // Dash (Space key)
                bool dashPressed = keyboardState.get(SDL_SCANCODE_SPACE, false);
                bool dashJustPressed = dashPressed && !previousKeyboardState.get(SDL_SCANCODE_SPACE, false);
                
                // Process jumping - MILESTONE 3: ENHANCED WALL JUMP
                if (jumpJustPressed) {
                    // VITAL FINAL FIX: Guaranteed platform jumping with wall jumping support
                    // First check for wall jump - this has priority
                    if (physicsComp.isCollidingLeft || physicsComp.isCollidingRight) {
                        // Wall jump - direction away from wall 
                        float wallJumpDirection = physicsComp.isCollidingLeft ? 1.0f : -1.0f;
                        
                        // Add a slight bonus to wall jump if the player is pressing away from wall
                        float inputDirection = physicsComp.isCollidingLeft ? 
                            (keyboardState.get(SDL_SCANCODE_RIGHT, false) ? 1.0f : 0.0f) : 
                            (keyboardState.get(SDL_SCANCODE_LEFT, false) ? 1.0f : 0.0f);
                            
                        // MILESTONE 3: COMPLETE ENHANCEMENT with significantly better wall jump mechanics
                        // This creates the push-away effect requested in the requirements
                        if (inputDirection > 0) {
                            // Strongly boosted wall jump when pushing away from wall (feels more responsive)
                            // This implements the push-away effect specifically requested
                            float oldForceX = physicsComp.wallJumpForceX;
                            float oldForceY = physicsComp.wallJumpForceY;
                            
                            // Significantly increased horizontal boost
                            physicsComp.wallJumpForceX *= 1.3f;
                            
                            // Slightly increased vertical boost 
                            physicsComp.wallJumpForceY *= 1.1f;
                            
                            // Longer control delay for more pronounced push-away effect
                            float oldDelay = physicsComp.wallJumpControlDelay;
                            physicsComp.wallJumpControlDelay *= 1.2f;
                            
                            // Apply the enhanced wall jump
                            physicsComp.wallJump(wallJumpDirection);
                            
                            // Reset to normal values for next jump
                            physicsComp.wallJumpForceX = oldForceX;
                            physicsComp.wallJumpForceY = oldForceY;
                            physicsComp.wallJumpControlDelay = oldDelay;
                            
                            writeln("Player performed GREATLY ENHANCED wall jump with direction: ", wallJumpDirection);
                        } else {
                            // Normal wall jump but still with good feel
                            physicsComp.wallJump(wallJumpDirection);
                            writeln("Player performed standard wall jump with direction: ", wallJumpDirection);
                        }
                        
                        // Use safe state transition for consistent animation and physics
                        playerComp.safeSetState(PlayerState.WALL_JUMPING);
                    }
                    // RADICALLY SIMPLIFIED: Always allow jump when requested
                    else {
                        // Just unconditionally jump when jump button is pressed
                        // This solves most platform detection issues with one simple change
                        physicsComp.jump();
                        playerComp.safeSetState(PlayerState.JUMPING);
                        
                        writeln("[JUMP] Jump executed");
                    }
                }
                
                // Process attack - CRITICAL FIX for animation stability
                if (attackJustPressed) {
                    // First, ensure we're stopping any current momentum for consistent attack behavior
                    // This applies when attacking on any surface (ground OR platform)
                    if (physicsComp.isGrounded || physicsComp.isCollidingBottom) {
                        physicsComp.stopMovement();
                    }
                    
                    // CRITICAL FIX: Update player orientation BEFORE attack
                    // This ensures attack animations face the correct direction
                    if (moveX != 0) {
                        playerComp.isFacingRight = moveX > 0;
                    }
                    
                    // Start attack with improved animation state handling
                    playerComp.startAttack();
                    
                    // DEBUGGING: Track animation states for debugging attack issues
                    writeln("[INPUT-ATTACK] Attack initiated: State=", playerComp.getStateString(),
                          ", FacingRight=", playerComp.isFacingRight,
                          ", isGrounded=", physicsComp.isGrounded);
                }
                
                // Process dash
                if (dashJustPressed && playerComp.canDash()) {
                    // Determine dash direction from input
                    float dashDirX = moveX;
                    float dashDirY = 0.0f;
                    
                    if (keyboardState.get(SDL_SCANCODE_UP, false)) dashDirY -= 1.0f;
                    if (keyboardState.get(SDL_SCANCODE_DOWN, false)) dashDirY += 1.0f;
                    
                    // If no direction specified, dash forward
                    if (dashDirX == 0.0f && dashDirY == 0.0f) {
                        dashDirX = playerComp.isFacingRight ? 1.0f : -1.0f;
                    }
                    
                    // Execute dash
                    playerComp.startDash();
                    physicsComp.dash(dashDirX, dashDirY);
                    writeln("Player dashed with direction: (", dashDirX, ", ", dashDirY, ")");
                }
                
                // CRITICAL FIX: Update player facing direction based on movement
                // This ensures consistent animation orientation across all states
                if (moveX != 0) {
                    // Only update facing direction when not attacking
                    // This prevents attack animation from getting interrupted or flipped mid-animation
                    if (playerComp.state != PlayerState.ATTACKING) {
                        playerComp.isFacingRight = moveX > 0;
                        
                        // Extra debug info
                        writeln("[INPUT] Player facing direction updated: ", 
                              playerComp.isFacingRight ? "RIGHT" : "LEFT");
                    }
                }
            }
        }
        
        // Update previous keyboard state
        previousKeyboardState = keyboardState.dup;
    }
    
    /**
     * Add input to history for combo detection
     */
    private void addToInputHistory(int keyCode) {
        inputHistory ~= keyCode;
        inputHistoryTimer = 0.0f;
        
        // Limit history size
        if (inputHistory.length > 10) {
            // Remove oldest input
            for (size_t i = 0; i < inputHistory.length - 1; i++) {
                inputHistory[i] = inputHistory[i + 1];
            }
            inputHistory.length = 10;
        }
        
        // Debug: print current input history
        debug {
            import std.conv : to;
            string historyStr = "Input History: ";
            foreach (input; inputHistory) {
                historyStr ~= to!string(input) ~ " ";
            }
            writeln(historyStr);
        }
    }
    
    /**
     * Check for input combo pattern
     */
    private bool checkCombo(int[] pattern) {
        // Ensure history is at least as long as the pattern
        if (inputHistory.length < pattern.length) return false;
        
        // Check if the end of the history matches the pattern
        for (size_t i = 0; i < pattern.length; i++) {
            size_t historyIndex = inputHistory.length - pattern.length + i;
            if (inputHistory[historyIndex] != pattern[i]) return false;
        }
        
        return true;
    }
}
