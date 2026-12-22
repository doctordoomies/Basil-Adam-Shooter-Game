extends SceneTree
const Match := preload("res://src/match.gd")

func _init():
	var g := Match.new()
	g.new_match()
	g.brain.rng.seed = 5432
	seed(2389)
	for j in 10:
		g.round_no=4 if j%2 else 1
		g.begin_round()
		g.score=[0,0]
		g.go()
		if j%2 == 0:
			g.pass_charge()
		var armed := false
		var death := 0.0
		for frame in 9000:
			g.update_rules(1.0/60)
			if g.planted: armed = true
			if not g.me.alive and death==0:
				death = g.elapsed
			if g.phase!=g.Phase.LIVE: break
		print("Run ",j,": ",g.reason," After %.1fs"%g.elapsed," | armed: ",armed," | human death %.1fs"%death," | survivors ",g.count_alive(0),"-",g.count_alive(1))
	g.free()
	quit()
