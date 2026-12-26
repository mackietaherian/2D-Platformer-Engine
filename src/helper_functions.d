/**
 * Helper Functions
 * 
 * Various SDL helper functions for rendering.
 */
module helper_functions;

import bindbc.sdl;

/**
 * SDL doesn't have a RenderTranslate function, so we'll create our own
 */
int SDL_RenderTranslate(SDL_Renderer* renderer, int offsetX, int offsetY) {
    // Get the current viewport
    SDL_Rect viewport;
    SDL_RenderGetViewport(renderer, &viewport);
    
    // Apply offset
    viewport.x += offsetX;
    viewport.y += offsetY;
    
    // Set the new viewport
    return SDL_RenderSetViewport(renderer, &viewport);
}
