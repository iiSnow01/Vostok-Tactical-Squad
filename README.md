![Vostok Tactical Squad cover art](docs/cover.png)

# Vostok Tactical Squad

Track your squad, check health and share location, danger and loot pings in **Road to Vostok** co-op. The rotating radar shows teammates and markers relative to your position.

**0.2.0 · Experimental** · [Download the VMZ](VostokTacticalSquad.vmz?raw=true) · [Configuration](CONFIGURATION.md) · [Compatibility](COMPATIBILITY.md) · [Test results](TESTING.md)

Two and four local Godot processes passed simulated multiplayer tests. Live gameplay and Steam transport still need verification.

## Install with your squad

1. Close the game. Enable Metro Mod Loader 3.5.0 and RTVCoop Alpha 1.3.5 on every PC.
2. Back up any earlier VTS package outside the mods folder. Place the intact VMZ beside RTVCoopAlpha.vmz in the game's mods folder.
3. Enable the same VTS version in Metro on all PCs. Restart, join a trusted private group and enter the same map.
4. If the panel is missing, check the logs under `%APPDATA%\Road to Vostok\logs`. To uninstall, disable VTS and remove its VMZ.

## Controls

| Input | Action |
| --- | --- |
| Tap Q | Mark a surface up to 500 m away |
| Double tap Q within 230 ms | Flag danger |
| Hold Q for 300 ms | Move toward a sector and release to send |
| Escape or release at center | Cancel the open wheel |
| X | Remove your current marker |
| M | Toggle radar |
| Page Up / Page Down | Zoom in / out |
| F8 | Confirm or revoke private session status for this map |

One ping per person. The countdown shows how long it will remain on your screen. Outlines are off by default. Read the [consent settings](CONFIGURATION.md) before using them. The radar uses positions only, without terrain imagery.

## Visual direction

![Concept for a six-sector ping wheel and rotating radar](docs/wheel.png)

Both images are AI-generated concept art. The interface in the current build may differ.

## Development

Edit [Main.gd](package/mods/VTS/Main.gd) and [mod.txt](package/mod.txt). Run the following from the root in PowerShell after setting up the [Godot test harness](TESTING.md).

~~~powershell
./build.ps1
./test.ps1 -Count 2
./test.ps1 -Count 4
~~~

The builder verifies both archive entries. No game files, third-party mod sources or artwork are bundled in the VMZ. This is an independent community project.
