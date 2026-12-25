# Skull Slayer client

Decrypted and decompiled client for Skull Slayer RSPS.

This source is public to improve transparency and let the community inspect the
client. The original client files were encrypted, so publishing the source gives
users a way to review the code themselves and look for suspicious behavior or
potential account-data risks before running it.

## Project details

- Engine: Godot 4.7
- Main scene: `main.tscn`
- Project file: `project.godot`
- Server address: `server.txt`

The client connects to the configured server during normal startup. Accounts,
inventory, equipment, rewards, combat results, and movement validation remain
server-authoritative.

## Encryption key

Set the real project key in your private deployment configuration. Do not place
the production key in this public repository.

```text
<REPLACE_WITH_REAL_KEY_IN_PRIVATE_CONFIGURATION>
```

## Building

Open the project in Godot 4.7 and use the Windows Desktop export preset. Keep
the exported PCK and the `packs` directory beside the executable.

