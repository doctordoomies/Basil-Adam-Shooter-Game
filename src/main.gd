extends "res://src/match.gd"
const Port:=preload("res://src/port.gd")
const Weapon:=preload("res://src/weapon.gd")
const Operative:=preload("res://src/operative.gd")
const SoundBank:=preload("res://src/sound.gd")
const Interface:=preload("res://src/hud.gd")
const Kit:=preload("res://src/kit.gd")
const TABS:=["SCOREBOARD","MAP","SHOP"]
var port := Port.new()
var camera:=Camera3D.new()
var weapon:=Weapon.new()
var audio:=SoundBank.new()
var layer:=CanvasLayer.new()
var screen:=SubViewport.new()
var hud:=Interface.new()
var device_model:=Node3D.new()
var models:Array[Node3D]=[]
var smoke_nodes:=[]
var trails:=[]
var spark_mat:StandardMaterial3D
var menu:=""
var before_tab:=""
var sensitivity:=0.00225
var time:=0.0
var quality:=1
var has_focus:=true
var gun_light:OmniLight3D
var zoom:=0.0
var cam_pos:=Vector3.ZERO
var cam_rot:=Vector3.ZERO
var cam_initialized:=false
var breath_phase:=0.0
var land_dip:=0.0
var prev_lift:=0.0
var strafe_roll:=0.0
var move_sway:=Vector2.ZERO

func _ready():
	get_window().min_size=Vector2i(960,540)
	add_child(port)
	port.build(arena)
	add_child(camera)
	camera.near=0.044
	camera.far=175
	camera.fov=73
	camera.cull_mask=1
	camera.current=true
	add_child(audio)
	add_child(layer)
	create_foreground()
	hud.g=self
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(resize)
	resize()
	get_window().focus_exited.connect(on_blur)
	get_window().focus_entered.connect(func(): has_focus=true)
	load_settings()
	for i in 10:
		var m:=Operative.new()
		models.append(m)
		add_child(m)
	create_device()
	restart()
	frames(0.02)

func restart():
	new_match()
	for i in models.size():
		if models[i].legs.is_empty(): models[i].dress(units[i])
		else: units[i].model = models[i]
	set_menu("")

func on_round():
	for t in trails: t.node.queue_free()
	trails.clear()
	if is_inside_tree(): set_menu("")

func resize():
	screen.size=Vector2i(get_window().size* (0.75 if quality==0 else 1.0))

func create_foreground():
	screen.transparent_bg=true
	screen.own_world_3d=true
	screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	screen.msaa_3d=Viewport.MSAA_2X
	# The texture fills the logical HUD even when display scaling changes.
	var tex:=TextureRect.new()
	layer.add_child(tex)
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tex.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	add_child(screen)
	tex.texture=screen.get_texture()
	var cam:=Camera3D.new()
	cam.fov=63
	cam.near=0.018
	cam.far=4
	cam.cull_mask=2
	screen.add_child(cam)
	cam.current=true
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.TRANSPARENT
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("cbdaf9")
	env.ambient_light_energy=0.78
	env.sky=port.light.environment.sky
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	cam.environment=env
	screen.add_child(weapon)
	for j in 2:
		var lamp:=DirectionalLight3D.new()
		screen.add_child(lamp)
		lamp.position=Vector3(-1.2,1.7,-0.6) if j==0 else Vector3(0.6,0.15,1)
		lamp.light_color=Color("ffeddb") if j==0 else Color("e2efff")
		lamp.light_energy=1.42 if j==0 else 0.52
		lamp.look_at(Vector3.ZERO)
	gun_light=OmniLight3D.new()
	screen.add_child(gun_light)
	gun_light.position=Vector3(0,0,-1.0)
	gun_light.omni_range=1.4
	gun_light.light_color=Color("ff943d")

func create_device():
	add_child(device_model)
	var k:=Kit.new(device_model)
	k.tube(Vector3(0,0.14,0),0.38,0.28,Color("162637"),Vector3.ZERO,8)
	k.tube(Vector3(0,0.31,0),0.30,0.16,Color("faa32b"),Vector3.ZERO,8)
	k.tube(Vector3(0,0.44,0),0.18,0.33,Color("ff4645"),Vector3.ZERO,10,2)
	for i in 4:
		k.box(Vector3.RIGHT.rotated(Vector3.UP,i*PI/2)*0.295+Vector3.UP*0.307,Vector3(0.111,0.59,0.111),Color("193544"))
	k.flush()
	spark_mat=StandardMaterial3D.new()
	spark_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.albedo_color=Color("ffdc7c")

func sound(id:String,a:Unit=null):
	audio.play(id,a)

func trace(a:Unit,endpoint:Vector3,impact:bool):
	var origin:Vector3
	if a.idx==spectator:
		origin = camera.global_transform*Vector3(0.14*(1.0-ads),-0.106,-0.89)
	else:
		origin = a.model.flash.global_position
	var v:=origin.direction_to(endpoint)
	if v.length()<0.5: return
	var length:=minf(14,origin.distance_to(endpoint))
	var line:=MeshInstance3D.new()
	line.mesh=Kit.mesh(0)
	line.material_override=spark_mat
	line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	line.position=origin+v*length*0.5
	line.basis=Basis.looking_at(v,Vector3.UP if absf(v.y)<0.99 else Vector3.LEFT)
	line.scale=Vector3(0.009,0.009,length)
	trails.append({"node":line,"ttl":0.052})
	if impact and endpoint.distance_to(camera.position)<35:
		var fleck:=MeshInstance3D.new()
		fleck.mesh=Kit.mesh(1)
		fleck.material_override=spark_mat
		fleck.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fleck)
		fleck.position=endpoint-v*0.023
		fleck.scale=Vector3.ONE*0.102
		trails.append({"node":fleck,"ttl":0.094})

func smoke_fx():
	while smoke_nodes.size()>smokes.size():
		smoke_nodes.pop_front().queue_free()
	while smoke_nodes.size()<smokes.size():
		var cloud:=Node3D.new()
		add_child(cloud)
		var k:=Kit.new(cloud)
		k.ell(Vector3.ZERO,Vector3.ONE*6.36,Color("7d949d"))
		for i in 19:
			var p:=Vector3(2.12,sin(i*1.83)*0.8,0).rotated(Vector3.UP,i*TAU/19)
			k.ell(p,Vector3.ONE*2.32,Color("8499a0").lightened(0.028*(i%4)))
		k.flush()
		smoke_nodes.append(cloud)
	for j in smokes.size():
		var s=smokes[j]
		var fx:Node3D=smoke_nodes[j]
		fx.position=Vector3(s.pos.x,1.47,s.pos.y)
		fx.rotation.y=time*0.23
		fx.scale=Vector3.ONE*clampf(minf(s.ttl,8.05-s.ttl)*4.0,0.04,1.0)

func set_menu(tab:String):
	menu=tab
	firing=false
	aiming=false
	using=false
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if tab=="" and phase!=Phase.FINISHED else Input.MOUSE_MODE_VISIBLE
	if hud: hud.hover=-1

func on_blur():
	has_focus=false
	if phase!=Phase.FINISHED and menu!="PAUSE":
		before_tab=menu
		set_menu("PAUSE")

func toggle_pause():
	if menu=="PAUSE":
		set_menu(before_tab if before_tab!="SHOP" or phase==Phase.BUY else "")
	else:
		before_tab=menu
		set_menu("PAUSE")

func toggle_full():
	var w:=get_window()
	w.mode=Window.MODE_WINDOWED if w.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	save_settings()

func graphics(level:int):
	quality=level
	var aa:Viewport.MSAA = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][level]
	get_viewport().msaa_3d=aa
	screen.msaa_3d=aa
	get_viewport().scaling_3d_scale=0.73 if level==0 else 1.0
	port.sun.directional_shadow_max_distance=[32.0,66.0,83.0][level]
	resize()

func save_settings():
	var cfg:=ConfigFile.new()
	cfg.set_value("settings","sense",sensitivity)
	cfg.set_value("settings","volume",audio.volume)
	cfg.set_value("settings","quality",quality)
	cfg.set_value("settings","fullscreen",get_window().mode==Window.MODE_FULLSCREEN)
	cfg.save("user://settings.cfg")

func load_settings():
	var cfg:=ConfigFile.new()
	if cfg.load("user://settings.cfg")==OK:
		sensitivity=clampf(cfg.get_value("settings","sense",sensitivity),0.0005,0.0055)
		audio.volume=clampf(cfg.get_value("settings","volume",0.75),0,1)
		quality=clampi(cfg.get_value("settings","quality",1),0,2)
		if cfg.get_value("settings","fullscreen",false): get_window().mode=Window.MODE_FULLSCREEN
	graphics(quality)

func _input(e:InputEvent):
	if not has_focus or not me: return
	if e is InputEventMouseMotion:
		if menu=="" and me.alive and phase in [Phase.BUY,Phase.LIVE]:
			var d:Vector2=e.screen_relative*sensitivity*lerpf(1.0,0.55,ads)
			yaw=wrapf(yaw-d.x,-PI,PI)
			pitch=clampf(pitch-d.y,-1.47,1.47)
		return
	if e is InputEventMouseButton:
		if menu!="" or phase==Phase.FINISHED:
			if e.pressed: hud.click(e.position,e.button_index)
			return
		if not me.alive and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			cycle_spectator()
			return
		if e.button_index==MOUSE_BUTTON_LEFT:
			firing=e.pressed and phase==Phase.LIVE
		if e.button_index==MOUSE_BUTTON_RIGHT: aiming=e.pressed
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and e.pressed: switch_slot(1-active)
		return
	if not e is InputEventKey or e.echo: return
	var key:Key=e.physical_keycode if e.physical_keycode!=0 else e.keycode
	if key==KEY_TAB and menu!="PAUSE" and phase!=Phase.FINISHED:
		if e.pressed:
			before_tab=menu
			set_menu("SCOREBOARD")
		elif menu=="SCOREBOARD": set_menu(before_tab if before_tab!="SHOP" or phase==Phase.BUY else "")
		return
	if not e.pressed: return
	if key==KEY_F11:
		toggle_full()
		return
	if phase==Phase.FINISHED:
		if key in [KEY_ENTER,KEY_KP_ENTER]: restart()
		elif key==KEY_ESCAPE: get_tree().quit()
		return
	if key==KEY_ESCAPE:
		if menu in TABS: set_menu("")
		else: toggle_pause()
		return
	if menu=="PAUSE": return
	if key==KEY_M:
		set_menu("" if menu=="MAP" else "MAP")
		return
	if key==KEY_B:
		if phase==Phase.BUY: set_menu("" if menu=="SHOP" else "SHOP")
		elif phase==Phase.LIVE: notice("SHOP OPENS NEXT ROUND",1.25)
		return
	if key in [KEY_ENTER,KEY_KP_ENTER] and phase==Phase.BUY:
		deploy()
		return
	if menu!="" or not me.alive: return
	if phase==Phase.BUY and key in [KEY_W,KEY_A,KEY_S,KEY_D]: deploy()
	match key:
		KEY_1: switch_slot(1)
		KEY_2: switch_slot(0)
		KEY_R: reload()
		KEY_G: pass_charge()
		KEY_Q: activate(2)
		KEY_C: activate(3)
		KEY_X: activate(4)
		KEY_SPACE:
			if me.lift<=0 and phase==Phase.LIVE and me.interaction<=0:
				vertical_speed=4.97
				sound("step")

func deploy():
	set_menu("")
	go()

func down(key:Key) -> bool:
	return Input.is_physical_key_pressed(key)

func _physics_process(dt:float):
	if menu=="PAUSE" or not has_focus: return
	if menu=="":
		movement=Vector2(int(down(KEY_D))-int(down(KEY_A)),int(down(KEY_S))-int(down(KEY_W)))
		using=down(KEY_E)
		crouching=down(KEY_CTRL)
		moving_fast=down(KEY_SHIFT)
	else:
		movement=Vector2.ZERO
		using=false
	var previous:=phase
	update_rules(dt)
	if previous!=phase:
		if phase==Phase.FINISHED or (menu=="SHOP" and phase!=Phase.BUY): set_menu("")
	for i in range(trails.size()-1,-1,-1):
		trails[i].ttl-=dt
		if trails[i].ttl<=0:
			trails[i].node.queue_free()
			trails.remove_at(i)

func frames(dt:float):
	var a:=units[spectator]
	var mine:=a==me
	var heading:=yaw if mine else atan2(-a.facing.x,-a.facing.y)
	var tilt:=pitch+recoil_up if mine else -0.033
	# Movement ratios for bob/breathing scale.
	var speed_ratio:=clampf(a.vel.length()/5.0,0.0,1.0)
	var ads_ratio:float=ads if mine else 0.0
	# Landing detection: dip camera on impact.
	if prev_lift>0.05 and a.lift<=0.01:
		land_dip=clampf(prev_lift*1.2,0.0,0.05)
	prev_lift=a.lift
	land_dip=move_toward(land_dip,0.0,dt*0.15)
	# Breathing: two detuned sines, amplified by speed and ADS.
	breath_phase+=dt*(0.3+speed_ratio*0.5)
	var breath_amp:float=lerpf(1.0,1.7,ads_ratio)*lerpf(0.7,1.3,speed_ratio)
	var breath_y:float=(sin(breath_phase*TAU*0.25)*0.003+sin(breath_phase*TAU*0.41)*0.002)*breath_amp
	var breath_x:float=sin(breath_phase*TAU*0.31)*0.0015*breath_amp
	# Head bob: figure-eight tied to footstep cadence.
	var bob_amp:float=speed_ratio*(1.0-ads_ratio*0.7)
	if a.crouch>0.5: bob_amp*=0.35
	var bob_x:float=sin(a.walk_phase)*0.016*bob_amp
	var bob_y:float=-absf(cos(a.walk_phase))*0.020*bob_amp
	# Strafe roll: bank into strafe direction.
	var strafe_input:float=0.0
	if mine: strafe_input=movement.x
	var target_roll:float=strafe_input*0.05
	strafe_roll=lerpf(strafe_roll,target_roll,1.0-exp(-dt*6.0))
	# Movement sway (weight shift): lean into movement direction.
	var move_dir:=Vector2.ZERO
	if mine: move_dir=movement.limit_length()
	var sway_target_x:float=move_dir.y*0.012
	var sway_target_z:float=move_dir.x*0.010
	move_sway.x=lerpf(move_sway.x,sway_target_x,1.0-exp(-dt*4.0))
	move_sway.y=lerpf(move_sway.y,sway_target_z,1.0-exp(-dt*4.0))
	# Target camera position and rotation.
	var target_pos:Vector3=a.eyes()+Vector3(bob_x+breath_x+move_sway.y, bob_y+breath_y-land_dip, 0)
	var target_rot:Vector3=Vector3(tilt+move_sway.x*0.4-land_dip*0.6, heading, strafe_roll)
	# Initialize smoothed state on first frame.
	if not cam_initialized:
		cam_pos=target_pos
		cam_rot=target_rot
		cam_initialized=true
	# Bodycam lag: exponential smoothing, frame-rate independent.
	# Yaw is faster for aiming; pitch and position lag more for body feel.
	var pos_tau:float=0.09
	var yaw_tau:float=0.015
	var pitch_tau:float=0.07
	cam_pos=cam_pos.lerp(target_pos,1.0-exp(-dt/pos_tau))
	cam_rot.x=lerpf(cam_rot.x,target_rot.x,1.0-exp(-dt/pitch_tau))
	cam_rot.y=lerp_angle(cam_rot.y,target_rot.y,1.0-exp(-dt/yaw_tau))
	cam_rot.z=lerpf(cam_rot.z,target_rot.z,1.0-exp(-dt/pitch_tau))
	camera.position=cam_pos
	camera.rotation=cam_rot
	zoom=ads if mine and a.alive else 0
	camera.fov=lerpf(73.0,Gear.STOCK[a.gun][8],zoom)
	for b in units:
		b.model.pose(b,carrier==b.idx and not planted,b.idx==spectator,dt)
	weapon.visible=a.alive
	weapon.pose(a,zoom,time,dt,swap if mine else 0.0)
	gun_light.visible=a.flash>0.02
	device_model.visible=planted or carrier<0
	device_model.position=Vector3(device.x,0.03,device.y)
	device_model.rotation.y=time*0.8
	smoke_fx()

func _process(dt:float):
	if menu!="PAUSE" and has_focus:
		time+=dt
		frames(dt)
	hud.queue_redraw()
