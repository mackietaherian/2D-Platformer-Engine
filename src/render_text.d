/**
 * Render Text
 * 
 * Handles simple text rendering for UI and debug.
 */
module render_text;

import std.stdio;
import std.string;
import bindbc.sdl;

/**
 * Simple text rendering class
 */
class RenderText {
    // Character dimensions
    private static immutable int CHAR_WIDTH = 8;
    private static immutable int CHAR_HEIGHT = 14;
    
    // Sprite dimensions in the font texture
    private static immutable int SPRITE_WIDTH = 8;
    private static immutable int SPRITE_HEIGHT = 14;
    
    // Font texture
    private SDL_Texture* fontTexture;
    
    // Character map
    private SDL_Rect[128] charMap;
    
    /**
     * Constructor
     */
    this() {
        // Will initialize in load()
    }
    
    /**
     * Load font texture and initialize character map
     */
    bool load() {
        // For now, we'll just simulate a font by defining character rectangles
        // In a real implementation, you would load a font texture here
        
        // Define character map for a simulated 16x8 font sheet
        // (ASCII characters from 32 to 127)
        for (int i = 0; i < 128; i++) {
            int gridX = i % 16;
            int gridY = i / 16;
            
            charMap[i].x = gridX * SPRITE_WIDTH;
            charMap[i].y = gridY * SPRITE_HEIGHT;
            charMap[i].w = SPRITE_WIDTH;
            charMap[i].h = SPRITE_HEIGHT;
        }
        
        return true;
    }
    
    /**
     * Render text using the current font
     */
    void renderText(SDL_Renderer* renderer, string text, int x, int y, float scale = 1.0f) {
        int cursorX = x;
        int cursorY = y;
        
        int scaledWidth = cast(int)(CHAR_WIDTH * scale);
        int scaledHeight = cast(int)(CHAR_HEIGHT * scale);
        
        // Set draw color for the text
        SDL_SetRenderDrawColor(renderer, 255, 255, 255, 255);
        
        // For each character in the text
        foreach (char c; text) {
            if (c == '\n') {
                // Newline - reset X and increment Y
                cursorX = x;
                cursorY += scaledHeight;
                continue;
            }
            
            // Skip characters outside our map
            if (c < 32 || c > 126) continue;
            
            // Draw the character (simple rectangle for now)
            SDL_Rect destRect;
            destRect.x = cursorX;
            destRect.y = cursorY;
            destRect.w = scaledWidth;
            destRect.h = scaledHeight;
            
            SDL_RenderFillRect(renderer, &destRect);
            
            // Move cursor
            cursorX += scaledWidth;
        }
    }
    
    /**
     * Free resources
     */
    void unload() {
        if (fontTexture !is null) {
            SDL_DestroyTexture(fontTexture);
            fontTexture = null;
        }
    }
}
