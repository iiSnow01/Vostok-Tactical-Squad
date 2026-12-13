extends SceneTree

class Fake extends Node3D:
	var health = 72
	var isDead = false
	var isDowned = false
	var mapName = "Test"
	func is_active(): return true
	func get_map(): return self
	func get_local_controller(): return self
	func get_puppet(_id): return self
	func get_peer_name(id): return str(id)

func _initialize():
	start.call_deferred()

func start():
	var args = OS.get_cmdline_user_args()
	var host = args[0]=="host"
	var count = int(args[1])
	var peer = ENetMultiplayerPeer.new()
	var err = peer.create_server(32519,4) if host else peer.create_client("127.0.0.1",32519)
	if err:
		quit(2)
		return
	root.multiplayer.multiplayer_peer = peer
	var fake = Fake.new()
	root.add_child(fake)
	var camera = Camera3D.new()
	root.add_child(camera)
	camera.position.z = 5
	var mod = load("res://Main.gd").new()
	mod.name = "VTS"
	root.add_child(mod)
	mod.api = fake
	mod.data = fake
	mod._setup()
	mod.set_process(true)
	mod.set_physics_process(true)
	var timeout = Time.get_ticks_msec()+7000
	while mod.states.size()<count and Time.get_ticks_msec()<timeout:
		await process_frame
	if mod.states.size()!=count:
		print("FAIL state ",mod.states)
		quit(3)
		return
	mod._send(6,Vector3.ZERO)
	mod._send(1,Vector3(600,0,0))
	mod._send(2,Vector3.ZERO)
	mod._send(3,Vector3.ZERO)
	mod.wheel = true
	mod.cursor = Vector2.UP*55
	mod.hud.queue_redraw()
	await create_timer(1.2).timeout
	var ok = mod.marks.size()==count and mod._choice()==0
	for index in 6:
		mod.cursor = Vector2.UP.rotated(index*TAU/6)*90
		ok = ok and mod._choice()==index
	mod.cursor = Vector2.ZERO
	ok = ok and mod._choice()==-1
	for m in mod.marks.values():
		ok = ok and m.kind==2
	for state in mod.states.values():
		ok = ok and state.hp == 72
	print("peers ",mod.states.size()," marks ",mod.marks.size()," ok ",ok)
	if host:
		await create_timer(0.35).timeout
		mod._send(-1,Vector3.ZERO)
	await create_timer(0.85).timeout
	ok = ok and not mod.marks.has(1) and mod.marks.size()==count-1
	fake.mapName = "Test2"
	await process_frame
	await process_frame
	ok = ok and mod.marks.is_empty()
	await create_timer(0.8).timeout
	if host:
		var old_ids = root.multiplayer.get_peers()
		for id in old_ids:
			mod.marks[id] = {"kind":2,"end":Time.get_ticks_msec()+10000,"pos":Vector3.ZERO}
		await create_timer(1.8).timeout
		for id in old_ids:
			ok = ok and not mod.states.has(id) and not mod.marks.has(id) and not mod.colors.has(id)
		print("Disconnect cleanup ",ok)
	else:
		await create_timer(0.65).timeout
		peer.close()
	quit(0 if ok else 4)
