extends Node3D
## Dedicated near-field render layer. Motion follows the player's footsteps,
## shoulder, handling and recoil, independent of the world camera's zoom.
const Gear := preload("res://src/gear.gd")
const Kit := preload("res://src/kit.gd")
const BLACK:=Color("101724")
const DARK:=Color("252e38")
const STEEL:=Color("536172")
const EDGE:=Color("91a2b0")
const LIGHT:=Color("f8f2dc")
const GOLD:=Color("ffb234")
const MINT:=Color("57ffcc")
const BLUE:=Color("0ac7e3")
const GLOVE:=Color("2c3941")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const HALF:=PI*0.5
var k:Kit
var id:=-1
var paint:Color
var optic:=false
var muzzle:Node3D
var tip:=0.0
var left_arm:Node3D
var body:Node3D
var mag:Node3D
var grip:=0.0
var rng:=RandomNumberGenerator.new()

func change(item:int):
	if id==item: return
	for n in get_children():
		remove_child(n)
		n.queue_free()
	id=item
	paint=Color(["d63738","40758c","178c92","dc8637","197883","bd363c","b76833","476471","d68519","e32636","248a87","e94735","c88638","375b72","cb3732","ab893b"][id])
	optic = id in [12,13,14]
	body=Node3D.new()
	add_child(body)
	k = Kit.new(body,1,2)
	if id<4: handgun()
	else: long_gun()
	k.flush()
	mag=Node3D.new()
	add_child(mag)
	k=Kit.new(mag,1,2)
	if id>=4 and id!=6:
		var w:=0.112 if id==15 else 0.064
		var d:=0.136 if id==15 else 0.090
		var angle:=0.14 if id!=15 else 0.0
		k.box(Vector3(0,-0.161,-0.202),Vector3(w,0.204,d),DARK,X*angle)
		for j in 5:
			k.box(Vector3(0,-0.117-j*0.027,-0.195-j*0.0038),Vector3(w+0.003,0.012,d+0.004),BLACK,X*angle)
		k.box(Vector3(0,-0.253,-0.214),Vector3(w+0.012,0.027,d+0.012),paint,X*angle)
	k.flush()
	left_arm=Node3D.new()
	add_child(left_arm)
	k=Kit.new(left_arm,0,2)
	hands()
	k.flush()
	muzzle=Node3D.new()
	add_child(muzzle)
	muzzle.position=Vector3(0,0.004,-tip)
	k=Kit.new(muzzle,2,2)
	k.ell(Vector3(0,0,-0.056),Vector3(0.072,0.074,0.243),Color("fff6b5"))
	for j in 7:
		var a:=TAU*j/7
		k.bar(Vector3.ZERO,Vector3(cos(a)*0.085,sin(a)*0.085,-0.125),0.019,0.012,Color("ffb24c"))
	k.flush()
	muzzle.visible=false
	k=null

func long_gun():
	var carbine:=id in [4,5]
	var blast:=id in [6,7]
	var hand_len:=0.228 if carbine else (0.46 if optic else 0.355)
	grip=-0.42 if carbine else -0.493
	var end:=-0.29-hand_len
	tip=-end+(0.24 if optic or id==10 else 0.153)
	# Receiver and tapered crown
	k.box(Vector3(0,-0.014,-0.119),Vector3(0.103,0.118,0.366),paint)
	k.box(Vector3(0,0.044,-0.12),Vector3(0.086,0.041,0.352),DARK)
	k.box(Vector3(0,-0.067,-0.178),Vector3(0.096,0.056,0.219),BLACK)
	k.box(Vector3(0,-0.071,-0.223),Vector3(0.11,0.047,0.143),paint)
	for i in [-1,1]:
		k.box(Vector3(0.044*i,0.046,-0.119),Vector3(0.022,0.028,0.355),paint,Z*(-i*0.68))
		k.box(Vector3(0.052*i,-0.045,-0.112),Vector3(0.006,0.011,0.319),LIGHT)
		k.box(Vector3(0.052*i,0.030,-0.111),Vector3(0.006,0.003,0.291),Color("ff8472"))
		k.box(Vector3(0.054*i,0.003,-0.217),Vector3(0.009,0.042,0.123),BLACK)
		k.box(Vector3(0.058*i,0.003,-0.222),Vector3(0.005,0.021,0.099),STEEL)
		for z in [-0.271,-0.148,-0.018,0.031]:
			k.tube(Vector3(0.053*i,-0.030,z),0.007,0.009,BLACK,Z*HALF,8)
			k.tube(Vector3(0.059*i,-0.030,z),0.003,0.003,EDGE,Z*HALF,6)
	# Stock, rail and latch
	k.tube(Vector3(0,0,0.114),0.049,0.16,BLACK,X*HALF,12)
	k.box(Vector3(0,-0.004,0.16),Vector3(0.095,0.12,0.19),DARK)
	k.box(Vector3(0,0.045,0.124),Vector3(0.1,0.035,0.117),paint)
	k.box(Vector3(0,0.066,-0.129),Vector3(0.054,0.012,0.38),STEEL)
	for j in 20:
		k.box(Vector3(0,0.076,0.052-j*0.019),Vector3(0.072,0.013,0.012),BLACK)
	k.box(Vector3(-0.062,-0.008,-0.184),Vector3(0.036,0.019,0.037),DARK)
	k.tube(Vector3(-0.084,-0.008,-0.184),0.013,0.018,STEEL,Z*HALF)
	# Custom enamel stripes and angular wave motif
	for j in 6:
		var c:Color=[BLACK,BLUE,BLACK,LIGHT,BLACK,GOLD][j]
		k.box(Vector3(-0.053-j*0.00016,-0.008,0.033-j*0.016),Vector3(0.002,0.068,0.016),c,X*(-0.55))
	for j in 4:
		k.box(Vector3(-0.053,0.017,-0.269+j*0.012),Vector3(0.004,0.021,0.004),GOLD,X*(-0.52))
	k.label(Gear.label(id).to_upper()+"   //   07",Vector3(-0.054,0.014,-0.102),0.011,LIGHT,-Y*HALF,false)
	k.label("BA",Vector3(-0.057,-0.07,-0.213),0.025,LIGHT,-Y*HALF,false)
	# Vented shroud, muzzle, gas block
	var mid:=end+hand_len/2
	k.tube(Vector3(0,0,mid),0.061,hand_len,DARK,X*HALF,8)
	k.box(Vector3(0,0.047,mid),Vector3(0.061,0.027,hand_len),STEEL)
	k.box(Vector3(0,-0.044,mid),Vector3(0.083,0.044,hand_len),BLACK if blast else paint)
	for i in [-1,1]:
		k.box(Vector3(i*0.05,0,mid),Vector3(0.025,0.076,hand_len-0.008),paint)
		for j in int(hand_len/0.039):
			k.box(Vector3(0.063*i,0.014,end+0.029+0.039*j),Vector3(0.006,0.019,0.028),BLACK)
			k.box(Vector3(0.063*i,-0.02,end+0.029+0.039*j),Vector3(0.006,0.009,0.025),DARK)
			k.box(Vector3(0,0.065,end+0.029+0.039*j),Vector3(0.04,0.009,0.026),BLACK)
	k.tube(Vector3(0,0,(-tip+end)/2),0.022 if not blast else 0.035,tip+end,BLACK,X*HALF,16)
	k.tube(Vector3(0,0,end),0.063,0.037,STEEL,X*HALF,8)
	k.tube(Vector3(0,0,end-0.024),0.043,0.013,GOLD,X*HALF,12)
	k.tube(Vector3(0,0,-tip+0.061),0.034,0.124,DARK,X*HALF,16)
	for j in 4:
		k.tube(Vector3(0,0,-tip+0.012+j*0.021),0.035,0.008,BLACK,X*HALF,16)
	k.box(Vector3(0,0.081,end+0.008),Vector3(0.012,0.06,0.028),BLACK)
	k.box(Vector3(0,0.109,end+0.013),Vector3(0.007,0.009,0.007),MINT,Vector3.ZERO,2)
	if blast:
		k.tube(Vector3(0,-0.043,mid-0.048),0.025,hand_len+0.10,BLACK,X*HALF)
	sight()

func sight():
	k.box(Vector3(0,0.092,-0.145),Vector3(0.091,0.035,0.165),BLACK)
	k.box(Vector3(0,0.114,-0.172),Vector3(0.074,0.021,0.082),paint)
	for i in [-1,1]:
		k.tube(Vector3(i*0.048,0.094,-0.104),0.011,0.016,STEEL,Z*HALF,8)
		k.box(Vector3(i*0.047,0.094,-0.168),Vector3(0.006,0.011,0.047),GOLD)
	# Open optic ring remains in true alignment with screen center on ADS.
	var r:=0.068 if optic else 0.038
	var y:=0.168
	var depth:=0.245 if optic else 0.06
	for j in 20:
		var a:=TAU*j/20
		var p:=Vector3(sin(a)*r,y+cos(a)*r,-0.17)
		k.box(p,Vector3(r*0.339,0.011,depth),BLACK,-Z*a)
		k.box(p+Z*(depth/2),Vector3(r*0.325,0.009,0.008),STEEL,-Z*a)
	if optic:
		k.tube(Vector3(0,0.244,-0.158),0.028,0.029,BLACK)
	k.box(Vector3(0,0.114,-0.11),Vector3(0.025,0.005,0.022),MINT,Vector3.ZERO,2)

func handgun():
	grip=-0.105
	tip=0.31 if id!=2 else 0.41
	k.box(Vector3(0,0.012,-0.104),Vector3(0.084,0.099,0.32),paint)
	k.box(Vector3(0,0.064,-0.104),Vector3(0.074,0.031,0.317),DARK)
	k.box(Vector3(0,-0.112,-0.029),Vector3(0.074,0.176,0.087),BLACK,X*(-0.25))
	k.tube(Vector3(0,0.012,-0.264),0.028,2*(tip-0.264),BLACK,X*HALF)
	for i in [-1,1]:
		k.box(Vector3(i*0.026,0.088,0.025),Vector3(0.017,0.027,0.035),BLACK)
		k.box(Vector3(i*0.026,0.092,0.044),Vector3(0.009,0.009,0.004),MINT,Vector3.ZERO,2)
		for j in 5:
			k.box(Vector3(i*0.043,0.015,-j*0.018),Vector3(0.006,0.062,0.009),STEEL,X*(-0.4))
	k.box(Vector3(0,0.088,-0.24),Vector3(0.009,0.032,0.025),GOLD)
	if id==3: k.tube(Vector3(0,0.008,-0.09),0.066,0.09,STEEL,X*HALF)
	k.label(Gear.label(id).to_upper(),Vector3(-0.043,0.012,-0.164),0.026,LIGHT,-Y*HALF,false)

func hands():
	var wrist:=Vector3(-0.156,-0.146,grip+0.136)
	var hand:=Vector3(-0.062,-0.067,grip)
	var elbow:=Vector3(-0.405,-0.397,grip+0.39)
	k.pipe(elbow,wrist,0.087,DARK,14)
	k.pipe(elbow.lerp(wrist,0.39),elbow.lerp(wrist,0.86),0.09,Color("665948"),14)
	k.pipe(elbow.lerp(wrist,0.61),elbow.lerp(wrist,0.68),0.094,Color("a6926d"),14)
	k.pipe(wrist,hand,0.070,GLOVE,12)
	k.ell(hand,Vector3(0.127,0.148,0.182),GLOVE)
	k.ell(hand+Vector3(-0.042,0.026,0.006),Vector3(0.069,0.096,0.142),DARK)
	k.pipe(hand+Vector3(-0.025,0.022,0.03),hand+Vector3(-0.027,0.095,-0.024),0.028,Color("c58a60"))
	k.ell(hand+Vector3(-0.028,0.096,-0.024),Vector3(0.056,0.053,0.054),Color("e2aa7d"))
	for j in 4:
		k.pipe(hand+Vector3(-0.012,-0.034,0.058-j*0.037),hand+Vector3(0.093,-0.011,0.058-j*0.037),0.023,BLACK)
		k.box(hand+Vector3(-0.068,0.009,0.053-j*0.033),Vector3(0.016,0.047,0.024),STEEL,X*0.2)
	# Analog wristwatch with bezel, glass, minute ticks and hands.
	k.pipe(elbow.lerp(wrist,0.8),wrist,0.092,BLACK,16)
	var face:=wrist+Vector3(-0.052,0.045,0.022)
	var axis:=Vector3(-0.31,0.8,0.51).normalized()
	var rot:=Basis(Quaternion(Y,axis))
	for j in 4:
		k.tube(face+axis*0.007*j,0.061-j*0.0045,0.009,[BLACK,STEEL,EDGE,Color("182735")][j],rot.get_euler(),24,1)
	face+=axis*0.028
	for j in 12:
		var d:=rot*X.rotated(Y,j*TAU/12)
		k.bar(face+d*0.036,face+d*0.042,0.002,0.002,LIGHT,2)
	k.pipe(face,face+rot*X*0.029,0.002,GOLD,6,2)
	k.pipe(face,face+rot*Z*0.034,0.002,MINT,6,2)
	k.ell(Vector3(0.025,-0.151,-0.017),Vector3(0.147,0.154,0.154),BLACK)
	k.pipe(Vector3(0.046,-0.142,-0.026),Vector3(0.25,-0.37,0.1),0.079,GLOVE)

func pose(a,zoom:float,t:float,dt:float,switch:float):
	change(a.gun)
	var moving:=clampf(a.vel.length()/5.0,0,1)
	var bob:=Vector3(sin(a.walk_phase)*0.012,absf(cos(a.walk_phase))*0.014,sin(t*1.6)*0.003)*moving
	bob.y+=0.003*sin(t*1.88)
	var loading:=0.0
	if a.reload_time>0: loading=sin(PI*clampf(a.reload_time/float(Gear.STOCK[id][6]),0,1))
	var base:=Vector3(0.263,-0.224,-0.36) if id>=4 else Vector3(0.205,-0.199,-0.398)
	var hip:=Vector3(0.063,0.128,-0.06)
	var aimed:=Vector3(0,-0.168 if id>=4 else -0.106,-0.39)
	var lower:=maxf(switch/0.27,1.0 if a.interaction>0 else 0.0)
	var push:=maxf(a.flash*0.32,minf(0.027,a.recoil*0.005))
	var pos:Vector3=base.lerp(aimed,zoom)+bob*(1.0-zoom*0.9)
	pos+=Vector3(-loading*0.06,-lower*0.34+loading*0.015,push+loading*0.065)
	if position==Vector3.ZERO: position=pos
	position=position.lerp(pos,1.0-exp(-dt*38))
	rotation=hip*(1.0-zoom)+Vector3(push*1.7+loading*0.29-lower*0.5,loading*0.22,loading*0.72)
	mag.position.y=-0.34*pow(loading,4)
	left_arm.position=Vector3(0.02,-0.23,0.20)*loading
	muzzle.visible=a.flash>0.015
	if muzzle.visible:
		muzzle.rotation.z=randf()*TAU
		muzzle.scale=Vector3.ONE*randf_range(0.78,1.28)
