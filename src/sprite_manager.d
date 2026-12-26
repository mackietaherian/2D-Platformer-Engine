/**
 * Sprite Manager
 * 
 * Handles loading, caching, and managing sprite textures.
 */
module sprite_manager;

import std.stdio;
import std.string;
import std.conv;
import std.file;
import std.array;
import bindbc.sdl;
import bindbc.sdl.image; // For IMG_* functions

/**
 * SpriteManager handles loading and caching sprite textures
 */
class SpriteManager {
    // The SDL renderer
    private SDL_Renderer* renderer;

    // Texture cache to avoid reloading the same textures
    private SDL_Texture*[string] textureCache;

    /**
     * Constructor
     */
    this(SDL_Renderer* renderer) {
        this.renderer = renderer;
    }

    /**
     * Load a texture from file
     */
    SDL_Texture* loadTexture(string path) {
        // Check if texture is already cached
        if (path in textureCache) {
            return textureCache[path];
        }

        // Load the texture
        SDL_Texture* texture = null;

        // Check if file exists
        if (!exists(path)) {
            writeln("Error: Texture file not found: ", path);
            return null;
        }

        // Load the surface
        SDL_Surface* surface = IMG_Load(toStringz(path));
        if (surface is null) {
            writeln("Error: Failed to load texture surface: ", path);
            writeln("SDL Error: ", fromStringz(SDL_GetError()));
            return null;
        }

        // Create texture from surface
        texture = SDL_CreateTextureFromSurface(renderer, surface);

        // Free the surface
        SDL_FreeSurface(surface);

        if (texture is null) {
            writeln("Error: Failed to create texture from surface: ", path);
            writeln("SDL Error: ", fromStringz(SDL_GetError()));
            return null;
        }

        // Store in cache
        textureCache[path] = texture;

        return texture;
    }

    /**
     * Create a spritesheet from individual frames
     */
    SDL_Texture* createSpriteSheet(string[] framePaths, int frameWidth, int frameHeight, string cacheKey = "") {
        // Return from cache if available
        if (cacheKey.length > 0 && cacheKey in textureCache) {
            return textureCache[cacheKey];
        }

        // Calculate spritesheet size
        int totalWidth = frameWidth * cast(int)framePaths.length;
        int totalHeight = frameHeight;

        // Create a target texture for the spritesheet
        SDL_Texture* sheetTexture = SDL_CreateTexture(
            renderer,
            SDL_PIXELFORMAT_RGBA8888,
            SDL_TEXTUREACCESS_TARGET,
            totalWidth,
            totalHeight
        );

        if (sheetTexture is null) {
            writeln("Error: Failed to create spritesheet texture");
            writeln("SDL Error: ", fromStringz(SDL_GetError()));
            return null;
        }

        // Make the texture blend
        SDL_SetTextureBlendMode(sheetTexture, SDL_BLENDMODE_BLEND);

        // Set the render target to our spritesheet texture
        SDL_SetRenderTarget(renderer, sheetTexture);

        // Clear it with transparent color
        SDL_SetRenderDrawColor(renderer, 0, 0, 0, 0);
        SDL_RenderClear(renderer);

        // Load and copy each frame to the spritesheet
        for (int i = 0; i < framePaths.length; i++) {
            // Load the frame texture
            SDL_Texture* frameTexture = loadTexture(framePaths[i]);

            if (frameTexture is null) {
                writeln("Warning: Failed to load frame: ", framePaths[i]);
                continue;
            }

            // Get the frame dimensions
            int w, h;
            SDL_QueryTexture(frameTexture, null, null, &w, &h);

            // Source rectangle for the frame
            SDL_Rect srcRect;
            srcRect.x = 0;
            srcRect.y = 0;
            srcRect.w = w;
            srcRect.h = h;

            // Destination rectangle on the spritesheet
            SDL_Rect destRect;
            destRect.x = i * frameWidth;
            destRect.y = 0;
            destRect.w = frameWidth;
            destRect.h = frameHeight;

            // Copy the frame to the spritesheet
            SDL_RenderCopy(renderer, frameTexture, &srcRect, &destRect);
        }

        // Reset the render target
        SDL_SetRenderTarget(renderer, null);

        // Add to cache if requested
        if (cacheKey.length > 0) {
            textureCache[cacheKey] = sheetTexture;
        }

        return sheetTexture;
    }

    /**
     * Clear a specific texture from the cache
     */
    void clearCachedTexture(string path) {
        if (path in textureCache) {
            SDL_DestroyTexture(textureCache[path]);
            textureCache.remove(path);
        }
    }

    /**
     * Clear all cached textures
     */
    void clearAllTextures() {
        foreach (key, texture; textureCache) {
            SDL_DestroyTexture(texture);
        }
        textureCache.clear();
    }

    /**
     * Check if a file exists
     */
    bool fileExists(string path) {
        return exists(path);
    }

    /**
     * Destructor - clean up resources
     */
    ~this() {
        clearAllTextures();
    }
}