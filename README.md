# Skull Slayer client

Decrypted and decompiled client for Skull Slayer RSPS.

This source is public to improve transparency and let the community inspect the
client. The original client files were encrypted, so publishing the source gives
users a way to review the code themselves and look for suspicious behavior or
potential account-data risks before running it.

My findings whilst reviewing all of this is that login details are sent to the server unencrypted, other than that everything else appears to be safe.

## Project details

- Engine: Godot 4.7
- Main scene: `main.tscn`
- Project file: `project.godot`
- Server address: `server.txt`

The client connects to the configured server during normal startup. Accounts,
inventory, equipment, rewards, combat results, and movement validation remain
server-authoritative and are not exploitable.

## Source recovery

Ghidra was used to analyse the compiled client and identify its encryption key, making it possible to recover and inspect the decrypted game resources and reconstructed source code. Decompiled scripts may differ from the original development source.

## Encryption Key

a4cbdbe5f70d4e273d69fa0ee76d3e82e7d07a462365ef538856ae1f3ab1931b
