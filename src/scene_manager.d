/**
 * Scene Manager
 * 
 * Manages game scenes and scene transitions.
 */
module scene_manager;

import std.stdio;
import std.typecons;
import std.container.array;
import std.string;
import bindbc.sdl;

/**
 * Scene interface for SDL-based scenes
 */
interface Scene {
    void initialize();
    void handleEvent(SDL_Event event);
    void update();
    void render();
    void cleanup();
}

/**
 * Scene transition types
 */
enum TransitionType {
    NONE,
    FADE,
    SLIDE
}

/**
 * Scene transition data
 */
struct Transition {
    TransitionType type = TransitionType.NONE;
    float duration = 1.0f;
    float progress = 0.0f;
    Scene from;
    Scene to;
}

/**
 * SceneManager class handles scene transitions and updates
 */
class SceneManager {
    private Scene[string] scenes;
    private Scene activeScene;
    private Transition currentTransition;
    private SDL_Renderer* renderer;
    
    /**
     * Constructor
     */
    this(SDL_Renderer* renderer) {
        this.renderer = renderer;
    }
    
    /**
     * Add a scene to the manager
     */
    void addScene(string name, Scene scene) {
        scenes[name] = scene;
    }
    
    /**
     * Get a scene by name
     */
    Scene getScene(string name) {
        if (name in scenes) {
            return scenes[name];
        }
        return null;
    }
    
    /**
     * Set the active scene
     */
    void setActiveScene(string name) {
        if (name in scenes) {
            if (activeScene !is null) {
                activeScene.cleanup();
            }
            
            activeScene = scenes[name];
        }
    }
    
    /**
     * Initialize the active scene
     */
    void initializeActiveScene() {
        if (activeScene !is null) {
            activeScene.initialize();
        }
    }
    
    /**
     * Start a transition between scenes
     */
    void transition(string to, TransitionType type = TransitionType.FADE, float duration = 1.0f) {
        if (to in scenes) {
            currentTransition.type = type;
            currentTransition.duration = duration;
            currentTransition.progress = 0.0f;
            currentTransition.from = activeScene;
            currentTransition.to = scenes[to];
            
            // Initialize the target scene but don't activate yet
            currentTransition.to.initialize();
        }
    }
    
    /**
     * Handle SDL events
     */
    void handleEvent(SDL_Event event) {
        if (activeScene !is null) {
            activeScene.handleEvent(event);
        }
    }
    
    /**
     * Update the active scene and handle transitions
     */
    bool update(float deltaTime = 1.0f/60.0f) {
        if (currentTransition.type != TransitionType.NONE) {
            // Update transition progress
            currentTransition.progress += deltaTime / currentTransition.duration;
            
            if (currentTransition.progress >= 1.0f) {
                // Transition complete
                if (currentTransition.from !is null) {
                    currentTransition.from.cleanup();
                }
                
                activeScene = currentTransition.to;
                currentTransition.type = TransitionType.NONE;
            }
        }
        
        if (activeScene !is null) {
            activeScene.update();
            return true;
        }
        
        return false;
    }
    
    /**
     * Render the active scene
     */
    void render() {
        if (currentTransition.type != TransitionType.NONE) {
            // Render transition effect
            renderTransition();
        } else if (activeScene !is null) {
            activeScene.render();
        }
    }
    
    /**
     * Render transition effects
     */
    private void renderTransition() {
        final switch (currentTransition.type) {
            case TransitionType.FADE:
                // Render from scene with fading alpha
                if (currentTransition.progress < 0.5f) {
                    if (currentTransition.from !is null) {
                        currentTransition.from.render();
                    }
                    
                    // Fade out overlay
                    ubyte alpha = cast(ubyte)(255 * (currentTransition.progress * 2.0f));
                    SDL_SetRenderDrawColor(renderer, 0, 0, 0, alpha);
                    SDL_Rect fullscreen = {0, 0, 800, 600};  // TODO: Use actual screen dimensions
                    SDL_RenderFillRect(renderer, &fullscreen);
                } else {
                    // Render to scene with fading alpha
                    if (currentTransition.to !is null) {
                        currentTransition.to.render();
                    }
                    
                    // Fade in overlay
                    ubyte alpha = cast(ubyte)(255 * (1.0f - (currentTransition.progress - 0.5f) * 2.0f));
                    SDL_SetRenderDrawColor(renderer, 0, 0, 0, alpha);
                    SDL_Rect fullscreen = {0, 0, 800, 600};  // TODO: Use actual screen dimensions
                    SDL_RenderFillRect(renderer, &fullscreen);
                }
                break;
                
            case TransitionType.SLIDE:
                // Simple slide effect
                if (currentTransition.from !is null) {
                    currentTransition.from.render();
                }
                
                if (currentTransition.to !is null) {
                    // Render to scene with offset
                    // TODO: Implement sliding rendering
                }
                break;
                
            case TransitionType.NONE:
                // Should not reach here due to final switch
                break;
        }
    }
    
    /**
     * Cleanup and exit
     */
    void cleanup() {
        foreach (scene; scenes.values) {
            if (scene !is null) {
                scene.cleanup();
            }
        }
    }
}
