
module ecs.components.sprite_state_component;

import bindbc.sdl;
import ecs.components.sprite_component : SpriteComponent;
import bubel_ecs : Entity;

class SpriteStateComponent {
    SDL_Rect idleRect = {0, 0, 0, 0};
    int frames;
}
