extends Node3D
## Dedicated near-field render layer. Motion follows the player's footsteps,
## shoulder, handling and recoil, independent of the world camera's zoom.
## Weapons are built as real parts (receivers, rails, handguards, barrels,
## optics, magazines); both hands are gloved and attached to grip and forend.
const Gear := preload("res://src/gear.gd")
const Kit := preload("res://src/kit.gd")
const BLACK:=Color("101315")
const METAL:=Color("242a2d")
const STEEL:=Color("5c676c")
const EDGE:=Color("97a3a8")
const POLY:=Color("2c312d")
const GLOVE:=Color("262c29")
const CUFF:=Color("1b1f1d")
const SLEEVE:=Color("4f5849")
const MINT:=Color("57ffcc")
const LIGHT:=Color("dfe6e3")
const AIM_Y:=0.112
const HG_AIM_Y:=0.056
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const HALF:=PI*0.5
var k:Kit
var id:=-1
var paint:Color
var accent:Color
var optic:=false
var muzzle:Node3D
var tip:=0.0
var left_arm:Node3D
var body:Node3D
var mag:Node3D
var grip:=0.0
var hz:=0.0
var reach_z:=0.0
var last_yaw:=0.0
var last_pitch:=0.0
var sway:=Vector2.ZERO
var breath_phase:=0.0
var rng:=RandomNumberGenerator.new()

func change(item:int):
	if id==item: return
	for n in get_children():
		remove_child(n)
		n.queue_free()
	id=item
	var raw:Color=Color(["d63738","40758c","178c92","dc8637","197883","bd363c","b76833","476471","d68519","e32636","248a87","e94735","c88638","375b72","cb3732","ab893b"][id])
	paint=raw.lerp(Color("262b2c"),0.5).darkened(0.22)
	accent=raw.lerp(Color("d8dedb"),0.12)
	optic = id in [12,13,14]
	body=Node3D.new()
	add_child(body)
	k = Kit.new(body,1,2)
	if id<4: handgun()
	else: long_gun()
	right_hand()
	k.flush()
	mag=Node3D.new()
	add_child(mag)
	k=Kit.new(mag,1,2)
	build_mag()
	k.flush()
	left_arm=Node3D.new()
	add_child(left_arm)
	k=Kit.new(left_arm,0,2)
	hands()
	k.flush()
	muzzle=Node3D.new()
	add_child(muzzle)
	muzzle.position=Vector3(0,0,-tip)
	k=Kit.new(muzzle,2,2)
	k.ell(Vector3(0,0,-0.05),Vector3(0.062,0.064,0.19),Color("fff6b5"))
	for j in 7:
		var a:=TAU*j/7
		k.bar(Vector3.ZERO,Vector3(cos(a)*0.075,sin(a)*0.075,-0.11),0.016,0.010,Color("ffb24c"))
	k.flush()
	muzzle.visible=false
	k=null

func ring(kit:Kit,y:float,z:float,r:float,depth:float,t:float,c:Color,n:=20):
	for j in n:
		var a:=TAU*j/n
		kit.box(Vector3(sin(a)*r,y+cos(a)*r,z),Vector3(r*TAU/n*1.3,t,depth),c,-Z*a)

func long_gun():
	var smg:=id in [4,5]
	var shotgun:=id in [6,7]
	var lmg:=id==15
	var scoped:=optic
	var hand_len:=0.18 if smg else (0.24 if shotgun else (0.34 if scoped else (0.32 if lmg else 0.30)))
	if id==14: hand_len=0.36
	var extra:=0.10 if smg else (0.10 if shotgun else (0.13 if not scoped and not lmg else 0.15))
	if id==12: extra=0.20
	elif id==13: extra=0.24
	elif id==14: extra=0.28
	var device:=0.05
	if scoped or lmg: device=0.15
	tip=0.10+hand_len+extra+device
	hz=-0.10-hand_len+0.085
	reach_z=-0.06-hz
	# Upper and lower receiver with side panels.
	k.box(Vector3(0,0.018,0.0),Vector3(0.058,0.056,0.225),METAL)
	k.box(Vector3(0,0.049,0.005),Vector3(0.022,0.012,0.42),METAL)
	for j in 21:
		k.box(Vector3(0,0.0575,0.115-j*0.02),Vector3(0.025,0.007,0.011),BLACK)
	k.box(Vector3(0,-0.028,0.02),Vector3(0.056,0.05,0.18),METAL)
	k.box(Vector3(0.0295,0.018,0.02),Vector3(0.003,0.028,0.13),paint)
	k.box(Vector3(-0.0295,0.018,0.02),Vector3(0.003,0.028,0.13),paint)
	k.box(Vector3(0,0.006,0.085),Vector3(0.059,0.022,0.05),BLACK)
	# Ejection port, bolt, open dust cover and forward assist on the right.
	k.box(Vector3(0.030,0.026,0.025),Vector3(0.006,0.022,0.062),BLACK)
	k.box(Vector3(0.0315,0.023,0.018),Vector3(0.004,0.015,0.034),STEEL)
	k.box(Vector3(0.036,0.008,0.025),Vector3(0.004,0.030,0.062),METAL,Vector3(0,0,0.62))
	k.box(Vector3(0.033,0.032,0.060),Vector3(0.010,0.014,0.016),METAL,Vector3(0.3,0.4,0))
	k.pipe(Vector3(0.034,0.034,0.085),Vector3(0.050,0.040,0.104),0.008,STEEL,10)
	k.tube(Vector3(0.051,0.040,0.105),0.011,0.014,BLACK,Vector3(0.55,-0.7,0),10)
	# Charging handle, selector and pinned trigger group.
	k.box(Vector3(0,0.047,0.118),Vector3(0.064,0.012,0.022),BLACK)
	k.box(Vector3(0.038,0.047,0.112),Vector3(0.013,0.019,0.026),BLACK)
	k.tube(Vector3(-0.030,-0.028,0.075),0.009,0.008,STEEL,X*HALF,10)
	k.box(Vector3(-0.038,-0.034,0.068),Vector3(0.004,0.010,0.028),BLACK,Vector3(0.6,0,0))
	k.box(Vector3(0,-0.070,0.048),Vector3(0.020,0.007,0.075),METAL)
	k.box(Vector3(0,-0.056,0.088),Vector3(0.020,0.030,0.007),METAL)
	k.pipe(Vector3(0,-0.038,0.050),Vector3(0,-0.064,0.055),0.004,STEEL,8)
	# Buffer tube and adjustable stock.
	var tube_end:=0.20 if smg else 0.235
	k.pipe(Vector3(0,0.026,0.10),Vector3(0,0.026,tube_end),0.016,BLACK,12)
	var stock_z:=tube_end+0.03
	var stock_len:=0.10 if smg else 0.135
	k.box(Vector3(0,0.002,stock_z),Vector3(0.042,0.098,stock_len),paint)
	k.box(Vector3(0,0.014,stock_z),Vector3(0.046,0.030,stock_len*0.8),POLY)
	k.box(Vector3(0,0.002,stock_z+stock_len/2+0.008),Vector3(0.048,0.118,0.020),BLACK)
	k.box(Vector3(0,-0.055,stock_z),Vector3(0.030,0.012,stock_len*0.7),BLACK)
	k.tube(Vector3(0.023,0.020,stock_z),0.010,0.020,STEEL,Z*HALF,10)
	# Pistol grip with tag ring and stipple lines.
	k.box(Vector3(0,-0.094,0.090),Vector3(0.034,0.098,0.042),POLY,Vector3(-0.32,0,0))
	k.box(Vector3(0,-0.132,0.105),Vector3(0.036,0.010,0.044),accent,Vector3(-0.32,0,0))
	for j in 4:
		k.box(Vector3(0,-0.066-j*0.02,0.076+j*0.006),Vector3(0.036,0.006,0.044),BLACK,Vector3(-0.32,0,0))
	# Handguard: shell, lower polymer, top rail, M-LOK slots and accent line.
	var mid:=-0.10-hand_len/2
	k.box(Vector3(0,0.014,mid),Vector3(0.050,0.054,hand_len),paint)
	k.box(Vector3(0,0.010,mid),Vector3(0.054,0.018,hand_len*0.94),POLY)
	k.box(Vector3(0,0.0445,mid),Vector3(0.023,0.008,hand_len),METAL)
	for j in int(hand_len/0.04):
		k.box(Vector3(0,0.0505,-0.115-j*0.04),Vector3(0.025,0.006,0.016),BLACK)
	for s in [-1,1]:
		for j in int(hand_len/0.065):
			k.box(Vector3(0.026*s,0.026,-0.135-j*0.065),Vector3(0.004,0.012,0.040),BLACK)
			k.box(Vector3(0.026*s,-0.002,-0.135-j*0.065),Vector3(0.004,0.012,0.040),BLACK)
		k.box(Vector3(0.0268*s,0.044,mid),Vector3(0.003,0.006,hand_len),accent)
	# Barrel, gas block and gas tube.
	var front:=-0.10-hand_len
	var barrel_r:=0.011 if smg else (0.016 if shotgun else (0.014 if lmg else 0.011))
	var barrel_end:=-tip+device
	k.pipe(Vector3(0,0,front+0.01),Vector3(0,0,barrel_end),barrel_r,METAL,12)
	k.box(Vector3(0,0.020,front-0.07),Vector3(0.028,0.044,0.028),METAL)
	k.pipe(Vector3(0,0.006,front+0.09),Vector3(0,0.006,front-0.10),0.004,BLACK,6)
	if shotgun:
		k.pipe(Vector3(0,-0.022,front),Vector3(0,-0.022,-tip+0.03),0.013,BLACK,12)
		k.box(Vector3(0,-0.026,-tip+0.035),Vector3(0.030,0.030,0.020),STEEL)
		k.box(Vector3(0,-0.006,hz),Vector3(0.052,0.048,0.125),paint)
		for j in 6:
			k.box(Vector3(0,-0.006,hz-0.05+j*0.02),Vector3(0.055,0.040,0.006),BLACK)
	# Muzzle device or suppressor, with ports and crown.
	if device>0.1:
		k.tube(Vector3(0,0,(barrel_end-tip-device*0.92)/2),0.024,device*0.94,METAL,X*HALF,16)
		k.tube(Vector3(0,0,-tip+device*0.09),0.025,0.010,BLACK,X*HALF,16)
		k.tube(Vector3(0,0,barrel_end+0.012),0.0255,0.012,STEEL,X*HALF,16)
	else:
		k.tube(Vector3(0,0,-tip+device/2),0.017,device,METAL,X*HALF,14)
		k.tube(Vector3(0,0,-tip),0.014,0.010,STEEL,X*HALF,14)
		for j in 3:
			k.tube(Vector3(0,0,-tip+0.014+j*0.011),0.0185,0.005,BLACK,X*HALF,14)
	# LMG box magazine, folded bipod and carry handle.
	if lmg:
		k.box(Vector3(0,-0.095,-0.05),Vector3(0.062,0.145,0.10),paint)
		k.box(Vector3(0,-0.030,-0.05),Vector3(0.066,0.020,0.104),BLACK)
		k.box(Vector3(0,-0.172,-0.05),Vector3(0.068,0.012,0.106),accent)
		for s in [-1,1]:
			k.pipe(Vector3(0.020*s,-0.020,front-0.06),Vector3(0.035*s,-0.030,front+0.02),0.008,METAL,8)
			k.pipe(Vector3(0.035*s,-0.030,front+0.02),Vector3(0.035*s,-0.24,front+0.08),0.008,METAL,8)
			k.ell(Vector3(0.035*s,-0.245,front+0.08),Vector3(0.022,0.022,0.022),BLACK)
		k.bar(Vector3(0,0.075,-0.02),Vector3(0,0.085,-0.22),0.014,0.012,METAL)
	# Backup sights and optic.
	k.box(Vector3(0,0.066,0.070),Vector3(0.030,0.012,0.024),BLACK)
	k.box(Vector3(0,0.072,front+0.025),Vector3(0.022,0.012,0.028),BLACK)
	if scoped: scope(k)
	else: red_dot(k)
	k.label("[ "+Gear.label(id).to_upper()+" ]",Vector3(-0.0305,0.021,0.02),0.011,LIGHT,-Y*HALF,false)

func red_dot(kit:Kit):
	# Compact red dot on a riser. The glass ring is open on the aim axis.
	kit.box(Vector3(0,0.070,-0.02),Vector3(0.030,0.016,0.085),BLACK)
	kit.box(Vector3(0,0.088,-0.02),Vector3(0.022,0.024,0.040),METAL)
	kit.tube(Vector3(0.020,0.098,-0.02),0.007,0.012,STEEL,Z*HALF,10)
	kit.tube(Vector3(0,0.133,-0.02),0.007,0.010,STEEL,Vector3.ZERO,10)
	ring(kit,AIM_Y,-0.02,0.022,0.052,0.008,BLACK,18)
	ring(kit,AIM_Y,-0.046,0.0225,0.004,0.004,STEEL,18)
	ring(kit,AIM_Y,0.006,0.0225,0.004,0.004,STEEL,18)

func scope(kit:Kit):
	# Long range scope: hollow tube sections keep the sight picture open.
	kit.box(Vector3(0,0.068,-0.02),Vector3(0.032,0.016,0.16),BLACK)
	for z in [-0.075,0.035]:
		kit.box(Vector3(0,0.082,z),Vector3(0.036,0.050,0.018),BLACK)
		kit.tube(Vector3(0.020,0.092,z),0.005,0.010,STEEL,Z*HALF,8)
	ring(kit,AIM_Y,0.058,0.030,0.052,0.010,METAL,24)
	ring(kit,AIM_Y,0.094,0.032,0.014,0.010,BLACK,24)
	ring(kit,AIM_Y,-0.012,0.0225,0.098,0.008,METAL,24)
	ring(kit,AIM_Y,-0.104,0.026,0.090,0.010,METAL,24)
	ring(kit,AIM_Y,-0.156,0.034,0.014,0.010,BLACK,26)
	ring(kit,AIM_Y,-0.146,0.034,0.008,0.006,STEEL,26)
	ring(kit,AIM_Y,0.086,0.0315,0.004,0.003,Color("2e5f6e"),24)
	kit.tube(Vector3(0,AIM_Y+0.028,-0.02),0.009,0.018,BLACK,Vector3.ZERO,12)
	kit.tube(Vector3(0,AIM_Y+0.039,-0.02),0.006,0.006,STEEL,Vector3.ZERO,10)
	kit.tube(Vector3(0.026,AIM_Y,-0.02),0.009,0.018,BLACK,Z*HALF,12)
	kit.tube(Vector3(0.037,AIM_Y,-0.02),0.006,0.006,STEEL,Z*HALF,10)

func handgun():
	var revolver:=id==3
	tip=0.205 if revolver else (0.235 if id==2 else 0.195)
	# Frame with accessory rail and trigger guard.
	k.box(Vector3(0,-0.006,-0.02),Vector3(0.028,0.026,0.135),POLY)
	k.box(Vector3(0,0.006,-0.02),Vector3(0.029,0.010,0.16),METAL)
	k.box(Vector3(0,-0.020,-0.075),Vector3(0.026,0.014,0.085),POLY)
	for j in 3:
		k.box(Vector3(0,-0.026,-0.045-j*0.022),Vector3(0.027,0.006,0.012),BLACK)
	k.box(Vector3(0,-0.048,0.016),Vector3(0.020,0.006,0.072),POLY,Vector3(-0.18,0,0))
	k.box(Vector3(0,-0.030,0.052),Vector3(0.020,0.030,0.006),POLY)
	k.pipe(Vector3(0,-0.012,0.022),Vector3(0,-0.040,0.028),0.004,STEEL,8)
	# Grip with textured panels and accent base plate.
	k.box(Vector3(0,-0.074,0.048),Vector3(0.030,0.100,0.046),POLY,Vector3(-0.26,0,0))
	k.box(Vector3(0,-0.097,0.056),Vector3(0.032,0.062,0.050),BLACK,Vector3(-0.26,0,0))
	for j in 4:
		for s in [-1,1]:
			k.box(Vector3(0.016*s,-0.062-j*0.016,0.041+j*0.004),Vector3(0.003,0.008,0.036),Color("3a403c"),Vector3(-0.26,0,0))
	k.box(Vector3(0,-0.122,0.071),Vector3(0.034,0.010,0.050),accent,Vector3(-0.26,0,0))
	if revolver:
		# Revolver frame, fluted cylinder, barrel and hammer.
		k.box(Vector3(0,0.024,-0.015),Vector3(0.030,0.040,0.115),METAL)
		k.tube(Vector3(0,0.030,-0.050),0.027,0.062,METAL,Z*HALF,16)
		for j in 6:
			var a:=TAU*j/6
			k.box(Vector3(sin(a)*0.0265,0.030+cos(a)*0.0265,-0.050),Vector3(0.008,0.008,0.044),BLACK,-Z*a)
		k.pipe(Vector3(0,0.034,-0.085),Vector3(0,0.034,-tip+0.008),0.010,METAL,12)
		k.box(Vector3(0,0.020,-tip*0.5-0.045),Vector3(0.024,0.016,tip-0.10),METAL)
		k.box(Vector3(0,0.014,-tip*0.5-0.045),Vector3(0.020,0.012,tip-0.08),paint)
		k.box(Vector3(0,0.046,0.040),Vector3(0.008,0.022,0.016),METAL,Vector3(-0.5,0,0))
		k.tube(Vector3(0,0.034,-tip),0.011,0.010,STEEL,Z*HALF,12)
	else:
		# Slide with serrations, ejection port and painted top panel.
		var rear:=0.066
		var front:=-tip+0.010
		var mid:=(rear+front)/2
		var length:=rear-front
		k.box(Vector3(0,0.028,mid),Vector3(0.030,0.034,length),METAL)
		k.box(Vector3(0,0.028,mid),Vector3(0.0305,0.010,length*0.92),STEEL)
		k.box(Vector3(0,0.047,mid),Vector3(0.020,0.004,length*0.72),paint)
		k.box(Vector3(0,0.020,mid),Vector3(0.031,0.002,length*0.98),BLACK)
		k.box(Vector3(0.0155,0.030,0.012),Vector3(0.003,0.020,0.052),BLACK)
		for j in 6:
			var z:=rear-0.022-j*0.008
			for s in [-1,1]:
				k.box(Vector3(0.0158*s,0.030,z),Vector3(0.002,0.024,0.003),BLACK,Vector3(0.12,0,0))
		for j in 4:
			var z:=front+0.012+j*0.007
			for s in [-1,1]:
				k.box(Vector3(0.0158*s,0.030,z),Vector3(0.002,0.022,0.003),BLACK,Vector3(0.12,0,0))
		if id==2:
			for j in 3:
				k.box(Vector3(0,0.048,-tip+0.050+j*0.014),Vector3(0.016,0.004,0.008),BLACK)
		k.pipe(Vector3(0,0.028,front+0.02),Vector3(0,0.028,-tip+0.004),0.0075,STEEL,10)
		k.tube(Vector3(0,0.028,-tip+0.004),0.009,0.010,BLACK,Z*HALF,12)
	# Iron sights: rear notch and front post with a mint dot.
	k.box(Vector3(0,0.050,0.052),Vector3(0.028,0.008,0.014),BLACK)
	for s in [-1,1]:
		k.box(Vector3(0.010*s,0.057,0.052),Vector3(0.007,0.009,0.014),BLACK)
	k.box(Vector3(0,0.050,-tip+0.022),Vector3(0.006,0.010,0.016),BLACK)
	k.box(Vector3(0,0.052,-tip+0.030),Vector3(0.003,0.004,0.003),MINT,Vector3.ZERO,2)
	k.label("[ "+Gear.label(id).to_upper()+" ]",Vector3(-0.016,0.020,-0.075),0.009,LIGHT,-Y*HALF,false)

func build_mag():
	if id<4:
		k.box(Vector3(0,-0.078,0.052),Vector3(0.022,0.092,0.036),STEEL,Vector3(-0.26,0,0))
		k.box(Vector3(0,-0.126,0.073),Vector3(0.028,0.010,0.046),accent,Vector3(-0.26,0,0))
		return
	if id in [6,7,15]: return
	var w:=0.026
	var d:=0.058
	if id in [4,5]: d=0.050
	elif id in [12,13,14]: d=0.054
	var segs:=5 if id in [4,5] else (3 if id in [12,13,14] else 4)
	for j in segs:
		k.box(Vector3(0,-0.068-j*0.046,-0.038-j*0.0085),Vector3(w,0.050,d),POLY,Vector3(0.07*(j+1),0,0))
		k.box(Vector3(0,-0.090-j*0.046,-0.043-j*0.0085),Vector3(w+0.003,0.004,d+0.002),BLACK,Vector3(0.07*(j+1),0,0))
	k.box(Vector3(0,-0.063-segs*0.046,-0.036-segs*0.0085),Vector3(w+0.007,0.012,d+0.007),BLACK,Vector3(0.07*(segs+1),0,0))

func right_hand():
	var gz:=0.088 if id>=4 else 0.050
	var gy:=-0.094 if id>=4 else -0.076
	var rake:=-0.32 if id>=4 else -0.26
	k.ell(Vector3(0.004,gy,gz+0.010),Vector3(0.076,0.098,0.086),GLOVE,Vector3(rake,0,0),0)
	k.ell(Vector3(0.026,gy+0.018,gz+0.004),Vector3(0.030,0.052,0.068),CUFF,Vector3(rake,0,0),0)
	for j in 4:
		var y:=gy-0.034+j*0.022
		var z:=gz+0.026-j*0.004
		k.pipe(Vector3(0.030,y,z+0.022),Vector3(0.019,y-0.006,z-0.028),0.0115,GLOVE,8,0)
		k.ell(Vector3(0.019,y-0.006,z-0.028),Vector3(0.022,0.022,0.024),GLOVE,Vector3.ZERO,0)
	k.pipe(Vector3(-0.026,gy+0.032,gz+0.022),Vector3(-0.024,gy+0.004,gz-0.026),0.0125,GLOVE,8,0)
	var wrist:=Vector3(0.016,gy-0.045,gz+0.078)
	var elbow:=Vector3(0.140,-0.36,gz+0.34)
	k.pipe(wrist,wrist.lerp(elbow,0.06),0.050,GLOVE,12,0)
	k.pipe(wrist,wrist.lerp(elbow,0.16),0.046,CUFF,12,0)
	k.pipe(wrist,elbow,0.052,SLEEVE,12,4)

func hands():
	# Support hand and forearm; the whole arm moves during reloads.
	if id<4:
		k.ell(Vector3(-0.022,-0.092,0.056),Vector3(0.070,0.090,0.090),GLOVE,Vector3(-0.26,0,0))
		for j in 4:
			var y:=-0.128+j*0.022
			var z:=0.018-j*0.004
			k.pipe(Vector3(-0.034,y,z+0.022),Vector3(0.008,y-0.006,z-0.024),0.0115,GLOVE,8)
			k.ell(Vector3(0.008,y-0.006,z-0.024),Vector3(0.022,0.022,0.024),GLOVE)
		k.pipe(Vector3(0.020,-0.060,0.086),Vector3(0.034,-0.094,0.048),0.0125,GLOVE,8)
		var wrist:=Vector3(-0.030,-0.098,0.100)
		var elbow:=Vector3(-0.225,-0.34,0.33)
		k.pipe(wrist,wrist.lerp(elbow,0.06),0.050,GLOVE,12)
		k.pipe(wrist,wrist.lerp(elbow,0.16),0.046,CUFF,12)
		k.pipe(wrist,elbow,0.052,SLEEVE,12,4)
		watch(wrist,elbow)
		return
	var z0:=hz
	k.ell(Vector3(-0.004,-0.034,z0),Vector3(0.078,0.060,0.105),GLOVE,Vector3.ZERO,0)
	for j in 4:
		var zz:=z0+0.034-j*0.022
		k.pipe(Vector3(-0.024,-0.032,zz+0.008),Vector3(-0.030,0.016,zz),0.012,GLOVE,8,0)
		k.ell(Vector3(-0.030,0.016,zz),Vector3(0.024,0.024,0.024),GLOVE,Vector3.ZERO,0)
	k.pipe(Vector3(0.024,-0.036,z0+0.030),Vector3(0.030,-0.002,z0+0.008),0.0125,GLOVE,8,0)
	k.ell(Vector3(0.030,-0.002,z0+0.008),Vector3(0.024,0.024,0.024),GLOVE,Vector3.ZERO,0)
	var wrist:=Vector3(-0.020,-0.066,z0+0.085)
	var elbow:=Vector3(-0.215,-0.33,z0+0.30)
	k.pipe(wrist,wrist.lerp(elbow,0.06),0.050,GLOVE,12,0)
	k.pipe(wrist,wrist.lerp(elbow,0.16),0.046,CUFF,12,0)
	k.pipe(wrist,elbow,0.052,SLEEVE,12,4)
	watch(wrist,elbow)

func watch(wrist:Vector3,elbow:Vector3):
	var along:=(elbow-wrist).normalized()
	var w:=wrist.lerp(elbow,0.30)
	var rot:=Basis(Quaternion(Y,along)).get_euler()
	k.tube(w,0.0515,0.020,BLACK,rot,14,0)
	var face:=w+Vector3(-0.008,0.038,0.020)
	var axis:=Vector3(-0.28,0.82,0.50).normalized()
	var frot:=Basis(Quaternion(Y,axis)).get_euler()
	k.tube(face,0.017,0.008,BLACK,frot,14,1)
	k.tube(face+axis*0.004,0.013,0.004,Color("1c2b38"),frot,14,5)
	k.box(face+axis*0.008+Vector3(0,0.006,0),Vector3(0.002,0.008,0.0015),LIGHT,Vector3.ZERO,2)

func pose(a,zoom:float,t:float,dt:float,switch:float):
	change(a.gun)
	var moving:=clampf(a.vel.length()/5.0,0,1)
	# Sway: lag behind look movement.
	var yaw_delta:float=a.facing.angle() if false else 0.0
	# Use the unit's facing change via stored last_yaw. We derive from a.facing (Vector2).
	var cur_yaw:float=atan2(-a.facing.x,-a.facing.y)
	var dy:float=cur_yaw-last_yaw
	# Wrap to [-pi,pi].
	while dy>PI: dy-=TAU
	while dy<-PI: dy+=TAU
	last_yaw=cur_yaw
	var cur_pitch:float=0.0
	# Weapon sway lags behind camera turn.
	sway.x=lerpf(sway.x,clampf(-dy*2.0,-0.08,0.08),1.0-exp(-dt*9.0))
	sway.y=lerpf(sway.y,0.0,1.0-exp(-dt*6.0))
	# Breathing.
	breath_phase+=dt*(0.3+moving*0.4)
	var breath_amp:float=lerpf(1.0,1.6,zoom)
	var breath_y:float=(sin(breath_phase*TAU*0.25)*0.003+sin(breath_phase*TAU*0.41)*0.002)*breath_amp
	var breath_x:float=sin(breath_phase*TAU*0.31)*0.0015*breath_amp
	# Bob: figure-eight tied to footstep cadence.
	var bob:=Vector3(sin(a.walk_phase)*0.011,absf(cos(a.walk_phase))*0.012,sin(t*1.6)*0.0025)*moving
	bob.y+=0.0028*sin(t*1.88)
	bob.x+=breath_x
	bob.y+=breath_y
	# Strafe tilt: bank weapon into strafe direction.
	var strafe_tilt:float=0.0
	# Derive strafe from velocity relative to facing.
	var local_vel:Vector2=a.vel.rotated(-cur_yaw)
	strafe_tilt=clampf(local_vel.x*0.04,-0.06,0.06)
	var loading:=0.0
	if a.reload_time>0: loading=sin(PI*clampf(1.0-a.reload_time/float(Gear.STOCK[id][6]),0,1))
	var base:=Vector3(0.22,-0.13,-0.52) if id>=4 else Vector3(0.16,-0.09,-0.44)
	# Barrel runs level with the shot line; only a small inward yaw toward the crosshair.
	var hip:=Vector3(0.015,0.10,-0.05) if id>=4 else Vector3(0.015,0.04,-0.04)
	var aimed:=Vector3(0,-AIM_Y,-0.40) if id>=4 else Vector3(0,-HG_AIM_Y,-0.34)
	var lower:=maxf(switch/0.27,1.0 if a.interaction>0 else 0.0)
	var push:=maxf(a.flash*0.32,minf(0.03,a.recoil*0.005))
	var pos:Vector3=base.lerp(aimed,zoom)+bob*(1.0-zoom*0.9)
	pos+=Vector3(-loading*0.035+sway.x*0.02,-lower*0.30+loading*0.015,push+loading*0.03)
	# Landing dip.
	if a.lift<0.02 and moving>0.3:
		pos.y-=0.015*moving
	if position==Vector3.ZERO: position=pos
	position=position.lerp(pos,1.0-exp(-dt*38))
	rotation=hip*(1.0-zoom)+Vector3(push*1.8+0.2*loading-lower*0.5+strafe_tilt*0.5,0.16*loading+sway.x,0.5*loading+strafe_tilt)
	mag.position=Vector3(0,-0.26*pow(loading,3),0)
	mag.rotation.x=0.12*pow(loading,3)
	left_arm.position=Vector3(0.015,-0.08,reach_z)*loading
	left_arm.rotation.x=0.15*loading
	muzzle.visible=a.flash>0.015
	if muzzle.visible:
		muzzle.rotation.z=randf()*TAU
		muzzle.scale=Vector3.ONE*randf_range(0.78,1.28)
