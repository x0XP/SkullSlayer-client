# Skull Slayer client

Recovered and decompiled client project for Skull Slayer. The project is
provided for development, testing, and preservation of the client codebase.

## Project details

- Engine: Godot 4.7
- Main scene: `main.tscn`
- Project file: `project.godot`
- Server address: `server.txt`

The client connects to the configured server during normal startup. Accounts,
inventory, equipment, rewards, combat results, and movement validation remain
server-authoritative.

## Fake encryption key

The following value is intentionally fake and is included only as a placeholder
for documentation and testing:

```text
SKULLSLAYER-FAKE-KEY-DO-NOT-USE-0000-EXAMPLE
```

It is not a real decryption key, credential, signing key, or access token.

## Building

Open the project in Godot 4.7 and use the Windows Desktop export preset. Keep
the exported PCK and the `packs` directory beside the executable.

