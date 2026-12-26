module ecs.systems.camera_system;

import std.stdio;
import std.algorithm : max, min;
import bindbc.sdl;
import ecs.components.transform_component;
import ecs.components.player_component;
import bubel_ecs;

/**
 * Camera system that follows the player with improved positioning
 */
class CameraSystem {
    public {
        int* cameraX;
        int* cameraY;
        int screenWidth;
        int screenHeight;
        int worldWidth;
        int worldHeight;
    }
    
    // Camera positioning constants
    private int horizontalOffset;      // Horizontal offset from left
    private int verticalTopThreshold;  // When player approaches this distance from top, camera follows
    private int verticalBottomOffset;  // Offset from bottom
    
    // Camera smoothing factors
    private float horizontalSmoothingFactor = 0.1f;
    private float verticalSmoothingFactor = 0.1f;
    
    // Current smoothed camera position (float for smoothing)
    private float smoothCameraX = 0;
    private float smoothCameraY = 0;
    
    /**
     * Constructor for the camera system
     */
    this(int* cameraX, int* cameraY, int screenWidth, int screenHeight, int worldWidth, int worldHeight) {
        this.cameraX = cameraX;
        this.cameraY = cameraY;
        this.screenWidth = screenWidth;
        this.screenHeight = screenHeight;
        this.worldWidth = worldWidth;
        this.worldHeight = worldHeight;
        
        // Set camera position constants
        this.horizontalOffset = screenWidth / 3;     // Position player at 1/3 of screen width
        this.verticalTopThreshold = screenHeight / 3; // Follow when player reaches top third
        this.verticalBottomOffset = screenHeight / 4; // Allow some space at bottom
        
        // Initialize smoothed camera position
        this.smoothCameraX = *cameraX;
        this.smoothCameraY = *cameraY;
    }
    
    /**
     * Updates the camera position to follow the player with improved behavior
     */
    void updateCamera(float playerX, float playerY, float playerVelX) {
        // Calculate ideal camera position (player at horizontal offset)
        float targetCameraX = playerX - horizontalOffset;
        
        // For vertical movement, only follow when player approaches top of screen
        float targetCameraY = *cameraY; // Default: don't move vertically
        
        // Calculate player position relative to camera
        float playerScreenY = playerY - *cameraY;
        
        // Check if player is approaching top of screen
        if (playerScreenY < verticalTopThreshold) {
            // Start following upward
            targetCameraY = playerY - verticalTopThreshold;
        } 
        // Check if player is near bottom (to prevent them from being too low on screen)
        else if (playerScreenY > screenHeight - verticalBottomOffset) {
            // Follow downward
            targetCameraY = playerY - (screenHeight - verticalBottomOffset);
        }
        
        // Apply smoothing to camera movement
        smoothCameraX += (targetCameraX - smoothCameraX) * horizontalSmoothingFactor;
        smoothCameraY += (targetCameraY - smoothCameraY) * verticalSmoothingFactor;
        
        // Apply boundaries
        int newCameraX = cast(int)smoothCameraX;
        int newCameraY = cast(int)smoothCameraY;
        
        // Ensure camera stays within world boundaries
        newCameraX = max(0, min(worldWidth - screenWidth, newCameraX));
        newCameraY = max(0, min(worldHeight - screenHeight, newCameraY));
        
        // Update camera position
        *cameraX = newCameraX;
        *cameraY = newCameraY;
    }
}