module config_manager;

import std.stdio;
import std.string;
import std.conv;
import std.file;
import std.path;
import core.stdc.stdlib;

/**
 * ConfigManager - Handles loading and parsing of game configuration
 */
class ConfigManager {
    // Physics settings
    float gravity = 980.0f;
    float friction = 0.85f;
    float airFriction = 0.98f;
    
    // Player settings
    float playerJumpForce = 550.0f;
    float playerJumpHoldTime = 0.18f;
    float playerMaxJumpHoldTime = 0.45f;
    float playerMoveSpeed = 300.0f;
    float playerDashForce = 1200.0f;
    float playerDashDuration = 0.15f;
    float playerDashCooldown = 0.5f;
    float playerWallJumpForceX = 400.0f;
    float playerWallJumpForceY = 400.0f;
    float playerWallJumpControlDelay = 0.15f;
    
    // Enemy settings
    int maxEnemies = 5;
    float enemySpawnInterval = 3.0f;
    float enemyMovementSpeed = 150.0f;
    float enemyJumpForce = 400.0f;
    int enemyAttackDamage = 1;
    float enemyAttackRange = 50.0f;
    float enemyAttackCooldown = 1.5f;
    
    // Game settings
    float difficultyScaling = 1.0f;
    int screenWidth = 800;
    int screenHeight = 600;
    bool fullscreen = false;
    bool debugMode = true;
    
    // Singleton instance
    private static ConfigManager instance;
    
    /**
     * Get singleton instance
     */
    static ConfigManager getInstance() {
        if (instance is null) {
            instance = new ConfigManager();
        }
        return instance;
    }
    
    /**
     * Private constructor for singleton
     */
    private this() {
        loadConfig();
    }
    
    /**
     * Load configuration from file
     */
    void loadConfig() {
        // Try to find the config file in various locations
        string configPath = "config.ini";
        
        if (!exists(configPath)) {
            string parentDir = dirName(thisExePath());
            configPath = buildPath(parentDir, "config.ini");
            
            if (!exists(configPath)) {
                writeln("Warning: Config file not found, using default settings");
                return;
            }
        }
        
        try {
            writeln("Loading config from: ", configPath);
            string[] lines = readText(configPath).splitLines();
            string currentSection = "";
            
            foreach (line; lines) {
                // Skip empty lines and comments
                if (line.strip().length == 0 || line.strip().startsWith("#")) {
                    continue;
                }
                
                // Handle section headers
                if (line.startsWith("[") && line.endsWith("]")) {
                    currentSection = line[1..$-1].strip().toLower();
                    continue;
                }
                
                // Parse key-value pairs
                auto separatorPos = line.indexOf('=');
                if (separatorPos > 0) {
                    string key = line[0..separatorPos].strip().toLower();
                    string value = line[separatorPos+1..$].strip();
                    
                    parseConfigValue(currentSection, key, value);
                }
            }
            
            writeln("Config loaded successfully");
            printConfig();
        } catch (Exception e) {
            writeln("Error loading config: ", e.msg);
        }
    }
    
    /**
     * Parse a configuration value
     */
    private void parseConfigValue(string section, string key, string value) {
        try {
            // Physics settings
            if (section == "physics") {
                if (key == "gravity") gravity = to!float(value);
                else if (key == "friction") friction = to!float(value);
                else if (key == "airfriction") airFriction = to!float(value);
            }
            // Player settings
            else if (section == "player") {
                if (key == "jumpforce") playerJumpForce = to!float(value);
                else if (key == "jumpholdtime") playerJumpHoldTime = to!float(value);
                else if (key == "maxjumpholdtime") playerMaxJumpHoldTime = to!float(value);
                else if (key == "movespeed") playerMoveSpeed = to!float(value);
                else if (key == "dashforce") playerDashForce = to!float(value);
                else if (key == "dashduration") playerDashDuration = to!float(value);
                else if (key == "dashcooldown") playerDashCooldown = to!float(value);
                else if (key == "walljumpforcex") playerWallJumpForceX = to!float(value);
                else if (key == "walljumpforcey") playerWallJumpForceY = to!float(value);
                else if (key == "walljumpcontroldelay") playerWallJumpControlDelay = to!float(value);
            }
            // Enemy settings
            else if (section == "enemy") {
                if (key == "maxenemies") maxEnemies = to!int(value);
                else if (key == "spawninterval") enemySpawnInterval = to!float(value);
                else if (key == "movementspeed") enemyMovementSpeed = to!float(value);
                else if (key == "jumpforce") enemyJumpForce = to!float(value);
                else if (key == "attackdamage") enemyAttackDamage = to!int(value);
                else if (key == "attackrange") enemyAttackRange = to!float(value);
                else if (key == "attackcooldown") enemyAttackCooldown = to!float(value);
            }
            // Game settings
            else if (section == "game") {
                if (key == "difficultyscaling") difficultyScaling = to!float(value);
                else if (key == "screenwidth") screenWidth = to!int(value);
                else if (key == "screenheight") screenHeight = to!int(value);
                else if (key == "fullscreen") fullscreen = to!bool(value);
                else if (key == "debugmode") debugMode = to!bool(value);
            }
        } catch (Exception e) {
            writeln("Error parsing config value [", section, "].", key, "=", value, ": ", e.msg);
        }
    }
    
    /**
     * Print current configuration values
     */
    void printConfig() {
        writeln("== Current Configuration ==");
        writeln("Physics:");
        writeln("  Gravity: ", gravity);
        writeln("  Friction: ", friction);
        writeln("  Air Friction: ", airFriction);
        
        writeln("Player:");
        writeln("  Jump Force: ", playerJumpForce);
        writeln("  Move Speed: ", playerMoveSpeed);
        writeln("  Wall Jump Force X: ", playerWallJumpForceX);
        writeln("  Wall Jump Force Y: ", playerWallJumpForceY);
        
        writeln("Enemy:");
        writeln("  Max Enemies: ", maxEnemies);
        writeln("  Spawn Interval: ", enemySpawnInterval);
        writeln("  Movement Speed: ", enemyMovementSpeed);
        
        writeln("Game:");
        writeln("  Difficulty Scaling: ", difficultyScaling);
        writeln("  Screen Size: ", screenWidth, "x", screenHeight);
        writeln("  Fullscreen: ", fullscreen);
        writeln("  Debug Mode: ", debugMode);
        writeln("==========================");
    }
}