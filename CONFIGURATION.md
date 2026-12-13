# Configuration

On first launch with RTVCoop enabled VTS writes %APPDATA%\Road to Vostok\vts.cfg. Exit before editing and back it up. Keep the [vts] section and Godot value types shown in vts.example.cfg. Restart after edits.

- ping, clear, toggle_map, zoom_in and zoom_out accept Godot key names in quotes. Resolve conflicts with game bindings manually.
- scale multiplies the 1920 × 1080 layout by 0.6–1.8. opacity ranges from 0.1 to 1. volume ranges from 0 to 1. duration sets local ping lifetime in seconds from 2 to 120.
- labels, arrows, panel, pings, wheel, minimap, rotate and north accept true or false. Arrows accompany enabled world markers. Disabling pings hides them locally and disables input. Only local health is shown.
- radius sets radar range from 25 to 500 meters. Zoom and toggle keys change the current run only. Points beyond range stay at the rim.
- colors is an ordered array of at least four RGB hex strings. Use matching palettes across PCs. Each client assigns session slots. Reconnecting can change your slot.
- Legacy outline, sharing and F8 settings are ignored in 0.3.0.