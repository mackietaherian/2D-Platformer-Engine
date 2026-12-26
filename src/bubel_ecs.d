/**
 * Bubel ECS 
 * 
 * A simple Entity Component System implementation.
 */
module bubel_ecs;

import std.stdio;
import std.algorithm;

/**
 * Entity - a unique identifier
 */
alias Entity = size_t;

/**
 * Component - base class for all components
 */
class Component {
    // Components can override this to handle initialization
    void initialize() {}
}

/**
 * EntityManager - manages entity creation and destruction
 */
class EntityManager {
    private {
        size_t nextEntity = 1;  // Start from 1, 0 reserved for invalid entity
        bool[Entity] activeEntities;
        Component[][Entity] entityComponents;
    }
    
    /**
     * Create a new entity
     */
    Entity createEntity() {
        Entity entity = nextEntity++;
        activeEntities[entity] = true;
        return entity;
    }
    
    /**
     * Destroy an entity
     */
    void destroyEntity(Entity entity) {
        // Remove from active entities
        activeEntities.remove(entity);
        
        // Remove all components
        entityComponents.remove(entity);
    }
    
    /**
     * Check if an entity is valid/active
     */
    bool isValidEntity(Entity entity) {
        auto ptr = entity in activeEntities;
        return ptr !is null && *ptr;
    }
    
    /**
     * Add a component to an entity
     */
    void addComponent(Entity entity, Component component) {
        if (!isValidEntity(entity)) {
            writeln("Error: Cannot add component to invalid entity");
            return;
        }
        
        entityComponents[entity] ~= component;
        component.initialize();
    }
    
    /**
     * Get components for an entity
     */
    Component[] getComponents(Entity entity) {
        if (!isValidEntity(entity)) {
            return [];
        }
        
        return entityComponents.get(entity, []);
    }
    
    /**
     * Get a specific component type for an entity
     */
    T getComponent(T)(Entity entity) if (is(T : Component)) {
        if (!isValidEntity(entity)) {
            return null;
        }
        
        foreach (component; entityComponents.get(entity, [])) {
            if (auto castComponent = cast(T)component) {
                return castComponent;
            }
        }
        
        return null;
    }
    
    /**
     * Check if an entity has a specific component type
     */
    bool hasComponent(T)(Entity entity) if (is(T : Component)) {
        return getComponent!T(entity) !is null;
    }
    
    /**
     * Remove all components of a specific type from an entity
     */
    void removeComponent(T)(Entity entity) if (is(T : Component)) {
        if (!isValidEntity(entity)) {
            return;
        }
        
        entityComponents[entity] = entityComponents[entity].filter!(
            c => cast(T)c is null
        ).array();
    }
}
