extends SceneTree
# Render a reproducible set of inspection frames outside the exported project.
# Use a real display and --fixed-fps 60, for example, at 1440x810 and 1280x800.
const Game=preload("res://src/main.gd")
var g
var errors:=0

func _init():
	call_deferred("run")

func check(ok:bool,description:String):
	if not ok:
		errors+=1
		printerr("FAIL: "+description)

func shot(label:String):
	for j in 3: await process_frame
	await RenderingServer.frame_post_draw
	var path:=ProjectSettings.globalize_path("res://../build/")
	DirAccess.make_dir_recursive_absolute(path)
	check(root.get_texture().get_image().save_png(path+label+".png")==OK,label)
	if label in ["spawn","store"] and OS.get_cmdline_user_args().has("--docs"):
		check(root.get_texture().get_image().save_jpg("res://docs/"+label+".jpg",0.88)==OK,label)

func key(code:Key,pressed:=true):
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.pressed=pressed
	g._input(e)

func click(id:int,mouse:=MOUSE_BUTTON_LEFT):
	var e:=InputEventMouseButton.new()
	e.button_index=mouse
	e.position=g.hud.buttons[id].get_center()+g.hud.origin
	e.pressed=true
	g._input(e)

func run():
	g=Game.new()
	root.add_child(g)
	g.set_physics_process(false)
	g.brain.rng.seed=12
	await shot("spawn")
	key(KEY_B)
	await shot("store")
	check(g.menu=="SHOP","shop keyboard toggle")
	for id in range(21):
		if id in [0,9,14]: continue
		click(id)
		check(id in g.loadout,"equip item %d"%id)
		g.frames(0.02)
		click(id,MOUSE_BUTTON_RIGHT)
		check(id not in g.loadout,"return item %d"%id)
	click(14)
	check(14 not in g.loadout,"decline unaffordable sniper")
	click(20)
	click(16)
	click(17)
	click(18)
	check(g.me.shield==50 and g.me.credits==1850,"cart total")
	click(31)
	await shot("map")
	click(30)
	await shot("scores")
	click(32)
	await process_frame
	await process_frame
	click(34)
	check(g.menu=="" and g.phase==g.Phase.LIVE,"deploy")
	g.me.pos=Vector2(-15,-8)
	g.yaw=-0.78
	g.pitch=-0.14
	g.move_player(0.01)
	await shot("site")
	g.me.pos=Vector2(0,24.8)
	g.units[5].pos=Vector2(0,15.5)
	g.units[5].facing=Vector2.DOWN
	g.yaw=0
	g.pitch=0
	g.move_player(0.01)
	g.ads=1
	g.frames(1)
	await shot("sight")
	var trigger:=InputEventMouseButton.new()
	trigger.button_index=MOUSE_BUTTON_LEFT
	trigger.pressed=true
	g._input(trigger)
	g.update_rules(1.0/60)
	check(g.ammo[1]==29 and g.units[5].hp<100,"fire input")
	await shot("fire")
	trigger.pressed=false
	g._input(trigger)
	key(KEY_R)
	check(g.me.reload_time>0,"reload input")
	key(KEY_2)
	g.frames(0.3)
	check(g.active==0 and g.me.reload_time==0,"switch on reload")
	key(KEY_Q)
	key(KEY_C)
	g.update_rules(0.55)
	await shot("pistol")
	key(KEY_ESCAPE)
	await shot("pause")
	check(g.menu=="PAUSE","escape")
	click(40)
	check(g.menu=="","resume")
	g.restart()
	g.deploy()
	for i in 410:
		g.update_rules(1.0/60)
		for a in g.units: a.model.pose(a,false,a==g.me)
	g.frames(0.2)
	await shot("combat")
	g.phase=g.Phase.FINISHED
	g.score=[4,2]
	await shot("end")
	click(48)
	check(g.phase==g.Phase.BUY and g.score==[0,0],"rematch")
	print("Input and render checks: ",errors," failures.")
	quit(errors)
