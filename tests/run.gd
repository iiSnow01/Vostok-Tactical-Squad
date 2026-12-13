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
	if host:
		var deadline = Time.get_ticks_msec()+7000
		while root.multiplayer.get_peers().size()<count-1 and Time.get_ticks_msec()<deadline:
			await process_frame
		var complete = root.multiplayer.get_peers().size()==count-1
		print("Host without VTS, connected ",complete)
		await create_timer(3.0).timeout
		quit(0 if complete else 3)
		return
	var mod = load("res://Main.gd").new()
	mod.name = "VTS"
	root.add_child(mod)
	mod.api = fake
	mod.data = fake
	mod._setup()
	mod.set_process(true)
	mod.set_physics_process(true)
	var timeout = Time.get_ticks_msec()+7000
	while mod.members.size()<count and Time.get_ticks_msec()<timeout:
		await process_frame
	if mod.members.size()!=count:
		print("FAIL state ",mod.members)
		quit(3)
		return
	mod._local_ping(6,Vector3.ZERO)
	mod._local_ping(1,Vector3(600,0,0))
	mod._local_ping(2,Vector3.ZERO)
	mod._local_ping(3,Vector3.ZERO)
	mod.wheel = true
	mod.cursor = Vector2.UP*55
	mod.hud.queue_redraw()
	await create_timer(1.2).timeout
	var ok = mod.marks.size()==1 and mod.marks.has(mod.me) and mod._choice()==0
	for index in 6:
		mod.cursor = Vector2.UP.rotated(index*TAU/6)*90
		ok = ok and mod._choice()==index
	mod.cursor = Vector2.ZERO
	ok = ok and mod._choice()==-1
	for m in mod.marks.values():
		ok = ok and m.kind==2
	print("Local ping only ",ok)
	mod._local_ping(-1,Vector3.ZERO)
	ok = ok and mod.marks.is_empty()
	mod._local_ping(0,Vector3.ZERO)
	ok = ok and mod.marks.has(mod.me)
	fake.mapName = "Test2"
	await process_frame
	await process_frame
	ok = ok and mod.marks.is_empty()
	await create_timer(0.4).timeout
	quit(0 if ok else 4)
