extends Node

const PATH = "user://vts.cfg"
const TYPES = ["Go Here","Enemy","Loot","Medkit","Cover","Danger"]
const DEFAULTS = {
	"ping":"Q","clear":"X","toggle_map":"M","zoom_in":"PageUp","zoom_out":"PageDown",
	"scale":1.0,"opacity":0.94,"duration":18.0,"volume":0.28,
	"labels":true,"arrows":true,"panel":true,"pings":true,"wheel":true,
	"minimap":true,"rotate":true,"north":true,"radius":110.0,
	"outlines":false,"through_walls":false,"share_outline":false,"confirm_private":"F8",
	"colors":["65e8bc","ffc765","8bcaff","fc94be","c6a2ff","f69769"]
}
var cfg = DEFAULTS.duplicate(true)
var api
var hud = Node2D.new()
var sound = AudioStreamPlayer.new()
var data
var private_session = false
var area = ""
var scene_id = 0
var me = 0
var body: Node3D
var cam: Camera3D
var members = {}
var marks = {}
var states = {}
var limits = {}
var shells = {}
var colors = {}
var heartbeat = 0
var refresh = 0
var pressed = -1
var pending = -1
var cursor = Vector2.ZERO
var wheel = false
var target = false
var queued = -1
var font = ThemeDB.fallback_font

func _ready():
	var path = "res://mods/RTVCoopAlpha/Framework/CoopAPI.gd"
	if not ResourceLoader.exists(path):
		set_process(false)
		set_physics_process(false)
		return
	api = load(path)
	data = load("res://Resources/GameData.tres")
	_setup()

func _setup():
	var ini = ConfigFile.new()
	var missing = ini.load(PATH) == ERR_FILE_NOT_FOUND
	for k in cfg:
		var v = ini.get_value("vts",k,cfg[k])
		if typeof(v) == typeof(cfg[k]) or (cfg[k] is float and v is int):
			cfg[k] = v
		ini.set_value("vts",k,cfg[k])
	if missing:
		ini.save(PATH)
	if cfg.colors.size() < 4:
		cfg.colors = DEFAULTS.colors
	cfg.radius = clampf(cfg.radius,25,500)
	var layer = CanvasLayer.new()
	layer.layer = 45
	add_child(layer)
	layer.add_child(hud)
	hud.draw.connect(_paint)
	multiplayer.peer_disconnected.connect(_forget_peer)
	hud.modulate.a = clampf(cfg.opacity,0.1,1)
	add_child(sound)
	var wav = AudioStreamWAV.new()
	var samples = PackedByteArray()
	for i in 2205:
		samples.append(int(83*sin(i*0.25)*sin(PI*i/2205.0)))
	wav.mix_rate = 22050
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.data = samples
	sound.stream = wav
	sound.volume_db = linear_to_db(clampf(cfg.volume,0.001,1))

func _cancel():
	pressed = -1
	pending = -1
	queued = -1
	target = false
	wheel = false

func _reset():
	private_session = false
	_cancel()
	for id in shells.keys():
		_strip(id)
	marks.clear()
	states.clear()
	limits.clear()
	colors.clear()
	members.clear()
	area = ""
	scene_id = 0
	heartbeat = 0
	refresh = 0
	me = 0
	hud.hide()

func _process(_dt):
	var map = api.get_map() if api.is_active() and multiplayer.has_multiplayer_peer() else null
	if not is_instance_valid(map) or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		if scene_id:
			_reset()
		return
	var key = str(map.get("mapName"))
	if scene_id != map.get_instance_id() or key != area or me != multiplayer.get_unique_id():
		_reset()
		scene_id = map.get_instance_id()
		area = key
		me = multiplayer.get_unique_id()
	body = api.get_local_controller()
	cam = get_viewport().get_camera_3d()
	if not is_instance_valid(body) or not is_instance_valid(cam) or area in ["","<null>"]:
		for id in shells.keys():
			_strip(id)
		hud.hide()
		_cancel()
		return
	var now = Time.get_ticks_msec()
	if now >= refresh:
		refresh = now + 200
		_roster(now)
	if now >= heartbeat:
		heartbeat = now + 1000
		_send(-2,Vector3.ZERO)
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or get_tree().paused:
		_cancel()
	elif pressed >= 0 and cfg.wheel and now-pressed >= 300:
		wheel = true
	if pending >= 0 and now >= pending:
		queued = 0
		pending = -1
	for id in marks.keys():
		if marks[id].end <= now:
			marks.erase(id)
	hud.show()
	hud.scale = Vector2.ONE * clampf(cfg.scale,0.6,1.8) * minf(get_viewport().get_visible_rect().size.x/1920.0,get_viewport().get_visible_rect().size.y/1080.0)
	hud.queue_redraw()

func _forget_peer(id):
	_strip(id)
	for table in [colors,states,marks,limits,members]:
		table.erase(id)

func _roster(now):
	var ids = Array(multiplayer.get_peers())
	ids.append(me)
	ids.sort()
	for id in colors.keys():
		if not ids.has(id):
			_forget_peer(id)
	members.clear()
	for id in ids:
		if not colors.has(id):
			var slot = 0
			while colors.values().has(slot):
				slot += 1
			colors[id] = slot
		var p = body if id == me else api.get_puppet(id)
		members[id] = str(api.get_peer_name(id)).replace("\n"," ").left(20)
		if states.has(id) and now-states[id].time > 3500:
			states.erase(id)
		if id != me:
			if not is_instance_valid(p) or not p.is_inside_tree() or p.isDead:
				marks.erase(id)
				_strip(id)
			elif cfg.outlines and states.get(id,{}).get("allow",false):
				_outline(id,p,cfg.through_walls and private_session and states[id].private)
			else:
				_strip(id)

func _color(id):
	var slot = colors.get(id,0)
	if slot >= cfg.colors.size():
		return Color.from_hsv(fmod(slot*0.618,1.0),0.55,1)
	return Color.from_string(str(cfg.colors[slot]),Color.WHITE)

func _send(kind,pos):
	var hp = clampi(int(data.health),0,100)
	if multiplayer.is_server():
		_accept(me,kind,pos,hp,cfg.share_outline,private_session)
	else:
		submit.rpc_id(1,area,kind,pos,hp,cfg.share_outline,private_session)

@rpc("any_peer","call_remote","reliable")
func submit(zone:String,kind:int,pos:Vector3,hp:int,allow:bool,private_game:bool):
	if multiplayer.is_server() and zone == area and me != 0:
		_accept(multiplayer.get_remote_sender_id(),kind,pos,hp,allow,private_game)

func _accept(id,kind,pos,hp,allow,private_game):
	if id != me and not multiplayer.get_peers().has(id):
		return
	if kind < -2 or kind >= TYPES.size() or not pos.is_finite() or hp < 0 or hp > 100:
		return
	var p = body if id == me else api.get_puppet(id)
	if not is_instance_valid(p) or not p.is_inside_tree():
		return
	if kind >= 0 and (p.global_position.distance_to(pos)>505 or (id != me and p.isDead)):
		return
	var now = Time.get_ticks_msec()
	var bucket = 0 if kind == -2 else (2 if kind == -1 else 1)
	if not limits.has(id):
		limits[id] = [0,0,0]
	if now < limits[id][bucket]:
		return
	limits[id][bucket] = now + (450 if bucket else 800)
	deliver.rpc(area,id,kind,pos,hp,allow,private_game,colors.get(id,-1))

@rpc("authority","call_local","reliable")
func deliver(zone:String,id:int,kind:int,pos:Vector3,hp:int,allow:bool,private_game:bool,slot:int):
	if me == 0 or area != zone or (id != me and not multiplayer.get_peers().has(id)):
		return
	var now = Time.get_ticks_msec()
	if slot >= 0 and colors.get(id,-1) != slot:
		_strip(id)
		colors[id] = slot
	states[id] = {"hp":hp,"time":now,"allow":allow,"private":private_game}
	if kind == -1:
		marks.erase(id)
	elif cfg.pings and kind >= 0 and kind < TYPES.size() and pos.is_finite():
		marks[id] = {"pos":pos,"kind":kind,"end":now+1000*clampf(cfg.duration,2,120)}
		if cfg.volume > 0:
			sound.play()

func _input(e):
	if get_tree().paused or not hud.visible or not me or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if e is InputEventMouseMotion and wheel:
		cursor = (cursor+e.relative).limit_length(145)
		get_viewport().set_input_as_handled()
		return
	if not e is InputEventKey or e.echo:
		return
	var now = Time.get_ticks_msec()
	var code = e.keycode
	if wheel and e.pressed and code == KEY_ESCAPE:
		_cancel()
	elif e.pressed and code == OS.find_keycode_from_string(cfg.confirm_private):
		private_session = not private_session
		heartbeat = 0
	elif cfg.pings and code == OS.find_keycode_from_string(cfg.ping):
		if e.pressed:
			pressed = now
			cursor = Vector2.ZERO
			if pending >= 0:
				pending = -1
				queued = 5
				pressed = -1
			else:
				target = true
		elif pressed >= 0:
			if wheel:
				queued = _choice()
			else:
				pending = now+230
			pressed = -1
			wheel = false
	elif e.pressed and cfg.pings and code == OS.find_keycode_from_string(cfg.clear):
		_cancel()
		_send(-1,Vector3.ZERO)
	elif e.pressed and code == OS.find_keycode_from_string(cfg.toggle_map):
		cfg.minimap = not cfg.minimap
	elif e.pressed and code == OS.find_keycode_from_string(cfg.zoom_in):
		cfg.radius = maxf(25,cfg.radius/1.3)
	elif e.pressed and code == OS.find_keycode_from_string(cfg.zoom_out):
		cfg.radius = minf(500,cfg.radius*1.3)
	else:
		return
	get_viewport().set_input_as_handled()

var hit = {}
func _physics_process(_dt):
	if not me or not hud.visible or not is_instance_valid(cam) or not is_instance_valid(body):
		return
	if target:
		target = false
		var start = cam.global_position
		var ray = PhysicsRayQueryParameters3D.create(start,start-cam.global_basis.z*500)
		if body is CollisionObject3D:
			ray.exclude = [body.get_rid()]
		hit = cam.get_world_3d().direct_space_state.intersect_ray(ray)
	if queued >= 0:
		if not hit.is_empty():
			_send(queued,hit.position)
		queued = -1

func _choice():
	return -1 if cursor.length()<22 else posmod(roundi((cursor.angle()+PI/2)/TAU*6),6)

func _strip(id):
	if shells.has(id):
		for node in shells[id].nodes:
			if is_instance_valid(node):
				node.queue_free()
		shells.erase(id)

func _outline(id,p,wall):
	var model = p.get_node_or_null("PlayerModel")
	if not model:
		_strip(id)
		return
	if shells.has(id):
		var old = shells[id]
		if old.model == model.get_instance_id() and old.wall == wall and is_instance_valid(old.nodes[0]):
			return
		_strip(id)
	var mat = ShaderMaterial.new()
	var shader = Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never%s;
uniform vec4 tint : source_color;
void vertex(){VERTEX += NORMAL * 0.023;}
void fragment(){ALBEDO=tint.rgb; ALPHA=0.62;}
""" % (", depth_test_disabled" if wall else "")
	mat.shader = shader
	mat.set_shader_parameter("tint",_color(id))
	var nodes = []
	for part in model.find_children("*","MeshInstance3D",true,false):
		if not part.mesh or not part.skin or part.has_meta("vts"):
			continue
		var sk = part.get_node_or_null(part.skeleton)
		if not sk is Skeleton3D:
			continue
		var copy = MeshInstance3D.new()
		copy.set_meta("vts",true)
		copy.mesh = part.mesh
		copy.skin = part.skin
		copy.material_override = mat
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copy.skeleton = sk.get_path()
		part.add_child(copy)
		nodes.append(copy)
	if nodes.size():
		shells[id] = {"model":model.get_instance_id(),"wall":wall,"nodes":nodes}

const INK = Color(0.035,0.065,0.075,0.89)
const GRID = Color(0.6,0.8,0.77,0.32)
const ACCENT = Color(0.68,0.93,0.74)
func _text(at,msg,c=Color.WHITE,sz=17):
	hud.draw_string_outline(font,at,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,4,Color(0,0,0,0.75))
	hud.draw_string(font,at,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func _icon(at,k,c):
	var line = [
		[0,-11,9,9,0,5,-9,9,0,-11],
		[-10,5,0,-6,10,5],
		[-9,-5,0,-10,9,-5,9,6,0,11,-9,6,-9,-5,0,0,9,-5],
		[-3,-10,3,-10,3,-3,10,-3,10,3,3,3,3,10,-3,10,-3,3,-10,3,-10,-3,-3,-3,-3,-10],
		[0,-11,9,-7,7,4,0,11,-7,4,-9,-7,0,-11],
		[0,-11,11,9,-11,9,0,-11]
	][k]
	var points = PackedVector2Array()
	for i in range(0,line.size(),2):
		points.append(at+Vector2(line[i],line[i+1]))
	hud.draw_polyline(points,c,2.4,true)
	if k == 5:
		_text(at+Vector2(-2,6),"!",c,13)

func _tag(world,msg,c,k,size):
	var pt = cam.unproject_position(world)/hud.scale.x
	var center = size/2
	var behind = cam.is_position_behind(world)
	if behind or not Rect2(Vector2(120,48),size-Vector2(240,96)).has_point(pt):
		if not cfg.arrows:
			return
		var d = (pt-center).normalized()
		if behind:
			d = -d
		if d.is_zero_approx():
			d = Vector2.DOWN
		pt = center+d*minf((center.x-144)/maxf(absf(d.x),0.001),(center.y-60)/maxf(absf(d.y),0.001))
		var tip = pt+d*29
		hud.draw_colored_polygon(PackedVector2Array([tip+d*10,tip+d.orthogonal()*7,tip-d.orthogonal()*7]),c)
	var width = font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	var x = clampf(pt.x-width/2,12,size.x-width-12)
	hud.draw_rect(Rect2(x-7,pt.y-37,width+14,24),INK)
	_text(Vector2(x,pt.y-19),msg,c,16)
	if k >= 0:
		hud.draw_circle(pt,15,INK)
		_icon(pt,k,c)
	else:
		hud.draw_circle(pt,5,c)

func _blip(origin,pos,angle,c,k):
	var delta = pos-body.global_position
	var offset = Vector2(delta.x,delta.z).rotated(angle)*110/cfg.radius
	var at = origin+offset.limit_length(108)
	if k < 0:
		hud.draw_circle(at,5,c)
	else:
		_icon(at,k,c)

func _paint():
	if not me or not is_instance_valid(body) or not is_instance_valid(cam):
		return
	var size = get_viewport().get_visible_rect().size/hud.scale.x
	var radar = Vector2(size.x-162,167)
	var heading = Vector2(-cam.global_basis.z.x,-cam.global_basis.z.z).angle()+PI/2
	var turn = -heading if cfg.rotate else 0.0
	if cfg.minimap:
		hud.draw_circle(radar,124,INK)
		for r in [40,80,120]:
			hud.draw_arc(radar,r,0,TAU,72,GRID,1.5,true)
		for axis in [Vector2.UP,Vector2.RIGHT]:
			var v = axis.rotated(turn)*120
			hud.draw_line(radar-v,radar+v,GRID)
		if cfg.north:
			_text(radar+Vector2.UP.rotated(turn)*133+Vector2(-6,5),"N",ACCENT)
		_text(radar+Vector2(-25,157),"%d m"%cfg.radius,ACCENT,15)
		var f = Vector2.UP.rotated(heading+turn)
		hud.draw_colored_polygon(PackedVector2Array([radar+f*10,radar-f*6+f.orthogonal()*6,radar-f*6-f.orthogonal()*6]),Color.WHITE)
	if private_session:
		_text(Vector2(34,31),"PRIVATE SESSION CONFIRMED",ACCENT,14)
	var y = 42
	for id in members:
		var p = body if id == me else api.get_puppet(id)
		var live = is_instance_valid(p) and p.is_inside_tree()
		var c = _color(id)
		var dist = "%d m"%roundi(body.global_position.distance_to(p.global_position)) if live else "--"
		var hp = states.get(id,{}).get("hp",-1)
		var status = "SYNC" if not live or hp < 0 else "ONLINE"
		if id == me and hp == 0:
			status = "0 HP"
		if live and id != me:
			if p.isDead:
				status = "DEAD"
			else:
				if p.isDowned:
					status = "DOWN"
				if cfg.labels:
					_tag(p.global_position+Vector3.UP*(0.85 if p.isDowned else 2.1),members[id]+"   "+dist,c,-1,size)
				if cfg.minimap:
					_blip(radar,p.global_position,turn,c,-1)
		if cfg.panel:
			hud.draw_rect(Rect2(32,y,325,54),INK)
			hud.draw_rect(Rect2(32,y,4,54),c)
			_text(Vector2(48,y+22),members[id],c)
			_text(Vector2(287,y+22),"YOU" if id == me else dist)
			hud.draw_rect(Rect2(48,y+35,192,6),GRID)
			if hp >= 0:
				hud.draw_rect(Rect2(48,y+35,1.92*hp,6),c)
			_text(Vector2(261,y+43),status,c,13)
			y += 58
	for id in marks:
		var m = marks[id]
		var c = _color(id)
		var remaining = ceili(maxf(0,m.end-Time.get_ticks_msec())/1000.0)
		var msg = "%s  /  %s  %d m  ·  %ds"%[members.get(id,"Squad"),TYPES[m.kind],body.global_position.distance_to(m.pos),remaining]
		_tag(m.pos,msg,c,m.kind,size)
		if cfg.minimap:
			_blip(radar,m.pos,turn,c,m.kind)
	if wheel:
		var center = size/2
		var anim = smoothstep(0,130,Time.get_ticks_msec()-pressed-300)
		var selected = _choice()
		hud.draw_circle(center,166,INK)
		hud.draw_arc(center,165,0,TAU,100,GRID,2,true)
		for i in 6:
			var a = i*TAU/6-PI/2
			var active = i == selected
			var c = ACCENT if active else Color.LIGHT_GRAY
			if active:
				var sector = PackedVector2Array([center])
				for j in 25:
					sector.append(center+Vector2.from_angle(a-PI/6+j*PI/72)*164)
				hud.draw_colored_polygon(sector,Color(0.25,0.84,0.62,0.23*anim))
			var boundary = Vector2.from_angle(a-PI/6)
			hud.draw_line(center+boundary*44,center+boundary*165,GRID,1.5,true)
			hud.draw_arc(center,162,a-0.51,a+0.51,22,c,5 if active else 1,true)
			var pt = center+Vector2.from_angle(a)*(87+anim*20)
			_icon(pt-Vector2(0,9),i,c)
			_text(pt+Vector2(-font.get_string_size(TYPES[i],0,-1,17).x/2,21),TYPES[i],c)
		hud.draw_circle(center,44,INK)
		hud.draw_arc(center,44,0,TAU,48,GRID,2,true)
		if selected >= 0:
			_icon(center,selected,ACCENT)
		else:
			_text(center+Vector2(-27,6),"CANCEL",Color.LIGHT_GRAY,14)
		hud.draw_circle(center+cursor,5,ACCENT)
