extends Node3D
## Procedural tactical operator. The body is built from joint pivots so the
## pose function can drive a full aim, sprint, crouch, reload and death set.
const Kit:=preload("res://src/kit.gd")
const Unit:=preload("res://src/unit.gd")
const Gear:=preload("res://src/gear.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const FOAM:=Color("98f4ec")
const SKIN_TONES:=[Color("c9946f"),Color("a8704a"),Color("7f5236"),Color("e0b28e"),Color("b9825c")]
const L1:=0.30
const L2:=0.29
const SH_X:=0.225
const SH_Y:=0.52
const HIP_Y:=0.94
const KNEE_X:=0.105
const GRIP:=Vector3(0,-0.115,0.125)
const HANDGUARD:=Vector3(0,-0.03,-0.235)
const MUZZLE:=Vector3(0,0.005,-0.60)
const OPERATOR_GLB:="res://assets/operators/operator.glb"

var body := Node3D.new()
var legs: Array[Node3D]=[]
var knees: Array[Node3D]=[]
var feet: Array[Node3D]=[]
var torso := Node3D.new()
var head := Node3D.new()
var gun := Node3D.new()
var upper: Array[Node3D]=[]
var lower: Array[Node3D]=[]
var flash := Node3D.new()
var pack := Node3D.new()
var team_color:Color
var shoulder:Color
var aim_blend := 0.0
var sprint_blend := 0.0
var kneel_blend := 0.0
var clock := 0.0
var land_dip := 0.0
var prev_lift := 0.0

func dress(a:Unit):
	a.model=self
	team_color=Color("29edca") if a.team==0 else Color("ff4544")
	shoulder=Color("1d7f89") if a.team==0 else Color("b23a42")
	if not dress_asset(a):
		dress_procedural(a)

## Detailed textured operator mesh (assets/operators/operator.glb): a CC0
## special forces model cut into rigid parts at the joints and mounted on the
## procedural rig, so pose() and the IK arms drive it the same way.
func dress_asset(a:Unit)->bool:
	if not ResourceLoader.exists(OPERATOR_GLB): return false
	var scene:PackedScene=load(OPERATOR_GLB)
	if scene==null: return false
	var inst:=scene.instantiate()
	var nodes:={}
	for n in inst.find_children("*","Node3D",true,false):
		nodes[String(n.name)]=n
	var names:=["Torso","Head","Thigh_R","Thigh_L","Shin_R","Shin_L","Foot_R","Foot_L","UpperArm_R","UpperArm_L","LowerArm_R","LowerArm_L"]
	for key in names:
		if not nodes.has(key):
			inst.free()
			return false
	# Rig nodes in the same layout as the procedural body.
	add_child(body)
	body.position=Vector3(0,HIP_Y,0)
	legs=[]; knees=[]; feet=[]; upper=[]; lower=[]
	for i in 2:
		var s:=1.0 if i==0 else -1.0
		var leg:=Node3D.new()
		body.add_child(leg)
		leg.position=Vector3(KNEE_X*s,0,0)
		legs.append(leg)
		var knee:=Node3D.new()
		leg.add_child(knee)
		knee.position=Vector3(0,-0.43,0)
		knees.append(knee)
		var foot:=Node3D.new()
		knee.add_child(foot)
		foot.position=Vector3(0,-0.42,0)
		feet.append(foot)
	body.add_child(torso)
	torso.add_child(head)
	head.position=Vector3(0,0.66,0)
	torso.add_child(gun)
	for i in 2:
		var up:=Node3D.new()
		torso.add_child(up)
		upper.append(up)
		var lo:=Node3D.new()
		torso.add_child(lo)
		lower.append(lo)
	var targets:={"Torso":torso,"Head":head,"Thigh_R":legs[0],"Thigh_L":legs[1],"Shin_R":knees[0],"Shin_L":knees[1],"Foot_R":feet[0],"Foot_L":feet[1],"UpperArm_R":upper[0],"UpperArm_L":upper[1],"LowerArm_R":lower[0],"LowerArm_L":lower[1]}
	# Attackers get a cool tint, defenders a warm tan tint, over the same mesh.
	var tint:=Color(0.92,0.99,1.0) if a.team==0 else Color(1.0,0.90,0.80)
	for key in names:
		var n:Node3D=nodes[key]
		n.get_parent().remove_child(n)
		targets[key].add_child(n)
		n.position=Vector3.ZERO
		n.rotation=Vector3.ZERO
		if n is MeshInstance3D:
			for si in n.mesh.get_surface_count():
				var m:Material=n.mesh.surface_get_material(si)
				if m is BaseMaterial3D and m.albedo_texture!=null:
					var mm:BaseMaterial3D=m.duplicate()
					mm.albedo_color=tint
					mm.cull_mode=BaseMaterial3D.CULL_DISABLED
					n.set_surface_override_material(si,mm)
	inst.free()
	# Team armbands on both upper arms, chest and helmet patches.
	for i in 2:
		var band:=Kit.new(upper[i])
		band.tube(Vector3(0,-0.195,0),0.066,0.036,team_color,Vector3.ZERO,14)
		band.flush()
	var k:=Kit.new(torso)
	k.box(Vector3(0,0.385,-0.178),Vector3(0.075,0.03,0.018),team_color,Vector3.ZERO,2)
	k.flush()
	# Carbine, charge pack and muzzle flash work like before.
	k=Kit.new(gun)
	gun_model(k)
	k.flush()
	torso.add_child(pack)
	pack.position=Vector3(0,0.34,0.27)
	k=Kit.new(pack)
	k.box(Vector3(0,0,0),Vector3(0.3,0.32,0.125),Color("e78725"))
	k.box(Vector3(0,0.015,0.07),Vector3(0.19,0.12,0.02),Color("fff5aa"),Vector3.ZERO,2)
	k.box(Vector3(0,0.07,0.0),Vector3(0.31,0.05,0.14),Color("2a2f2c"))
	k.box(Vector3(-0.09,0.15,0.0),Vector3(0.02,0.02,0.02),team_color,Vector3.ZERO,2)
	k.flush()
	torso.add_child(flash)
	k=Kit.new(flash,2)
	k.ell(Vector3.ZERO,Vector3(0.19,0.18,0.42),Color("ffda68"))
	k.ell(Vector3(0,0,-0.08),Vector3(0.1,0.1,0.36),Color("fff6c0"))
	k.flush()
	flash.visible=false
	pose(a,false,false,0.016)
	return true

func dress_procedural(a:Unit):
	var skin:Color=SKIN_TONES[a.idx % SKIN_TONES.size()]
	var cloth:=Color("4f5a4c") if a.team==0 else Color("5d4d40")
	var pants:=Color("39433b") if a.team==0 else Color("443a32")
	var armor:=Color("3b463f") if a.team==0 else Color("56483a")
	var helmet:=Color("46503f") if a.team==0 else Color("55493c")
	var pouch:=Color("6c6a54") if a.team==0 else Color("75604a")
	var dark:=Color("1e2326")
	var glove:=Color("2b302c")
	var boot:=Color("25211d")
	add_child(body)
	body.position=Vector3(0,HIP_Y,0)
	for i in 2:
		var s:=1.0 if i==0 else -1.0
		var leg:=Node3D.new()
		body.add_child(leg)
		leg.position=Vector3(KNEE_X*s,0,0)
		legs.append(leg)
		var k:=Kit.new(leg)
		# Thigh with cargo pocket and a drop holster on the right leg.
		k.pipe(Vector3(0,0.01,0),Vector3(0,-0.21,0),0.098,pants,12)
		k.pipe(Vector3(0,-0.21,0),Vector3(0,-0.42,0),0.083,pants,12)
		k.box(Vector3(s*0.082,-0.22,0.005),Vector3(0.04,0.16,0.135),pants.darkened(0.12))
		k.box(Vector3(s*0.1,-0.22,0.04),Vector3(0.022,0.055,0.15),dark)
		if i==1:
			k.box(Vector3(s*0.105,-0.27,0.0),Vector3(0.05,0.17,0.105),dark)
			k.box(Vector3(s*0.075,-0.155,0.0),Vector3(0.035,0.04,0.19),dark)
			k.box(Vector3(s*0.105,-0.19,0.0),Vector3(0.045,0.025,0.16),pouch)
		k.flush()
		var knee:=Node3D.new()
		leg.add_child(knee)
		knee.position=Vector3(0,-0.43,0)
		knees.append(knee)
		k=Kit.new(knee)
		# Knee pad and shin.
		k.ell(Vector3(0,0.0,-0.02),Vector3(0.145,0.17,0.125),Color("2c3230"))
		k.box(Vector3(0,-0.005,-0.082),Vector3(0.1,0.115,0.04),Color("3a413d"))
		k.pipe(Vector3(0,-0.02,0),Vector3(0,-0.30,0),0.08,pants,12)
		k.pipe(Vector3(0,-0.30,0),Vector3(0,-0.41,0),0.064,pants.darkened(0.08),12)
		k.tube(Vector3(0,-0.34,0),0.072,0.075,boot,Vector3.ZERO,12)
		k.flush()
		var foot:=Node3D.new()
		knee.add_child(foot)
		foot.position=Vector3(0,-0.42,0)
		feet.append(foot)
		k=Kit.new(foot)
		k.box(Vector3(0,-0.04,-0.06),Vector3(0.115,0.105,0.29),boot)
		k.ell(Vector3(0,-0.045,-0.185),Vector3(0.115,0.09,0.115),boot)
		k.box(Vector3(0,-0.078,-0.06),Vector3(0.128,0.032,0.305),dark)
		k.box(Vector3(0,-0.012,-0.115),Vector3(0.095,0.02,0.11),Color("3d342c"))
		for j in 4:
			k.box(Vector3(0,0.004+j*0.012,-0.18+j*0.022),Vector3(0.082,0.006,0.012),Color("5c4d3d"))
		k.flush()
	# Torso and pelvis.
	body.add_child(torso)
	var k:=Kit.new(torso)
	k.ell(Vector3(0,0.02,0),Vector3(0.36,0.26,0.27),pants)
	k.box(Vector3(0,0.1,0),Vector3(0.365,0.07,0.275),Color("232729"))
	k.box(Vector3(0,0.1,-0.142),Vector3(0.06,0.055,0.02),Color("6f756f"))
	for s in [-1,1]:
		k.box(Vector3(0.155*s,0.03,0.055),Vector3(0.075,0.13,0.11),pouch)
		k.box(Vector3(0.13*s,0.03,-0.115),Vector3(0.06,0.11,0.045),pouch.darkened(0.08))
	k.ell(Vector3(0,0.27,0),Vector3(0.365,0.36,0.255),cloth)
	k.ell(Vector3(0,0.47,0),Vector3(0.47,0.33,0.275),cloth)
	k.tube(Vector3(0,0.625,0),0.085,0.11,Color("2a2f2c"),Vector3.ZERO,12)
	# Plate carrier: front and back plates with cummerbund.
	k.box(Vector3(0,0.37,-0.118),Vector3(0.36,0.35,0.09),armor)
	k.box(Vector3(0,0.475,-0.132),Vector3(0.31,0.16,0.055),armor.lightened(0.08))
	k.box(Vector3(0,0.365,0.125),Vector3(0.34,0.37,0.085),armor)
	k.box(Vector3(0,0.49,-0.162),Vector3(0.1,0.035,0.012),team_color,Vector3.ZERO,2)
	for s in [-1,1]:
		k.box(Vector3(0.185*s,0.33,0.01),Vector3(0.045,0.25,0.225),armor.darkened(0.12))
		k.box(Vector3(0.12*s,0.5,-0.165),Vector3(0.06,0.19,0.03),armor.darkened(0.06))
		k.box(Vector3(0.12*s,0.5,0.145),Vector3(0.06,0.19,0.03),armor.darkened(0.06))
		k.bar(Vector3(0.12*s,0.565,-0.12),Vector3(0.12*s,0.565,0.11),0.065,0.035,armor.darkened(0.04))
	for x in [-0.108,0,0.108]:
		k.box(Vector3(x,0.24,-0.18),Vector3(0.095,0.17,0.062),pouch)
		k.box(Vector3(x,0.305,-0.2),Vector3(0.1,0.05,0.04),pouch.darkened(0.14))
		k.box(Vector3(x,0.335,-0.18),Vector3(0.062,0.07,0.03),Color("2b2f31"))
		k.box(Vector3(x,0.155,-0.205),Vector3(0.018,0.02,0.02),Color("8a8f88"))
	# Radio and antenna on the left chest.
	k.box(Vector3(-0.155,0.405,-0.178),Vector3(0.06,0.13,0.048),dark)
	k.box(Vector3(-0.155,0.425,-0.205),Vector3(0.045,0.06,0.012),Color("394246"))
	k.pipe(Vector3(-0.168,0.47,-0.175),Vector3(-0.185,0.7,-0.13),0.007,dark,8)
	# Hydration pack on the back.
	k.box(Vector3(0,0.38,0.2),Vector3(0.27,0.3,0.11),pouch.darkened(0.16))
	k.box(Vector3(0,0.46,0.255),Vector3(0.18,0.08,0.02),pouch)
	for s in [-1,1]:
		k.box(Vector3(0.09*s,0.52,0.165),Vector3(0.035,0.12,0.075),dark)
	k.pipe(Vector3(0.11,0.58,0.155),Vector3(0.15,0.48,-0.175),0.008,dark,8)
	k.flush()
	# Head pivot at the collar.
	torso.add_child(head)
	head.position=Vector3(0,0.66,0)
	k=Kit.new(head)
	k.tube(Vector3(0,0.02,0),0.058,0.1,skin.darkened(0.08),Vector3.ZERO,12)
	k.ell(Vector3(0,0.125,0),Vector3(0.192,0.235,0.21),skin)
	k.ell(Vector3(0,0.075,0.02),Vector3(0.185,0.2,0.2),Color("2a2f2c"))
	k.ell(Vector3(0,0.045,-0.04),Vector3(0.15,0.115,0.165),skin)
	k.ell(Vector3(0,0.094,-0.108),Vector3(0.036,0.055,0.045),skin.darkened(0.05))
	for s in [-1,1]:
		k.ell(Vector3(0.1*s,0.105,0.005),Vector3(0.03,0.06,0.042),skin.darkened(0.06))
		k.ell(Vector3(0.042*s,0.127,-0.087),Vector3(0.027,0.011,0.016),Color("ddd5c8"))
		k.ell(Vector3(0.041*s,0.127,-0.096),Vector3(0.011,0.011,0.009),Color("2b1f14"))
		k.box(Vector3(0.043*s,0.134,-0.09),Vector3(0.033,0.009,0.016),skin.darkened(0.15))
		k.box(Vector3(0.045*s,0.15,-0.088),Vector3(0.052,0.01,0.02),Color("2c2018"))
	k.box(Vector3(0,0.02,-0.092),Vector3(0.052,0.013,0.028),Color("6e3a35"))
	if a.idx % 3 == 0:
		k.ell(Vector3(0,0.035,-0.015),Vector3(0.172,0.135,0.185),Color("35271d"))
		k.ell(Vector3(0,0.062,-0.062),Vector3(0.145,0.1,0.135),Color("3a2b20"))
		k.ell(Vector3(0,0.085,-0.095),Vector3(0.034,0.045,0.04),skin.darkened(0.08))
	# High-cut helmet with rails, NVG mount and goggles stowed on the brow.
	k.ell(Vector3(0,0.208,0.008),Vector3(0.248,0.205,0.268),helmet)
	k.box(Vector3(0,0.168,0.0),Vector3(0.246,0.04,0.262),helmet.darkened(0.16))
	k.box(Vector3(0,0.196,-0.098),Vector3(0.2,0.05,0.06),helmet.darkened(0.08))
	for s in [-1,1]:
		k.box(Vector3(0.118*s,0.178,-0.015),Vector3(0.022,0.036,0.165),dark)
		k.box(Vector3(0.128*s,0.178,-0.01),Vector3(0.008,0.02,0.11),Color("6f756f"))
		k.bar(Vector3(0.095*s,0.145,0.0),Vector3(0.062*s,-0.005,-0.02),0.018,0.012,dark)
		k.box(Vector3(0.07*s,0.207,0.06),Vector3(0.03,0.02,0.055),armor.lightened(0.12))
	k.box(Vector3(0,0.228,-0.13),Vector3(0.058,0.055,0.032),dark)
	k.box(Vector3(0,0.228,-0.148),Vector3(0.036,0.036,0.012),Color("596066"))
	k.box(Vector3(0,0.185,-0.13),Vector3(0.175,0.05,0.036),dark)
	k.box(Vector3(0,0.185,-0.15),Vector3(0.145,0.032,0.01),Color("1e3440"),Vector3.ZERO,5)
	k.box(Vector3(0.07,0.255,0.02),Vector3(0.03,0.008,0.04),team_color,Vector3.ZERO,2)
	k.flush()
	# Gun node: a realistic carbine built around the receiver origin.
	torso.add_child(gun)
	k=Kit.new(gun)
	gun_model(k)
	k.flush()
	# Arms: independent upper and lower segment nodes solved to the weapon.
	for i in 2:
		var up:=Node3D.new()
		torso.add_child(up)
		upper.append(up)
		var s:=1.0 if i==0 else -1.0
		k=Kit.new(up)
		k.ell(Vector3(0,0.0,0),Vector3(0.155,0.15,0.165),armor.lightened(0.06))
		k.pipe(Vector3(0,-0.03,0),Vector3(0,-0.29,0),0.065,cloth,12)
		k.tube(Vector3(0,-0.165,0),0.068,0.04,team_color,Vector3.ZERO,12)
		k.ell(Vector3(0,-0.29,0),Vector3(0.12,0.125,0.125),Color("2c3230"))
		k.flush()
		var lo:=Node3D.new()
		torso.add_child(lo)
		lower.append(lo)
		k=Kit.new(lo)
		k.pipe(Vector3(0,0.005,0),Vector3(0,-0.1,0),0.058,cloth,12)
		k.pipe(Vector3(0,-0.1,0),Vector3(0,-0.25,0),0.05,glove,12)
		k.tube(Vector3(0,-0.1,0),0.061,0.04,glove.darkened(0.12),Vector3.ZERO,12)
		k.ell(Vector3(0,-0.31,0),Vector3(0.088,0.13,0.105),glove)
		k.box(Vector3(0,-0.318,-0.035),Vector3(0.09,0.045,0.055),Color("3a403a"))
		k.ell(Vector3(0.012,-0.275,0.04),Vector3(0.045,0.075,0.045),glove)
		k.flush()
	# Planted charge pack (only shown on the carrier).
	torso.add_child(pack)
	pack.position=Vector3(0,0.34,0.27)
	k=Kit.new(pack)
	k.box(Vector3(0,0,0),Vector3(0.3,0.32,0.125),Color("e78725"))
	k.box(Vector3(0,0.015,0.07),Vector3(0.19,0.12,0.02),Color("fff5aa"),Vector3.ZERO,2)
	k.box(Vector3(0,0.07,0.0),Vector3(0.31,0.05,0.14),Color("2a2f2c"))
	k.box(Vector3(-0.09,0.15,0.0),Vector3(0.02,0.02,0.02),team_color,Vector3.ZERO,2)
	k.flush()
	# Muzzle flash.
	torso.add_child(flash)
	k=Kit.new(flash,2)
	k.ell(Vector3.ZERO,Vector3(0.19,0.18,0.42),Color("ffda68"))
	k.ell(Vector3(0,0,-0.08),Vector3(0.1,0.1,0.36),Color("fff6c0"))
	k.flush()
	flash.visible=false
	pose(a,false,false,0.016)

func gun_model(k:Kit):
	var metal:=Color("22282a")
	var dark:=Color("14181a")
	var steel:=Color("4b5559")
	var furniture:=Color("2f3b35") if shoulder.g>shoulder.r else Color("3b342c")
	# Receiver, rail, handguard.
	k.box(Vector3(0,0,0.06),Vector3(0.058,0.088,0.3),metal)
	k.box(Vector3(0,0.05,0.05),Vector3(0.05,0.02,0.4),dark)
	for j in 17:
		k.box(Vector3(0,0.062,0.215-j*0.022),Vector3(0.056,0.012,0.012),metal.darkened(0.15))
	k.box(Vector3(0,0.004,-0.23),Vector3(0.058,0.064,0.27),furniture)
	for j in 6:
		k.box(Vector3(0.031,0.018,-0.12-j*0.036),Vector3(0.008,0.018,0.026),dark)
		k.box(Vector3(-0.031,0.018,-0.12-j*0.036),Vector3(0.008,0.018,0.026),dark)
	k.box(Vector3(0,-0.03,-0.23),Vector3(0.05,0.02,0.25),dark)
	# Stock and butt pad.
	k.box(Vector3(0,-0.002,0.27),Vector3(0.046,0.082,0.16),furniture)
	k.box(Vector3(0,-0.025,0.352),Vector3(0.052,0.125,0.028),dark)
	k.box(Vector3(0,0.03,0.27),Vector3(0.036,0.03,0.12),furniture.lightened(0.06))
	# Pistol grip, trigger guard, magazine.
	k.pipe(Vector3(0,-0.05,0.1),Vector3(0,-0.155,0.135),0.02,dark,10)
	k.box(Vector3(0,-0.115,0.128),Vector3(0.042,0.1,0.055),furniture,Vector3(-0.26,0,0))
	k.box(Vector3(0,-0.045,0.085),Vector3(0.046,0.012,0.075),dark)
	k.box(Vector3(0,-0.13,0.0),Vector3(0.044,0.16,0.078),dark,Vector3(0.1,0,0))
	k.box(Vector3(0,-0.205,-0.005),Vector3(0.048,0.02,0.082),steel,Vector3(0.1,0,0))
	# Barrel, gas block and muzzle brake.
	k.pipe(Vector3(0,0.008,-0.36),Vector3(0,0.008,-0.585),0.013,dark,10)
	k.box(Vector3(0,0.012,-0.4),Vector3(0.03,0.048,0.035),steel)
	k.pipe(Vector3(0,0.008,-0.585),Vector3(0,0.008,-0.625),0.022,steel,10)
	for j in 3:
		k.tube(Vector3(0,0.008,-0.59-j*0.011),0.024,0.005,dark,X*PI*0.5,10)
	# Ejection port, forward assist, charging handle.
	k.box(Vector3(0.03,0.015,0.035),Vector3(0.008,0.022,0.075),steel)
	k.box(Vector3(0.033,0.024,0.0),Vector3(0.012,0.012,0.028),dark)
	k.box(Vector3(-0.03,0.02,0.08),Vector3(0.01,0.03,0.02),dark)
	k.box(Vector3(0,0.03,0.205),Vector3(0.07,0.014,0.03),steel)
	# Optic with mount base and lens tint.
	k.box(Vector3(0,0.075,0.02),Vector3(0.04,0.03,0.13),dark)
	k.pipe(Vector3(0,0.108,-0.045),Vector3(0,0.108,0.085),0.032,dark,12)
	k.tube(Vector3(0,0.108,-0.048),0.035,0.014,steel,X*PI*0.5,12)
	k.tube(Vector3(0,0.108,0.087),0.034,0.008,Color("3a6d7a"),X*PI*0.5,12)
	k.box(Vector3(0,0.142,0.02),Vector3(0.022,0.022,0.03),dark)
	k.box(Vector3(0,0.095,-0.15),Vector3(0.012,0.045,0.02),dark)
	k.box(Vector3(0,0.122,-0.15),Vector3(0.007,0.008,0.012),Color("57ffcc"),Vector3.ZERO,2)

func solve_arm(i:int,target:Vector3,pole:Vector3):
	var s:=1.0 if i==0 else -1.0
	var origin:=Vector3(SH_X*s,SH_Y,0)
	var d:=target-origin
	var dist:=clampf(d.length(),absf(L1-L2)+0.01,L1+L2-0.005)
	var u:=d.normalized()
	var a:=(L1*L1-L2*L2+dist*dist)/(2*dist)
	var h:=sqrt(maxf(0.0,L1*L1-a*a))
	var p:=pole-u*pole.dot(u)
	if p.length()<0.01: p=Vector3(s,0,0)
	p=p.normalized()
	var elbow:=origin+u*a+p*h
	var wrist:=origin+u*dist
	for pair in [[upper[i],origin,elbow],[lower[i],elbow,wrist]]:
		var n:Node3D=pair[0]
		var dir:Vector3=(pair[2]-pair[1]).normalized()
		n.position=pair[1]
		n.basis=Basis(Quaternion(Vector3.UP,-dir))

func pose(a:Unit,has_pack:bool,hidden:bool,dt:=1.0/60.0):
	visible=not hidden
	if not visible: return
	clock+=dt
	var fall:=a.fall
	var topple:=smoothstep(0.25,1.0,fall)
	position=a.point()-Y*topple*0.05
	rotation=Vector3(topple*1.42,atan2(-a.facing.x,-a.facing.y),topple*0.2)
	var speed:=a.vel.length()
	var stride:=clampf(speed/4.6,0.0,1.0)
	var sprint:=clampf((speed-4.2)/1.6,0.0,1.0)
	var phase:=a.walk_phase
	# Stance blends: tactical squat, one-knee kneel for the objective,
	# and the knee buckle that starts a death collapse.
	var kneel_target:=1.0 if (a.interaction>0.0 and a.alive) else 0.0
	kneel_blend=lerpf(kneel_blend,kneel_target,1.0-exp(-dt*9.0))
	var kneel:=kneel_blend
	var squat:=clampf(a.crouch,0.0,1.0)
	var buckle:=sin(clampf(fall/0.55,0.0,1.0)*PI*0.5)*0.72
	squat=clampf(maxf(squat,buckle),0.0,1.0)*(1.0-kneel)
	var gait:=1.0-squat
	# Landing detection.
	if prev_lift>0.05 and a.lift<=0.01:
		land_dip=clampf(prev_lift*0.6,0.0,0.12)
	prev_lift=a.lift
	land_dip=move_toward(land_dip,0.0,dt*0.15)
	var bob:=absf(cos(phase))*0.028*stride*gait*(1.0-kneel)+0.004*sin(phase*2.0)*gait
	body.position=Vector3(0,HIP_Y-0.383*squat-0.45*kneel+bob-land_dip,0)
	# Weapon state blends: shouldered aim, low ready and across-body sprint carry.
	var firing:=a.alive and (a.flash>0.02 or a.recoil>0.6)
	var target_aim:=1.0 if (a.alive and (a.aim_id>=0 or firing)) else 0.0
	aim_blend=lerpf(aim_blend,target_aim,1.0-exp(-dt*(22.0 if target_aim>aim_blend else 9.0)))
	if not a.alive: aim_blend=lerpf(aim_blend,0.0,1.0-exp(-dt*14.0))
	var aim:=aim_blend
	var reloading:=a.reload_time>0.0 and a.alive
	var rl:=clampf(1.0-a.reload_time/float(Gear.STOCK[a.gun][6]),0.0,1.0) if reloading else 0.0
	var lift:=sin(PI*clampf(rl*1.08,0.0,1.0)) if reloading else 0.0
	var reach:=smoothstep(0.06,0.34,rl)*(1.0-smoothstep(0.62,0.95,rl)) if reloading else 0.0
	var pull:=sin(PI*clampf((rl-0.36)/0.34,0.0,1.0))*reach
	# Sprint carry: weapon lowered across the body unless a shot is coming.
	var carry_target:=1.0 if (a.alive and sprint>0.45 and target_aim<0.5 and not reloading and squat<0.15 and kneel<0.15) else 0.0
	sprint_blend=lerpf(sprint_blend,carry_target,1.0-exp(-dt*9.0))
	var carry:=sprint_blend
	# Legs: hip swing, knee drive, heel-to-toe plant and stance overrides.
	for i in 2:
		var s:=1.0 if i==0 else -1.0
		var ph:=phase if i==0 else phase+PI
		var amp:=0.42*stride+0.28*sprint
		var hip:=sin(ph)*amp
		var flex:=stride*(0.18+0.95*maxf(0.0,sin(ph+0.85)))+sprint*0.42*maxf(0.0,sin(ph+0.5))
		var plant:=stride*(0.20*maxf(0.0,sin(ph))-0.38*maxf(0.0,-sin(ph)))*gait*(1.0-kneel)
		# True squat: thighs near horizontal, shins vertical, feet flat.
		hip=lerp(hip,1.46,squat)
		flex=lerp(flex,1.46,squat)
		# One-knee kneel: right knee down, left foot planted forward.
		var hip_k:=0.25 if i==0 else 1.35
		var flex_k:=1.82 if i==0 else 2.105
		var plant_k:=-0.18 if i==0 else 0.0
		hip=lerp(hip,hip_k,kneel)
		flex=lerp(flex,flex_k,kneel)
		plant=lerp(plant,plant_k,kneel)
		legs[i].rotation.x=hip
		knees[i].rotation.x=-flex
		feet[i].rotation.x=-(hip-flex)+plant
		legs[i].rotation.z=(0.03+0.07*squat+0.05*kneel)*s
	# Torso lean, twist, hit flinch and collapse.
	var flinch:=a.hurt
	# Weight shift and strafe lean based on velocity relative to facing.
	var facing_angle:=atan2(-a.facing.x,-a.facing.y)
	var vel_local:=a.vel.rotated(-facing_angle)
	var strafe_lean:=clampf(vel_local.x*0.05,-0.10,0.10)
	var forward_lean:=clampf(-vel_local.y*0.04,-0.08,0.08)
	# Breathing: slow sway.
	var breath:=sin(clock*0.7+float(a.idx)*1.3)*0.015*clampf(1.0-stride*0.6,0.2,1.0)
	var lean:=-0.07*stride*gait-0.20*sprint*gait-0.28*squat-0.36*kneel+0.22*flinch+0.14*topple+forward_lean+breath
	var twist:=sin(phase)*0.08*stride*gait+0.16*flinch*sin(float(a.idx)*2.3+0.7)+strafe_lean*0.5
	var roll:=sin(phase)*0.045*stride*gait+0.20*flinch*sin(float(a.idx)*1.7+2.1)+strafe_lean
	torso.rotation=Vector3(lean,twist,roll)
	# Head: level horizon, down on the stock when aiming, slow scan when idle.
	var scan:=sin(clock*0.55+float(a.idx)*1.37)*0.36*clampf(1.0-stride*1.6,0.0,1.0)*(1.0-aim)*(1.0-kneel)
	head.rotation=Vector3(-lean*0.85-0.12*aim+0.03*stride+0.10*flinch-0.10*kneel-0.18*lift,-sin(phase)*0.04*stride*gait+scan,-roll*0.65)
	# Gun: low ready, shouldered aim, sprint carry and reload lift.
	var kick:=minf(a.recoil,2.0)
	var ready_pos:=Vector3(0.13,0.36,-0.2)
	var aim_pos:=Vector3(0.125,0.605,-0.2)
	var ready_rot:=Vector3(-0.45,0.25,0.10)
	var aim_rot:=Vector3(0.0,-0.02,0.0)
	var g_pos:=ready_pos.lerp(aim_pos,aim)
	var g_rot:=ready_rot.lerp(aim_rot,aim)
	var low:=maxf(carry,0.85*kneel)
	g_pos=g_pos.lerp(Vector3(0.22,0.16,-0.02),low)
	g_rot=g_rot.lerp(Vector3(-0.66,0.5,-0.3),low)
	g_pos+=Vector3(0,0.006+0.012*kick,0.022*kick)
	g_rot.x+=0.04*kick
	g_pos+=Vector3(-0.015,-0.10,0.01)*lift
	g_rot+=Vector3(0.52,0.22,0.30)*lift
	if squat>0.05 and aim<0.2:
		g_pos+=Vector3(0,-0.04,0.01)*squat
		g_rot.x-=0.14*squat
	var gx:=Transform3D(Basis.from_euler(g_rot),g_pos)
	gun.transform=gx
	flash.position=gx*MUZZLE
	flash.visible=a.flash>0.015 and a.alive
	if flash.visible:
		flash.rotation.z=randf()*TAU
		flash.scale=Vector3.ONE*randf_range(0.85,1.2)
	# Arms: two-bone IK to grip and handguard. The support hand leaves for the
	# magazine during reloads, both hands work the objective when kneeling,
	# and the free arm pumps during the sprint carry.
	var right_target:=gx*GRIP+Vector3(0,-0.01,0.015)
	var left_target:=gx*HANDGUARD
	if reloading:
		left_target=left_target.lerp(gx*Vector3(-0.015,-0.255-pull*0.10,0.02),reach)
	var carry_arm:=clampf(carry-kneel,0.0,1.0)
	if carry_arm>0.01:
		var pump:=Vector3(-0.25,0.30+0.03*absf(sin(phase)),-0.02-0.24*sin(phase))
		left_target=left_target.lerp(pump,carry_arm)
	if kneel>0.01:
		var work:=a.interaction*8.0
		var obj_r:=Vector3(0.11,0.16+0.035*sin(work),-0.34+0.03*cos(work))
		var obj_l:=Vector3(-0.11,0.14+0.035*sin(work+2.0),-0.35+0.03*cos(work+1.0))
		right_target=right_target.lerp(obj_r,kneel)
		left_target=left_target.lerp(obj_l,kneel)
	solve_arm(0,right_target,Vector3(1.0,-0.9,0.4))
	solve_arm(1,left_target,Vector3(-1.0,-0.9,0.2))
	# Planted charge pack.
	pack.visible=has_pack
	if has_pack: pack.position=Vector3(0,0.34,0.27)
