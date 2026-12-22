extends SceneTree
# Run with: godot --headless --path . --script tests/rules.gd
const Match := preload("res://src/match.gd")
const Arena := preload("res://src/arena.gd")
const Brain := preload("res://src/brain.gd")
const Gear := preload("res://src/gear.gd")
const Unit := preload("res://src/unit.gd")
var g := Match.new()
var checks:=0
var failures:=0
const DT:=1.0/60

func check(ok:bool,description:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",description)

func _init():
	g.brain.rng.seed=900
	seed(42)
	g.new_match()
	check(g.count_alive(0)==5 and g.count_alive(1)==5 and g.me.idx==0,"5v5 roster")
	check(Brain.INTELLIGENCE==55,"difficulty")
	for side in [1,4]:
		g.round_no=side
		g.begin_round()
		for a in g.units:
			check(g.arena.walkable(a.pos),"safe spawn "+a.tag)
			for dest in Arena.SITES:
				var last:=a.pos
				var valid:=true
				for step in g.arena.route(last,dest):
					valid=valid and g.arena.clear(last,step,true)
					last=step
				check(valid and last==dest,"clear route "+a.tag+" to "+str(dest))
	test_shop()
	test_combat()
	test_objective()
	test_rounds()
	test_duels()
	print("Checked %d conditions. %d failed."%[checks,failures])
	g.free()
	quit(0 if not failures else 1)

func test_shop():
	g.new_match()
	var budget:=g.me.credits
	for id in 21:
		var before:=g.loadout.duplicate()
		if id in before: continue
		if Gear.cost(id)>budget:
			check(not g.shop(id) and g.me.credits==budget,"deny unaffordable")
			continue
		check(g.shop(id) and g.me.credits==budget-Gear.cost(id),"buy "+Gear.label(id))
		check(not g.shop(id),"no duplicates")
		check(g.shop(id,true) and g.me.credits==budget and g.loadout==before,"refund "+Gear.label(id))
	g.shop(11)
	check(g.shop(8) and g.me.credits==budget-1950,"pay difference")
	check(g.shop(11) and g.me.credits==budget-3150,"buy using trade-in")
	g.shop(9)
	check(g.me.credits==budget and g.loadout[1]==9,"selecting the previous weapon refunds the whole purchase")
	g.shop(20)
	g.shop(16)
	g.shop(17)
	g.shop(18)
	check(g.me.shield==50,"vest")
	g.go()
	check(not g.shop(20,true) and not g.shop(1),"store locks at round start")
	g.me.hp=10
	g.activate(4)
	g.activate(3)
	g.activate(2)
	check(g.me.hp==55 and g.scan==5 and g.smokes.size()==1 and g.loadout[2]==-1,"utility")
	check(g.in_smoke(g.me.pos,g.me.pos+Vector2.UP*20),"smoke blocks sight")
	g.activate(4)
	check(g.me.hp==55,"cannot use spent item")
	g.round_no=2
	g.begin_round()
	check(g.me.shield==50 and not g.shop(20,true),"survivor gear retained with no resale")

	g.me.shield=17
	g.round_no=3
	g.begin_round()
	check(g.me.shield==17 and g.shop(20) and g.me.shield==50,"replace damaged vest")
	check(g.shop(20,true) and g.me.shield==17,"return replacement restores original armor")

func test_combat():
	g.new_match()
	g.go()
	var a:=g.units[5]
	g.me.pos=Vector2(0,21)
	a.pos=Vector2(0,13)
	g.me.shield=25
	g.apply_damage(a,g.me,20)
	check(g.me.shield==5 and g.me.hp==100,"shield first")
	g.apply_damage(a,g.me,20)
	check(g.me.shield==0 and g.me.hp==85,"shield overflow")
	g.apply_damage(g.units[1],g.me,50)
	check(g.me.hp==85,"friendly fire disabled")
	g.shoot()
	check(a.hp<100 and g.ammo[1]==29,"aimed shot damages exposed head")
	g.shoot()
	check(g.ammo[1]==29,"rate enforced")
	g.reload()
	for j in 135: g.move_player(DT)
	check(g.ammo[1]==30 and g.reserve[1]==89,"reload conservation")
	g.switch_slot(0)
	g.shoot()
	check(g.ammo[0]==15,"switch delay")
	a.hp=100
	a.shield=0
	g.me.pos=Vector2(-2.5,14)
	a.pos=Vector2(-2.5,4)
	g.bullet(Vector3.FORWARD,115,false)
	check(a.hp==100,"crate blocks player shots")
	a.facing=Vector2.DOWN
	check(not g.brain.visible(a,g.me),"crate blocks bot sight")
	g.brain.fight(a,g.me,DT)
	check(g.me.hp==85 and a.ammo==30,"crate blocks bot bursts")
	g.apply_damage(a,g.me,100)
	check(not g.me.alive and g.spectator>0 and g.carrier<0 and g.retriever>0,"spectate and drop")
	g.units[g.retriever].pos=g.device
	g.update_rules(DT)
	check(g.carrier>=1,"bot recovers charge")

func test_objective():
	g.new_match()
	g.go()
	g.me.pos=Arena.SITES[0]
	g.using=true
	for i in 60: g.move_player(DT)
	g.using=false
	g.move_player(DT)
	check(g.me.interaction==0 and not g.planted,"cancel plant")
	g.using=true
	for i in 185: g.move_player(DT)
	check(g.planted and g.device_site==0 and g.clock==40,"3s plant")
	for a in g.units:
		if a.team==0: a.alive=false
	g.decide()
	check(g.phase==g.Phase.LIVE,"defenders still have to defuse after a wipe")
	var b:Unit=g.units[g.defuser]
	b.pos=g.device
	for j in 305:
		if g.phase==g.Phase.LIVE: g.brain.advance(b,DT)
	check(g.phase==g.Phase.END and g.won==false and g.reason=="CHARGE DEFUSED","bot defuse")
	g.new_match()
	g.round_no=4
	g.begin_round()
	g.go()
	var carrier:Unit=g.units[g.carrier]
	carrier.pos=Arena.SITES[1]
	for i in 184: g.brain.advance(carrier,DT)
	check(g.planted and g.device_site==1,"bot plant")
	g.me.pos=g.device
	g.using=true
	for i in 301:
		if g.phase==g.Phase.LIVE: g.move_player(DT)
	check(g.won and g.reason=="CHARGE DEFUSED","human defuse")
	g.new_match()
	g.go()
	g.me.pos=Arena.SITES[1]
	g.plant(g.me)
	g.clock=0
	g.decide()
	check(g.won and g.reason=="CHARGE DETONATED","fuse expires")

func test_rounds():
	g.new_match()
	for j in 4:
		g.go()
		check(g.attack==int(j==3),"side swap at round 4")
		g.finish(0,"TEST")
		g.finish(0,"TEST")
		g.update_rules(4.3)
		check(g.score[0]==j+1,"only score once")
	check(g.phase==g.Phase.FINISHED,"first to four")
	g.new_match()
	check(g.score==[0,0] and g.phase==g.Phase.BUY,"rematch")
	g.go()
	g.clock=0
	g.decide()
	check(g.phase==g.Phase.END and not g.won,"timeout before plant")

func test_duels():
	var times:Array[float]=[]
	var first_hit:=1000.0
	for j in 100:
		g.new_match()
		g.go()
		g.me.pos=Vector2(0,22)
		for other in g.units: other.alive=other.idx in [0,5]
		var a:=g.units[5]
		a.pos=Vector2(0,12)
		a.facing=Vector2.DOWN
		for frame in 2400:
			g.update_rules(DT)
			if g.me.hp<100: first_hit=minf(first_hit,g.elapsed)
			if not g.me.alive:
				times.append(g.elapsed)
				break
	times.sort()
	check(times.size()>=95,"bots can eliminate a stationary player")
	if not times.is_empty():
		print("Unarmored stationary 1v1, 10m, n=%d. Earliest damage %.2fs. Fastest elimination %.2fs. Median %.2fs."%[times.size(),first_hit,times[0],times[times.size()/2]])
		check(first_hit>=0.50 and times[0]>=1.35,"delayed reaction, no instant kill")
