# Configuration

On first launch with RTVCoop enabled VTS writes %APPDATA%\Road to Vostok\vts.cfg. Exit before editing and back it up. Keep the [vts] section and Godot value types shown in vts.example.cfg. Restart after edits.

- ping, clear, toggle_map, zoom_in, zoom_out and confirm_private accept Godot key names in quotes. Resolve conflicts with game bindings manually.
- scale multiplies the 1920 × 1080 layout by 0.6–1.8. opacity ranges from 0.1 to 1. volume ranges from 0 to 1. duration sets local ping lifetime in seconds from 2 to 120.
- labels, arrows, panel, pings, wheel, minimap, rotate and north accept true or false. Arrows accompany enabled world markers. Disabling pings hides them locally and disables input. Health updates continue.
- radius sets radar range from 25 to 500 meters. Zoom and toggle keys change the current run only. Points beyond range stay at the rim.
- colors is an ordered array of at least four RGB hex strings. Use matching palettes across PCs. The host assigns session slots. Reconnecting can change your slot.
- outlines enables viewing consenting players. share_outline grants others permission to render your silhouette. through_walls requests depth-independent rendering. All three default off. For through-wall viewing both viewer and subject must also confirm the current private session with F8. The subject's confirmation plus share_outline permits through-wall display. F8 again revokes confirmation. Allow a few seconds for propagation. Confirmation resets on map change. Only confirm with a trusted private squad. Privacy is self-declared.