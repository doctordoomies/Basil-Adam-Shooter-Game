extends RefCounted
## Squad decisions. Sight, reaction and firing are separate so even a stationary
## target gets a window to duck away after it has been spotted.
const INTELLIGENCE := 55
const SKILL := INTELLIGENCE / 100.0
const MAX_SIGHT := 36.0
const PLANT_TIME := 3.0
const DEFUSE_TIME := 5.0
const Arena := preload("res://src/arena.gd")
const Unit := preload("res://src/unit.gd")
var g
var rng := RandomNumberGenerator.new()

func _init(game):
	g = game
	rng.randomize()

func visible(a:Unit,b:Unit) -> bool:
	var gap := b.pos-a.pos
	if gap.length_squared() > MAX_SIGHT*MAX_SIGHT:
		return false
	if gap.length_squared()>25 and a.facing.dot(gap.normalized()) < -0.18 and b.flash<=0:
		return false
	return g.arena.clear(a.pos,b.pos) and not g.in_smoke(a.pos,b.pos)

func detect(a:Unit):
	var best := INF
	var chosen := -1
	for b:Unit in g.units:
		if b.team == a.team or not b.alive or not visible(a,b):
			continue
		var d := a.pos.distance_to(b.pos)
		if a.team == 0:
			b.spotted = 1.15
		if a.aim_id == b.idx:
			d *= 0.73
		if d < best:
			best = d
			chosen = b.idx
	if chosen != a.aim_id:
		a.aim_id = chosen
		a.burst = 0
		a.react = rng.randf_range(0.82,1.20) - SKILL*0.55
	if chosen >= 0:
		a.last_seen = g.units[chosen].pos
		a.memory = 1.6 + SKILL*1.8
	a.look_tick = rng.randf_range(0.11,0.19)

func travel(a:Unit,goal:Vector2,dt:float,speed:=3.5):
	a.repath -= dt
	if a.goal.distance_to(goal)>0.85 or (a.path.is_empty() and a.pos.distance_to(goal)>0.25) or a.repath <= 0:
		a.goal = goal
		a.path = g.arena.route(a.pos,goal)
		a.repath = rng.randf_range(1.5,2.6)
	while not a.path.is_empty() and a.pos.distance_to(a.path[0])<0.13:
		a.path.pop_front()
	if a.path.is_empty():
		a.vel = Vector2.ZERO
		return
	var dir := a.pos.direction_to(a.path[0])
	a.facing = a.facing.slerp(dir,minf(1,dt*11)).normalized()
	a.vel = dir*speed
	var offset := Vector2.ZERO
	for b:Unit in g.units:
		if b == a or not b.alive: continue
		var d := b.pos.distance_to(a.pos)
		if d<0.95 and d>0.01:
			offset += b.pos.direction_to(a.pos)*(0.95-d)*3.2
	var next:Vector2 = g.arena.slide(a.pos,(a.vel+offset)*dt)
	# A neighboring unit can push an agent past a corner.
	if next.distance_squared_to(a.pos) < dt*dt*0.09:
		a.repath = 0
	a.pos = next

func fight(a:Unit,b:Unit,dt:float):
	var d := a.pos.distance_to(b.pos)
	var dir := a.pos.direction_to(b.pos)
	a.facing = a.facing.slerp(dir,minf(1,dt*12)).normalized()
	a.strafe -= dt
	if a.strafe <= 0:
		a.strafe_dir = [-1.0,0.0,1.0][rng.randi_range(0,2)]
		a.strafe = rng.randf_range(0.55,1.4)
	a.vel = dir.orthogonal()*a.strafe_dir*1.38
	if d<3.8: a.vel -= dir*1.5
	if d>19: a.vel += dir*0.95
	a.pos = g.arena.slide(a.pos,a.vel*dt)
	a.react -= dt
	if a.react > 0 or a.cooldown>0 or a.reload_time>0 or a.facing.dot(dir)<0.935:
		return
	if a.ammo == 0:
		a.reload_time = 2.45
		return
	if a.burst == 0:
		a.burst = rng.randi_range(2,4)
	a.burst -= 1
	a.cooldown = rng.randf_range(0.51,0.88) if a.burst == 0 else rng.randf_range(0.126,0.18)
	# Recheck sight on the shot itself. Never resolve damage from stale sight.
	if not g.arena.clear(a.pos,b.pos) or g.in_smoke(a.pos,b.pos):
		return
	a.ammo -= 1
	var chance := 0.245+SKILL*0.50-clampf((d-5)*0.012,0,0.29)
	chance -= minf(b.vel.length()*0.022,0.115)
	if a.vel.length()>0.8: chance -= 0.04
	if b.crouch>0.65: chance -= 0.04
	var hit := rng.randf() < clampf(chance,0.12,0.65)
	var point := b.chest()
	if not hit:
		point.y += rng.randf_range(-0.4,0.52)
		var side := dir.orthogonal() * rng.randf_range(0.52,1.4) * (-1 if rng.randf()<0.5 else 1)
		point += Vector3(side.x,0,side.y)
	g.bot_shot(a,b,point,hit,rng.randi_range(16,22))

func objective(a:Unit,dt:float) -> bool:
	var on_attack:bool = a.team == g.attack
	if on_attack and not g.planted and g.carrier == a.idx:
		if g.site_at(a.pos)>=0 and (a.aim_id<0 or a.interaction>0 or g.clock < 8.0 or a.pos.distance_to(g.units[a.aim_id].pos)>8):
			a.vel = Vector2.ZERO
			a.interaction += dt
			if a.interaction>=PLANT_TIME:
				g.plant(a)
			return true
	if not on_attack and g.planted and g.defuser == a.idx:
		if a.pos.distance_to(g.device)<1.82 and g.arena.clear(a.pos,g.device) and (a.aim_id<0 or a.interaction>0 or g.clock<8.0):
			a.vel = Vector2.ZERO
			a.interaction += dt
			if a.interaction>=DEFUSE_TIME:
				g.defuse(a)
			return true
	a.interaction = 0
	return false

func advance(a:Unit,dt:float):
	a.look_tick -= dt
	a.memory -= dt
	if a.look_tick<=0: detect(a)
	if objective(a,dt): return
	if a.aim_id >= 0 and g.units[a.aim_id].alive:
		var enemy:Unit = g.units[a.aim_id]
		fight(a,enemy,dt)
		# Carrying the charge takes priority over a long-distance duel.
		if not g.planted and g.carrier==a.idx and a.pos.distance_to(enemy.pos)>8.0:
			var aim := a.facing
			travel(a,Arena.SITES[g.plan_site],dt,2.5)
			a.facing = aim
		return
	var on_attack:bool = a.team == g.attack
	var n := a.idx % 5
	var site:int = g.plan_site if on_attack else (n % 2)
	var target:Vector2 = Arena.SITES[site]
	var lane := -1 if site == 0 else 1
	if g.planted:
		var near := a.pos.distance_to(g.device)
		if not on_attack and g.defuser == a.idx:
			travel(a,g.device,dt,4.25)
			return
		if near<6.5 and a.memory<=0:
			a.vel = Vector2.ZERO
			a.facing = a.facing.rotated(dt*(0.75 if n%2 == 0 else -0.72))
			return
		target = g.device
	elif on_attack:
		if g.carrier == -1 and g.retriever == a.idx:
			travel(a,g.device,dt,4.1)
			return
		if g.carrier != a.idx and (n==2 or n==4) and not a.reached:
			target = Vector2(3.9*lane, -7.2)
			if a.pos.distance_to(target)<1.0 or g.elapsed>12: a.reached = true
		elif g.carrier!=a.idx and a.pos.distance_to(target)<3.9 and a.memory<=0 and g.elapsed < 17:
			a.vel = Vector2.ZERO
			a.facing = a.facing.rotated(dt*0.85)
			return
		elif g.carrier!=a.idx and g.elapsed>18 and a.memory<=0 and g.carrier>=0:
			target = g.units[g.carrier].pos if n%2 else Arena.SITES[1-site]
	else:
		if n == 4:
			target = Vector2(3.4,-3)
		elif n >= 2:
			target += Vector2(lane*0.5,4)
		if g.elapsed > 14 and g.alert_time>0:
			target = g.alert
		elif g.elapsed>23:
			# Search likely lanes without reading the player's coordinates.
			var sweep := int((g.elapsed-23)/9+n)%4
			target = [Vector2(-15,12),Vector2(0,22),Vector2(15,12),Vector2(-3,-4)][sweep]
		elif a.pos.distance_to(target)<0.8 and a.memory<=0:
			a.vel = Vector2.ZERO
			a.facing = Vector2.DOWN.rotated(sin(g.elapsed*0.95+n)*0.88)
			return
	if a.memory>0 and a.pos.distance_to(a.last_seen)>0.5 and g.carrier!=a.idx:
		target = a.last_seen
	travel(a,target,dt,3.65+0.10*(n%3))
