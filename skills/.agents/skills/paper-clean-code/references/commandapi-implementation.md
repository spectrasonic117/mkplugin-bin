# CommandAPI Implementation Standards

When the user requires command generation, strictly follow these CommandAPI design patterns to maintain clean code:

## 1. Declarative Structure

Avoid standard `onCommand` boilerplate. Use the `CommandTree` or `CommandAPICommand` builders.

## 2. Argument Validation

Fail fast. Use built-in CommandAPI argument types (e.g., `PlayerArgument`, `IntegerArgument`) to handle validation automatically before the command logic executes.

## 3. Execution Pattern

Always separate the command definition from the business logic.

- **Definition:** Binds the arguments and sets permissions.
- **Execution:** Calls a service class method to perform the action.

### Code Template

```java
new CommandAPICommand("broadcast")
    .withPermission("plugin.admin.broadcast")
    .withArguments(new GreedyStringArgument("message"))
    .executes((sender, args) -> {
        String message = (String) args.get(0);
        broadcastService.sendLocalizedBroadcast(sender, message);
    })
    .register();
```
