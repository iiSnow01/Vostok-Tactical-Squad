# Testing

## Executed in isolation

Godot 4.6.3 headless, Windows, two and four separate localhost ENet processes with fake controller, map, health and puppets. Final runs returned zero on all peers. Checks cover four or two health values, invalid type and range rejection, simultaneous valid loot pings, immediate repeat suppression, all six wheel selections, center cancellation, host-only marker removal, map reset and disconnect cleanup. A Windows certificate-store read error appeared in logs. These tests use no TLS. No actual Road to Vostok multiplayer session or GPU rendering was tested.

To reproduce, place the Godot 4.6.3 Windows console and engine executables in engine/ and run test.ps1 -Count 2 then test.ps1 -Count 4 from the root. Use a fresh PowerShell process for each. The runner copies the source into tests, redirects APPDATA there and uses port 32519. Check tests/peer*.log for script errors and require all exit codes zero. The fake API bypasses real mod loading.

## Pending game checks

1. Start with Metro, RTVCoop and VTS only. Host and join with two PCs, then four. Confirm matching names, stable colors, distance at 10 m, and no VTS HUD after leaving. Repeat with a different host.
2. Ping together, try all six sectors, tap twice, cancel at center, hit sky, clear and wait for expiry. Confirm a single sound per accepted ping, sender ownership and no repeated burst. Check ordinary movement and menus.
3. Down, revive, kill and respawn a client. Compare health against the local interface. Disconnect and reconnect while marked. Check removal within one roster refresh after peer removal.
4. Cross maps with a wheel open. Check clean state, renewed telemetry and no previous outlines. Verify default off, one-sided refusal, mutual private confirmation and revocation behind a wall.
5. Test 1280×720, 1920×1080 and ultrawide. Rotate and zoom, verify compass and arrows. Repeat with MCM and other mods one at a time. Check overlays and bindings.
6. Compare 15 minutes idle and moving with VTS disabled and enabled. Record frame times, memory, traffic and RPC errors. Repeat with outlines, simultaneous pings and reconnects. Investigate sustained growth, desync or lost input before release.
