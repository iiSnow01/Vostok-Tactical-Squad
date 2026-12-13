# Tests for 0.3.0

Passed two and four local Godot 4.6.3 processes with a host without VTS and simulated RTVCoop players. Tested roster, wheel selection, local marker placement, clearing and map reset. Logs include a Windows certificate-store warning unrelated to local ENet.

Run test.ps1 -Count 2 and test.ps1 -Count 4 from the root with the Godot Windows console and engine executables in engine/. The runner copies the mod to tests/ and uses port 32519.

Separately ran installed RTVCoop 1.3.5 archive policy and compare functions against a simulated host with Gun Colors 0.4.3 and no VTS. The old archive triggered a refusal. The new archive produced only the Gun Colors warning.

Pending live Steam check: join a friend without VTS, enter the same map, confirm names and radar, place a ping and verify only you see it. Repeat on reconnect and map change.
