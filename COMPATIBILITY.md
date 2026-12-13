# Compatibility and known issues

Inspected the installed RTV.exe product version 0.2.3.1, Godot 4.6.3 log, Metro 3.5.0 loader source and RTVCoopAlpha.vmz 1.3.5. Compared the archive layout with installed and backed-up community mods. No game files changed.

VTS uses Metro [autoload], RTVCoop [rtvcoop] everyone/exact policy, CoopAPI, Map.mapName, GameData.health and Puppet.isDead/isDowned. A CanvasLayer draws the UI. Godot RPCs on the shared multiplayer peer preserve sender identity through host validation. Health and consent are self-reported once per second. VTS requires identical autoload paths across peers. It has no dependency on MCM.

Pending real game validation of Metro loading, Steam transport, HUD layering, input conflicts, local health freshness, camera ray collision masks and skinned outlines. Only skinned meshes with explicit skin resources are outlined. Through-wall shells can look filled. Name tags are independent of outlines and can show behind scenery. Only remote puppet flags distinguish death from downed. SYNC means missing puppet or stale telemetry. No terrain artwork is included. Radar uses relative X/Z positions with world −Z as nominal north. The reference image was unavailable. No visual match or frame budget has been verified.

Private status is confirmed manually because the installed lobby creation code uses friends-only mode. Do not use in public sessions. The host checks distance and rate, but cannot establish that the reported point was actually under a client's reticle. A late joiner receives future pings only.