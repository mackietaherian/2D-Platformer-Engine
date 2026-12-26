/**
 * SDL Abstraction
 * 
 * Provides abstraction for SDL functions.
 */
module sdl_abstraction;

import std.stdio;
import bindbc.sdl;
import scene_manager;

/**
 * Scene interface for SDL-based scenes
 */
alias Scene = scene_manager.Scene;

/**
 * SDL utility functions
 */
class SDLUtil {
    /**
     * Create a texture from a surface
     */
    static SDL_Texture* createTextureFromSurface(SDL_Renderer* renderer, SDL_Surface* surface) {
        SDL_Texture* texture = SDL_CreateTextureFromSurface(renderer, surface);
        SDL_FreeSurface(surface);
        return texture;
    }
    
    /**
     * Load a texture from file
     */
    static SDL_Texture* loadTexture(SDL_Renderer* renderer, const(char)* file) {
        SDL_Surface* surface = SDL_LoadBMP(file);
        if (surface is null) {
            writeln("Error loading surface: ", file);
            return null;
        }
        
        SDL_Texture* texture = createTextureFromSurface(renderer, surface);
        if (texture is null) {
            writeln("Error creating texture: ", file);
        }
        
        return texture;
    }
    
    /**
     * Render a texture
     */
    static void renderTexture(SDL_Renderer* renderer, SDL_Texture* texture, 
                              int x, int y, SDL_Rect* clip = null) {
        SDL_Rect destRect;
        destRect.x = x;
        destRect.y = y;
        
        if (clip !is null) {
            destRect.w = clip.w;
            destRect.h = clip.h;
        } else {
            SDL_QueryTexture(texture, null, null, &destRect.w, &destRect.h);
        }
        
        SDL_RenderCopy(renderer, texture, clip, &destRect);
    }
    
    /**
     * Render a texture with scaling
     */
    static void renderTextureEx(SDL_Renderer* renderer, SDL_Texture* texture, 
                                int x, int y, int w, int h, double angle = 0.0,
                                SDL_RendererFlip flip = SDL_FLIP_NONE) {
        SDL_Rect destRect;
        destRect.x = x;
        destRect.y = y;
        destRect.w = w;
        destRect.h = h;
        
        SDL_RenderCopyEx(renderer, texture, null, &destRect, angle, null, flip);
    }
}
