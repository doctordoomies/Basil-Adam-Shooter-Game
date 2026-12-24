extends Node3D
## Match state and input-independent rules. The scene and the headless tests run
## this same simulation. Team 0 is always the human's team.
const Arena := preload("res://src/arena.gd")
const Gear := preload("res://src/gear.gd")
const Unit := preload("res://src/unit.gd")
const Brain := preload("res://src/brain.gd")
const CALLSIGNS := ["YOU","KITE","SABLE","ONYX","FLINT","CIPHER","HAZE","TALON","EMBER","JET"]
const ROUND_TIME := 100.0
const FUSE := 40.0
const TO_WIN := 4
const BUY_TIME := 25.0
enum Phase {BUY, LIVE, END, FINISHED}
var arena := Arena.new()
var brain := Brain.new(self)
var units:Array[Unit] = []
var me:Unit
var score := [0,0]
var phase := Phase.BUY
var round_no := 1
var attack := 0
var clock := BUY_TIME
var elapsed := 0.0
var started := false
var plan_site := 0
var carrier := 0
var planted := false
var device := Vector2.ZERO
var device_site := -1
var defuser := -1
var retriever := -1
var alert := Vector2.ZERO
var alert_time := 0.0
var spectator := 0
var won := false
var reason := ""
var feed := []
var smokes := []
var scan := 0.0
var announcement := ""
var notice_time := 0.0
var beep := 0.0
var loadout := Gear.loadout()
var old_loadout:Array[int] = []
var old_armor := 0
var active := 1
var ammo := [15,30]
var reserve := [60,90]
var yaw := 0.0
var pitch := 0.0
var ads := 0.0
var vertical_speed := 0.0
var swap := 0.0
var hurt_dir := 0.0
var hitmarker := 0.0
var critical := false
var kill_time := 0.0
var victim := ""
var recoil_up := 0.0
var fall_killer := ""
var action_text := ""
var action_size := 0.0
var movement := Vector2.ZERO
var firing := false
var aiming := false
var using := false
var crouching := false
var moving_fast := false

func new_match():
	score = [0,0]
	round_no = 1
	units.clear()
	for i in 10: units.append(Unit.new(i,CALLSIGNS[i]))
	me = units[0]
	started = false
	begin_round()

func begin_round():
	attack = 0 if round_no<=3 else 1
	phase = Phase.BUY
	clock = BUY_TIME
	elapsed = 0
	plan_site = (round_no-1)%2
	carrier = 0 if attack==0 else 5
	retriever = -1
	defuser = -1
	planted = false
	device_site = -1
	alert_time = 0
	spectator = 0
	notice_time = 0
	feed.clear()
	smokes.clear()
	scan = 0
	hitmarker = 0
	kill_time = 0
	fall_killer = ""
	firing = false
	aiming = false
	using = false
	vertical_speed = 0
	ads = 0
	swap = 0
	recoil_up = 0
	action_size = 0
	action_text = ""
	yaw = 0 if attack==0 else PI
	pitch = -0.025
	if round_no == 1 or round_no==4:
		loadout = Gear.loadout()
		me.credits = 3800
		me.shield = 0
	elif not me.alive:
		loadout[1] = -1
		loadout[0] = 0
		loadout[5] = -1
		me.shield = 0
	# A damaged vest retains its points. Either buy a replacement or keep them.
	if me.shield==0 or (loadout[5]==20 and me.shield<50) or (loadout[5]==19 and me.shield<25):
		loadout[5] = -1
	old_loadout = loadout.duplicate()
	old_armor = me.shield
	for a in units:
		var side := 1.0 if a.team==attack else -1.0
		var n := a.idx%5
		a.pos = Vector2([0,-3.1,3.3,-9.7,10.3][n]*side,[25.85,20.55,21.45,21.6,22.2][n]*side)
		a.facing = Vector2(0,-side)
		a.hp = 100
		if a!=me: a.shield = 25
		a.alive = true
		a.vel = Vector2.ZERO
		a.lift = 0
		a.crouch = 0
		a.step = 0
		a.spotted = 0
		a.recoil = 0
		a.ammo = 30
		a.cooldown = 0
		a.reload_time = 0
		a.fall = 0
		a.hurt = 0
		a.flash = 0
		a.aim_id = -1
		a.interaction = 0
		a.reached = false
		a.path.clear()
		a.repath = 0
		a.memory = 0
		a.look_tick = 0
	active = 1 if loadout[1]>=0 else 0
	refill()
	on_round()

func on_round():
	pass

func go():
	if phase!=Phase.BUY: return
	started = true
	phase = Phase.LIVE
	clock = ROUND_TIME
	notice_time = 0
	sound("go")

func site_at(p:Vector2) -> int:
	for i in 2:
		if Arena.SITES[i].distance_to(p)<=Arena.SITE_RADIUS: return i
	return -1

func site_label(i:int) -> String:
	return "A" if i==0 else "B"

func notice(s:String,t:=2.2):
	announcement = s
	notice_time = t

func sound(_id:String,_a:Unit=null):
	pass

func trace(_a:Unit,_to:Vector3,_impact:bool):
	pass

func refill():
	for j in 2:
		ammo[j] = Gear.STOCK[loadout[j]][5] if loadout[j]>=0 else 0
		reserve[j] = ammo[j] * (4 if j==0 else 3)
	me.gun = loadout[active]
	me.reload_time = 0

func trade_cost(item:int) -> int:
	var k := Gear.group(item)
	var previous := loadout[k]
	if previous == item: return 0
	var credit := Gear.cost(previous) if previous>=0 and previous != old_loadout[k] else 0
	return (0 if item==old_loadout[k] else Gear.cost(item))-credit

func shop(item:int,sell:=false) -> bool:
	if phase!=Phase.BUY or item<0 or item>=21: return false
	var k := Gear.group(item)
	var previous := loadout[k]
	var price := trade_cost(item)
	if sell:
		if previous!=item or old_loadout[k]==item: return false
		loadout[k] = old_loadout[k]
		me.credits += Gear.cost(item)
	elif item==previous:
		if k<2: active=k
		return false
	elif item==19 and old_armor>=25 and old_loadout[k]==-1:
		notice("CURRENT VEST IS STRONGER",1.25)
		sound("deny")
		return false
	elif price > me.credits:
		notice("NEED  %d  MORE CREDITS" % (price-me.credits),1.25)
		sound("deny")
		return false
	else:
		loadout[k] = item
		me.credits -= price
	if k<2:
		active = k if loadout[k]>=0 else 0
	if k==5: me.shield = old_armor if loadout[5]==old_loadout[5] else (50 if item==20 else 25)
	refill()
	sound("buy")
	return true

func switch_slot(slot:int):
	if slot==active or not me.alive or loadout[slot]<0: return
	active = slot
	me.gun = loadout[slot]
	me.reload_time = 0
	swap = 0.27
	ads = 0
	sound("click")

func reload():
	if me.reload_time>0 or not me.alive or reserve[active]<=0 or swap>0: return
	if ammo[active]>=Gear.STOCK[me.gun][5] or phase!=Phase.LIVE: return
	me.reload_time = Gear.STOCK[me.gun][6]
	sound("reload")

func activate(slot:int):
	if not me.alive or phase!=Phase.LIVE or loadout[slot]==-1: return
	match slot:
		2:
			var travel := 0.0
			for i in range(1,61):
				var q := me.pos+me.facing*i*0.2
				if not arena.walkable(q): break
				travel = i*0.2
			smokes.append({"pos":me.pos+me.facing*travel,"ttl":8.0})
			sound("smoke")
		3:
			scan = 5
			sound("scan")
			notice("PULSE    /    NEARBY CONTACTS REVEALED")
		4:
			if me.hp==100:
				notice("HEALTH FULL",1.1)
				return
			me.hp = mini(100,me.hp+45)
			sound("buy")
	loadout[slot] = -1

func in_smoke(a:Vector2,b:Vector2) -> bool:
	for s in smokes:
		if Geometry2D.get_closest_point_to_segment(s.pos,a,b).distance_to(s.pos)<3.2: return true
	return false

func count_alive(team:int) -> int:
	var n := 0
	for a in units:
		if a.team==team and a.alive: n+=1
	return n

func nearest(team:int,p:Vector2,bots_only:=false) -> int:
	var best := INF
	var choice := -1
	for a in units:
		if not a.alive or a.team!=team or (bots_only and a==me): continue
		var d := a.pos.distance_squared_to(p)
		if d<best:
			choice = a.idx
			best = d
	return choice

func pass_charge():
	if phase!=Phase.LIVE or carrier!=0 or planted or me.interaction>0: return
	var receiver := nearest(attack,me.pos,true)
	if receiver>=0 and me.pos.distance_to(units[receiver].pos)<8 and arena.clear(me.pos,units[receiver].pos):
		carrier = receiver
		notice("CHARGE PASSED TO  "+units[receiver].tag)
		sound("click")
	else:
		notice("MOVE WITHIN 8 M OF A TEAMMATE")

func plant(a:Unit):
	if planted or carrier!=a.idx or site_at(a.pos)<0: return
	device = a.pos
	device_site = site_at(device)
	clock = FUSE
	carrier = -1
	planted = true
	beep = 0.4
	defuser = nearest(1-attack,device,true)
	a.interaction = 0
	if attack == 0: me.credits = mini(9000,me.credits+350)
	notice("CHARGE ARMED   /   SITE "+site_label(device_site))
	sound("plant")

func defuse(a:Unit):
	if not planted or a.team==attack or a.pos.distance_to(device)>2 or not arena.clear(a.pos,device): return
	a.interaction = 0
	sound("buy")
	finish(1-attack,"CHARGE DEFUSED")

func cycle_spectator():
	if me.alive: return
	for k in range(1,6):
		var i := (spectator+k)%5
		if units[i].alive:
			spectator = i
			return
	spectator = 0

func apply_damage(a:Unit,b:Unit,damage:int,head:=false):
	if not b.alive or a.team==b.team or phase!=Phase.LIVE: return
	var absorbed := mini(b.shield,damage)
	b.shield -= absorbed
	b.hp = maxi(0,b.hp-damage+absorbed)
	b.hurt = 0.36
	if b==me:
		hurt_dir = me.pos.direction_to(a.pos).angle() + PI/2 + yaw
		sound("hurt")
	if a==me:
		hitmarker = 0.18
		critical = head
		sound("head" if head else "hit")
	if b.hp>0: return
	b.alive = false
	b.interaction = 0
	b.deaths += 1
	a.kills += 1
	feed.push_front({"a":a,"b":b,"head":head,"age":0.0})
	if feed.size()>4: feed.pop_back()
	if a==me:
		kill_time = 1.9
		victim = b.tag
		me.credits = mini(9000,me.credits+250)
		sound("kill")
	if b.idx==carrier and not planted:
		device = b.pos
		carrier = -1
		retriever = nearest(attack,device,true)
		if attack==0: notice("CHARGE DROPPED")
	if b==me:
		fall_killer = a.tag
		firing = false
	if spectator==b.idx: cycle_spectator()

func bot_shot(a:Unit,b:Unit,point:Vector3,hit:bool,damage:int):
	a.flash = 0.082
	a.recoil = 0.70
	var dir := a.eyes().direction_to(point)
	var distance := arena.world_hit(a.eyes(),dir)
	var stop := minf(distance,a.eyes().distance_to(point)) if hit else distance
	trace(a,a.eyes()+dir*stop,not hit)
	sound("bot",a)
	if hit and distance+0.01>=a.eyes().distance_to(point):
		apply_damage(a,b,damage)
	if a.team!=attack:
		alert = a.pos
		alert_time = 5.0

func bullet(dir:Vector3,damage:int,pellet:bool):
	var origin := me.eyes()
	var dist := arena.world_hit(origin,dir)
	var victim_unit:Unit
	var head := false
	for b in units:
		if b.team==me.team or not b.alive: continue
		var body_h := 1.46-b.crouch*0.40
		var box := AABB(b.point()-Vector3(0.34,0,0.34),Vector3(0.68,body_h,0.68))
		var impact = box.intersects_segment(origin,origin+dir*dist)
		if impact!=null and origin.distance_to(impact)<dist:
			dist = origin.distance_to(impact)
			victim_unit = b
			head = false
		var face := b.eyes()
		var t := (face-origin).dot(dir)
		var perp := face.distance_squared_to(origin+dir*t)
		if t>0 and perp<0.053:
			var front := t-sqrt(0.053-perp)
			if front<dist:
				dist = front
				victim_unit = b
				head = true
	trace(me,origin+dir*dist,victim_unit==null)
	if victim_unit:
		var falloff := clampf(1.22-dist*0.055,0.14,1.0) if pellet else clampf(1.35-dist*0.011,0.78,1.0)
		apply_damage(me,victim_unit,roundi(damage*falloff*(2.6 if head else 1.0)),head)

func shoot():
	if me.cooldown>0 or me.reload_time>0 or swap>0 or me.interaction>0 or not me.alive or phase!=Phase.LIVE: return
	if ammo[active]<=0:
		if reserve[active]>0: reload()
		else:
			sound("deny")
			me.cooldown = 0.36
		return
	var info:Array = Gear.STOCK[me.gun]
	ammo[active]-=1
	me.cooldown = 60.0/info[4]
	me.flash = 0.062
	var pellet:bool = info[2]=="Shotgun"
	var spread := (0.0006+me.recoil*0.0023 + me.vel.length()*0.0014)*(1.0-ads*0.69)
	if me.lift>0.01: spread+=0.038
	if me.gun>=12 and me.gun<=14 and ads<0.4: spread+=0.024
	if pellet: spread+=0.041
	var basis_aim := Basis.from_euler(Vector3(pitch+recoil_up,yaw,0))
	for j in (9 if pellet else 1):
		var theta := randf()*TAU
		var scatter := Vector2.from_angle(theta)*spread*sqrt(randf())
		bullet((basis_aim*Vector3(scatter.x,scatter.y,-1)).normalized(),info[3],pellet)
	me.recoil = minf(6.0,me.recoil+info[7])
	recoil_up = minf(0.072,recoil_up+float(info[7])*0.008*(1.0-0.43*ads))
	sound("heavy" if pellet or me.gun in [3,13,14] else ("shot" if active else "pistol"))
	for b in units:
		if b.team==1 and b.alive and b.pos.distance_to(me.pos)<18 and b.aim_id<0:
			b.memory = 2.0
			b.last_seen = me.pos

func move_player(dt:float):
	me.facing = Vector2(-sin(yaw),-cos(yaw))
	swap = maxf(0,swap-dt)
	recoil_up = move_toward(recoil_up,0,dt*0.05)
	me.crouch = move_toward(me.crouch,float(crouching),dt*5.0)
	ads = move_toward(ads,float(aiming and me.reload_time<=0 and swap<=0 and me.interaction<=0),dt*7.2)
	var dir := movement.limit_length().rotated(-yaw)
	var base_speed := lerpf(4.6,2.6,ads)*(1.0-0.46*me.crouch)
	if moving_fast and not aiming and not firing and not crouching: base_speed=6.9
	# Backward penalty.
	if movement.y>0.1: base_speed*=0.75
	var speed := base_speed
	# Separate acceleration (input) and friction (no input).
	var has_input := movement.length_squared()>0.01
	var accel:float = 40.0 if has_input else 55.0
	# Air control: reduced acceleration when airborne.
	if me.lift>0.04:
		accel *= 0.35
	# Landing recovery: brief speed reduction after landing.
	me.vel = me.vel.move_toward(dir*speed,dt*accel)
	me.pos = arena.slide(me.pos,me.vel*dt)
	vertical_speed -= dt*20.6
	me.lift = maxf(0,me.lift+vertical_speed*dt)
	if me.lift==0: vertical_speed = 0
	if me.vel.length()>0.9 and me.lift<=0 and me.step<=0:
		sound("step")
		me.step = 1.65/me.vel.length()
	if me.reload_time>0:
		me.reload_time = maxf(0,me.reload_time-dt)
		if me.reload_time<=0:
			var add := mini(Gear.STOCK[me.gun][5]-ammo[active],reserve[active])
			reserve[active]-=add
			ammo[active]+=add
			sound("click")
	if carrier==0 and absf(me.pos.x)>12 and me.pos.y<14:
		plan_site = int(me.pos.x>0)
	var can_plant := not planted and carrier==0 and site_at(me.pos)>=0
	var can_defuse := planted and attack==1 and me.pos.distance_to(device)<=1.82 and arena.clear(me.pos,device)
	action_text = "PLANT CHARGE" if can_plant else ("DEFUSE CHARGE" if can_defuse else "")
	if using and action_text!="" and me.vel.length()<0.45 and me.lift<=0:
		if me.interaction==0: sound("click")
		me.interaction+=dt
		me.reload_time = 0
		action_size = me.interaction/(Brain.PLANT_TIME if can_plant else Brain.DEFUSE_TIME)
		if action_size>=1:
			if can_plant: plant(me)
			else: defuse(me)
	else:
		me.interaction=0
		action_size=0
		if firing: shoot()

func finish(team:int,why:String):
	if phase!=Phase.LIVE: return
	score[team]+=1
	reason = why
	won = team==0
	me.credits = mini(9000,me.credits+(3100 if won else 2400))
	phase = Phase.END
	clock = 4.2
	notice_time = 0
	sound("win" if won else "loss")

func decide():
	if phase!=Phase.LIVE: return
	if clock<=0:
		if planted:
			sound("boom")
			finish(attack,"CHARGE DETONATED")
		else: finish(1-attack,"TIME EXPIRED")
	elif count_alive(1-attack)==0: finish(attack,"DEFENDERS ELIMINATED")
	elif not planted and count_alive(attack)==0: finish(1-attack,"ATTACKERS ELIMINATED")

func update_rules(dt:float):
	notice_time -= dt
	hitmarker -= dt
	kill_time -= dt
	for f in feed: f.age += dt
	if not feed.is_empty() and feed.back().age>4.5: feed.pop_back()
	if phase==Phase.FINISHED: return
	if started: clock -= dt
	if phase==Phase.END:
		for a in units: a.tick(dt)
		if clock<=0:
			if score.max()>=TO_WIN: phase = Phase.FINISHED
			else:
				round_no+=1
				begin_round()
		return
	if phase==Phase.BUY:
		me.facing = Vector2(-sin(yaw),-cos(yaw))
		swap = maxf(0,swap-dt)
		if clock<=0: go()
		return
	elapsed += dt
	scan -= dt
	alert_time -= dt
	for s in smokes: s.ttl -= dt
	while not smokes.is_empty() and smokes[0].ttl<=0: smokes.pop_front()
	if planted:
		beep -= dt
		if beep<=0:
			sound("beep")
			beep = clampf(clock*0.043,0.15,1.0)
		if defuser<0 or not units[defuser].alive:
			defuser = nearest(1-attack,device,true)
	elif carrier==-1:
		if retriever<0 or not units[retriever].alive:
			retriever = nearest(attack,device,true)
		for a in units:
			if a.team==attack and a.alive and a.pos.distance_to(device)<1.15 and arena.clear(a.pos,device):
				carrier = a.idx
				if attack==0: notice(a.tag+"  /  CHARGE RECOVERED")
				break
	for a in units:
		a.tick(dt)
		if not a.alive or phase!=Phase.LIVE: continue
		if a==me:
			move_player(dt)
		else:
			if a.reload_time>0:
				a.reload_time = maxf(0,a.reload_time-dt)
				if a.reload_time==0: a.ammo = 30
			brain.advance(a,dt)
			if a.team==1 and arena.clear(me.pos,a.pos) and not in_smoke(me.pos,a.pos) and me.alive and me.facing.dot(me.pos.direction_to(a.pos))>0.68:
				a.spotted = 0.95
			if a.step<=0 and a.vel.length()>1.7 and a.pos.distance_to(units[spectator].pos)<12:
				sound("step",a)
				a.step = 0.44
	decide()
