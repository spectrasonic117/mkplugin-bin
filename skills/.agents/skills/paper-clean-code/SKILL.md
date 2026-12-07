---
name: paper-clean-code
description: Analyzes, generates, and refactors Minecraft Paper (1.21.x and 26.x) Java plugins to ensure scalable, clean code architecture. Use when the user asks to "refactor plugin", "write a clean Minecraft command", "review PaperMC code", "manage YAML configs", or "structure plugin architecture". Do NOT use for client-side modding frameworks.
metadata:
    category: development
    tags: [papermc, java, clean-code, plugins]
---

# PaperMC Clean Code & Architecture

## Instructions

### Step 1: Architecture and Dependency Validation

When generating or reviewing plugin code, verify the foundational stack:

1. Ensure the project utilizes Maven for dependency management.
2. Verify that package structures separate concerns (e.g., `api`, `core`, `commands`, `listeners`, `config`).
3. Check for the inclusion of Lombok to minimize boilerplate code.

### Step 2: Java 21 Clean Code Enforcement

Refactor or generate logic adhering to modern Java 21 paradigms:

1. Replace mutable data classes with `record` structures where state mutation is unnecessary.
2. Utilize pattern matching for `switch` expressions to reduce complex `if-else` chains.
3. Apply Lombok annotations (`@RequiredArgsConstructor`, `@Getter`, `@Builder`) to eliminate manual constructor and getter generation.
4. Keep methods under 20 lines. Extract deeply nested logic (Arrow Anti-Pattern) into private helper methods.

### Step 3: Command & Event Implementation

When handling player inputs and server events:

1. **Commands:** Read `references/commandapi-implementation.md` to construct declarative, scalable commands using the CommandAPI framework instead of standard Bukkit `CommandExecutor`.
2. **Events:** Ensure listeners are registered efficiently. For heavy operations (e.g., database queries or complex inventory syncs), dispatch tasks asynchronously using Paper's `Folia`-compatible scheduling API.
3. Never perform blocking I/O operations on the main server thread.

### Step 4: Configuration & Localization Management

When dealing with plugin messages or settings:

1. Read `references/yaml-localization-standards.md`.
2. Ensure all text output is abstracted into structured, localized YAML configuration files.
3. Validate that YAML parsers cache values in memory during plugin initialization rather than reading from the disk on every execution.

## Examples

### Example 1: Refactoring a Listener

**User says:** "Refactor this PlayerJoinEvent to be cleaner."
**Actions:**

1. Remove heavy initialization from the event method.
2. Inject dependencies using Lombok's `@RequiredArgsConstructor`.
3. Move database or heavy data fetching to an asynchronous Paper scheduler.
   **Result:** A modular listener class utilizing Java 21 records for data passing and async scheduling for performance.

## Troubleshooting

### Common Issues

**Error:** `java.lang.IllegalStateException: Asynchronous AsyncPlayerChatEvent`
**Cause:** Attempting to modify thread-unsafe server state from an asynchronous context.
**Solution:** Schedule a synchronous task using the server's scheduler to apply the state change.
