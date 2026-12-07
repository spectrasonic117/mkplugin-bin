# YAML Localization and Configuration Standards

When handling localized YAML configuration files for Minecraft Paper plugins (versions 1.21.x and 26.x), the agent must adhere to the following Clean Code practices to ensure scalability and performance.

## 1. Memory Caching over Disk I/O

Never read directly from the disk (e.g., `plugin.getConfig().getString(...)`) during gameplay events, tasks, or commands.

- **The Anti-Pattern:** Accessing the YAML file on every execution creates severe I/O bottlenecks and blocks the main server thread.
- **The Clean Solution:** Parse the YAML file once during the plugin's `onEnable()` phase or when a specific `/reload` command is executed.
- **Implementation:** Map the localized YAML keys to strongly typed Java 21 `record` classes or a dedicated `ConfigurationService` singleton that holds the values in memory.

## 2. Modern Text Formatting (Kyori Adventure API)

Paper 1.21.x natively integrates and prefers the Kyori Adventure API, rendering legacy Bukkit color codes (using the `&` or `§` symbols) obsolete.

- All localized YAML messages must utilize the **MiniMessage** format (e.g., `<gold>Welcome <bold><player></bold>!</gold>`).
- Ensure the Java code parsing these strings uses `MiniMessage.miniMessage().deserialize(String)` to convert the raw strings into Adventure `Component` objects before sending them to a `Player` or `ConsoleCommandSender`.

## 3. Structural Hierarchy for Translations

When structuring translation files, group related messages hierarchically to prevent key collisions, improve readability, and make translating into other languages easier.

### Preferred YAML Structure

```yaml
# messages_en.yml
general:
    prefix: "<dark_gray>[<gold>PluginName</gold>]<reset> "
    no-permission: "<red>You do not have permission to execute this command.</red>"

commands:
    reload:
        success: "<green>Configuration and translations reloaded successfully!</green>"
        failed: "<red>Failed to reload the configuration. Check the console for syntax errors.</red>"
```
