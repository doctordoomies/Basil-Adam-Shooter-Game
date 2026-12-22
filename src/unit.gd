extends RefCounted

var tag:String
var team:int
var idx:int
var pos:Vector2
var vel := Vector2.ZERO
var facing := Vector2.UP
var lift := 0.0
var crouch := 0.0
var hp := 100
var shield := 25
var alive := true
var kills := 0
var deaths := 0
var credits := 0
var gun := 9
var ammo := 30
var cooldown := 0.0
var reload_time := 0.0
var recoil := 0.0
var flash := 0.0
var hurt := 0.0
var spotted := 0.0
var step := 0.0
var walk_phase := 0.0
var interaction := 0.0
var fall := 0.0
var aim_id := -1
var look_tick := 0.0
var react := 0.0
var burst := 0
var strafe := 0.0
var strafe_dir := 1.0
var last_seen := Vector2.ZERO
var memory := 0.0
var path:Array[Vector2] = []
var goal := Vector2(99,99)
var repath := 0.0
var route_id := 0
var reached := false
var model:Node3D
var limbs:Array = []
var muzzle:Node3D

func _init(id:int, name:String):
	tag = name
	idx = id
	team = int(id>=5)

func point(y:=0.0) -> Vector3:
	return Vector3(pos.x, lift+y,pos.y)

func eyes() -> Vector3:
	return point(1.63 - crouch*0.49)

func chest() -> Vector3:
	return point(1.18 - crouch*0.35)

func tick(dt:float):
	cooldown = maxf(0,cooldown-dt)
	flash = maxf(0,flash-dt)
	spotted = maxf(0,spotted-dt)
	hurt = maxf(0,hurt-dt)
	recoil = maxf(0,recoil-dt*5.5)
	step -= dt
	walk_phase += vel.length()*dt*2.45
	if not alive:
		fall = minf(1.0,fall+dt*2.7)
