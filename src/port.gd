extends Node3D
const Kit := preload("res://src/kit.gd")
const Arena := preload("res://src/arena.gd")
const INK := Color("2a3a42")
const SLATE := Color("4b5c63")
const SHELL := Color("e4d5b8")
const SUN := Color("de9a3c")
const AQUA := Color("33787c")
const RED := Color("a9523a")
const NAVY := Color("27445a")
const FOAM := Color("86b3ac")
const WHITE := Color("ece6d4")
const Y := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
var k:Kit
var rng := RandomNumberGenerator.new()
var sun:DirectionalLight3D
var light:WorldEnvironment

func build(arena:Arena):
	rng.seed = 34473
	lighting()
	k = Kit.new(self,3)
	flooring()
	for i in arena.blocks.size():
		var r:Rect2 = arena.blocks[i]
		var p:=Vector3(r.get_center().x,0,r.get_center().y)
		var s:=Vector3(r.size.x,arena.heights[i],r.size.y)
		match arena.styles[i]:
			"crate": crate(p,s)
			"blue_bin": container(p,s,NAVY)
			"orange_bin": container(p,s,Color("b35834"))
			var theme: building(p,s,theme,i)
	for i in 2:
		site(i)
	wayfinding()
	k.flush()
	surrounds()
	k.flush()
	k=null

func lighting():
	light=WorldEnvironment.new()
	var e:=Environment.new()
	e.background_mode=Environment.BG_SKY
	e.sky = Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader=preload("res://src/azure.gdshader")
	e.sky.sky_material=sm
	e.sky.radiance_size=Sky.RADIANCE_SIZE_64
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("9db4cc")
	e.ambient_light_energy=0.40
	e.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode=Environment.TONE_MAPPER_ACES
	e.tonemap_exposure=1.0
	e.tonemap_white=5.0
	e.fog_enabled=true
	e.fog_light_color=Color("dfd0b8")
	e.fog_density=0.0030
	e.fog_sky_affect=0.10
	e.fog_sun_scatter=0.42
	e.fog_aerial_perspective=0.5
	# Soft bloom on sunlit concrete and a warm dust haze.
	e.glow_enabled=true
	e.glow_intensity=0.30
	e.glow_bloom=0.05
	e.glow_hdr_threshold=1.05
	e.ssao_enabled=true
	e.ssao_radius=1.1
	e.ssao_intensity=1.5
	e.ssao_light_affect=0.15
	light.environment=e
	add_child(light)
	sun=DirectionalLight3D.new()
	add_child(sun)
	sun.light_color=Color("ffd9ad")
	sun.light_energy=1.22
	# Late afternoon sun about 30 degrees above the horizon for long shadows.
	sun.position=Vector3(34,26,-30)
	sun.look_at(Vector3.ZERO)
	sun.shadow_enabled=true
	sun.shadow_bias=0.05
	sun.shadow_normal_bias=1.5
	sun.directional_shadow_max_distance=70.0
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1=0.28
	sun.directional_shadow_blend_splits=true

func flooring():
	k.box(Vector3(0,-0.2,0),Vector3(52,0.38,60),Color("7b7062"))
	for x in range(-6,6):
		for z in range(-7,7):
			var tone:=Color("b6ab95").darkened(rng.randf_range(0,0.095))
			k.box(Vector3(x*4+2,-0.055,z*4+2),Vector3(3.98,0.11,3.98),tone,Vector3.ZERO,4)
	for side in [-1,1]:
		for j in 2:
			k.box(Vector3(side*(3.38+0.16*j),0.008,0),Vector3(0.07,0.01,51.5),SHELL if j else SUN)
		for z in range(-25,25,4):
			k.box(Vector3(21.6*side,0.015,z),Vector3(0.17,0.02,1.95),SHELL)
		for z in [-21.0,20.0,6.75,-7.5]:
			var p:=Vector3(side*5.9,0.018,z)
			k.box(p,Vector3(2.25,0.015,0.45),INK)
			for j in 13:
				k.box(p+X*(j-6)*0.17+Y*0.014,Vector3(0.1,0.02,0.42),SLATE)
	for j in range(-12,13,2):
		for i in [-1,1]:
			k.box(Vector3(j,0.014,25.4*i),Vector3(1.2,0.015,0.1),WHITE)
	for i in 95:
		var p:=Vector3(rng.randf_range(-22,22),0.016,rng.randf_range(-26,26))
		k.box(p,Vector3(rng.randf_range(0.03,0.16),0.01,rng.randf_range(0.04,0.14)),Color("a89e87"),Y*rng.randf_range(0,3.14))

func site(i:int):
	var v:Vector2 = Arena.SITES[i]
	var origin:=Vector3(v.x,0.032,v.y)
	var c:=Color("d2612e") if i==0 else AQUA
	var letter:="A" if i==0 else "B"
	for j in 40:
		var a:=TAU*j/40
		var p:=origin+Vector3(sin(a),0,cos(a))*Arena.SITE_RADIUS
		k.box(p,Vector3(0.61,0.025,0.18),c,Y*a)
		if j%5==0: k.box(p-Y*0.002,Vector3(0.24,0.02,0.85),c,Y*a)
	k.label(letter,origin+Y*0.012,2.5,c,-X*PI/2)
	var signx:float = -8.5 if i==0 else 8.7
	var z:float = -10.2 if i==0 else -10.7
	k.box(Vector3(signx,3.1,z+0.16),Vector3(2.75,3.45,0.13),c)
	k.label(letter,Vector3(signx,3.32,z+0.24),2.25,WHITE)
	k.label("PLANT  /  0"+str(i+1),Vector3(signx,1.82,z+0.24),0.23,WHITE)
	var dir:= -1 if i==0 else 1
	k.box(Vector3(22.75*dir,3.3,-9.0),Vector3(0.12,3.2,2.6),c)
	k.label(letter,Vector3(22.65*dir,3.3,-9),2.3,WHITE,-Y*dir*PI/2)

func wayfinding():
	for i in [-1,1]:
		var c:=Color("c85834") if i<0 else AQUA
		var x:float = -6.25 if i<0 else 6.25
		var z:=19.38
		k.box(Vector3(x,3.22,z),Vector3(3.8,1.66,0.14),INK)
		k.box(Vector3(x,3.95,z+0.075),Vector3(3.8,0.09,0.04),c)
		k.label("A" if i<0 else "B",Vector3(x-i*0.63,3.17,z+0.11),1.02,WHITE)
		for sign_y in [-1,1]:
			k.box(Vector3(x+i*0.74,3.17+sign_y*0.206,z+0.12),Vector3(0.72,0.165,0.02),c,Z*(-sign_y*i*0.66))
		k.box(Vector3(x,2.11,z),Vector3(2.03,0.56,0.065),SHELL)
		k.label("PIER   04" if i<0 else "TRANSIT",Vector3(x,2.08,z+0.055),0.28,INK)
		k.label("AZURE  //  03",Vector3(-4.17 if i<0 else 4.11,3.9,14.8),0.53,SHELL,-Y*i*PI/2)
		for j in 3:
			k.box(Vector3(i*(2.25+j*0.66),0.029,20.4),Vector3(0.36,0.015,0.94),WHITE,Y*(-i*0.46))
	for z in [8.0,-18.0]:
		k.label("MID",Vector3(0,0.028,z+3),0.64,WHITE,-X*PI/2)
	for i in 3:
		var z:=11.2+1.3*i
		for sign_x in [-1,1]:
			k.box(Vector3(sign_x*0.33,0.03,z),Vector3(0.84,0.012,0.17),SHELL,Y*(-sign_x*0.59))

func crate(p:Vector3,s:Vector3):
	var oak:=Color("a86d43")
	var frame:=Color("71483a")
	var m:=p+Y*s.y*0.5
	k.box(m,s-Vector3.ONE*0.11,oak)
	for i in [-1,1]:
		for j in [-1,1]:
			k.box(m+Vector3(i*(s.x/2-0.085),0,j*(s.z/2-0.085)),Vector3(0.19,s.y,0.19),frame)
		k.box(m+Y*i*(s.y/2-0.095),Vector3(s.x,0.19,s.z),INK)
		for j in 6:
			k.box(m+Vector3((j-2.5)*s.x/6,0,i*(s.z/2-0.045)),Vector3(s.x/6-0.027,s.y-0.42,0.044),oak.lightened(j*0.024))
		var u:Vector3=m+Z*i*(s.z/2-0.018)
		k.bar(u-Vector3(s.x-0.27,s.y-0.34,0)/2,u+Vector3(s.x-0.27,s.y-0.34,0)/2,0.115,0.145,frame)
		u=m+X*i*(s.x/2-0.018)
		k.bar(u-Vector3(0,s.y-0.34,s.z-0.27)/2,u+Vector3(0,s.y-0.34,s.z-0.27)/2,0.14,0.15,frame)
		k.box(u+Y*0.46,Vector3(0.09,0.34,0.42),SUN)
	k.box(m+Vector3(-s.x*0.27,0.47,s.z*0.5+0.034),Vector3(0.65,0.39,0.052),SHELL)
	k.label("PA-07",m+Vector3(-s.x*0.27,0.47,s.z*0.5+0.07),0.17,INK)

func container(p:Vector3,s:Vector3,c:Color):
	var center:=p+Y*s.y/2
	k.box(center,s-Vector3.ONE*0.1,c.darkened(0.21))
	for i in [-1,1]:
		for j in [-1,1]:
			k.box(center+Vector3(i*(s.x-0.13)/2,0,j*(s.z-0.13)/2),Vector3(0.16,s.y,0.16),INK)
		k.box(center+Y*i*(s.y-0.14)/2,Vector3(s.x,0.15,s.z),c)
		var count:=int(s.x/0.31)
		for j in count:
			k.box(center+Vector3((j+0.5)*s.x/count-s.x/2,0,i*(s.z-0.07)/2),Vector3(0.2,s.y-0.22,0.085),c)
		count=int(s.z/0.32)
		for j in count:
			k.box(center+Vector3(i*(s.x-0.07)/2,0,(j+0.5)*s.z/count-s.z/2),Vector3(0.09,s.y-0.18,0.22),c)
		var u:Vector3=center+Z*i*(s.z*0.5+0.05)
		k.label("AZ  /  42",u,0.34,SHELL,Y*(PI if i<0 else 0))
		for j in [-1,1]:
			k.tube(u+X*j*(s.x*0.41),0.032,s.y-0.22,SLATE)
			k.box(u+Vector3(j*(s.x*0.41),s.y*0.35,0),Vector3(0.24,0.16,0.05),SUN)

func building(p:Vector3,s:Vector3,theme:String,id:int):
	var tint:Color = {"blue":Color("7fa8ae"),"sand":Color("dcc7a4"),"ochre":Color("d09b66")}[theme]
	var edge:Color = NAVY if theme=="blue" else Color("7a4530")
	k.box(p+Y*s.y/2,s,tint)
	k.box(p+Y*0.32,Vector3(s.x+0.11,0.64,s.z+0.11),edge)
	k.box(p+Y*0.76,Vector3(s.x+0.065,0.09,s.z+0.065),WHITE)
	k.box(p+Y*(s.y-0.32),Vector3(s.x+0.12,0.23,s.z+0.12),SHELL)
	k.box(p+Y*s.y,Vector3(s.x+0.5,0.21,s.z+0.5),edge)
	k.box(p+Y*(s.y+0.14),Vector3(s.x+0.65,0.09,s.z+0.65),SHELL)
	for side in 4:
		var rot:=side*PI/2
		var normal:=Z.rotated(Y,rot)
		var right:=X.rotated(Y,rot)
		var width:=s.x if side%2==0 else s.z
		var depth:=s.z if side%2==0 else s.x
		var face:=p+normal*(depth/2+0.038)
		var shutter:=face+right*(width*0.19)
		var w:=minf(3.0,width*0.46)
		k.box(shutter+Y*1.42,Vector3(w,2.84,0.09),INK,Y*rot)
		for j in 15:
			k.box(shutter+Y*(0.1+j*0.18)+normal*0.056,Vector3(w-0.18,0.157,0.045),SLATE.lightened(0.12),Y*rot)
		k.box(shutter+Y*2.93+normal*0.086,Vector3(w+0.18,0.18,0.26),edge,Y*rot)
		k.box(shutter+Y*2.86+normal*0.17,Vector3(w*0.56,0.053,0.14),WHITE,Y*rot,2)
		var duct:=face-right*(width/2-0.34)
		k.tube(duct+Y*s.y/2,0.071,s.y,SLATE)
		for j in [0.48,2.72,4.12]:
			k.tube(duct+Y*j,0.091,0.064,INK)
		if s.y>4.4:
			var quantity:=int(width/1.5)
			for j in quantity:
				var a:=face+Y*(s.y-1.18)+right*((j+0.5)*width/quantity-width/2)
				k.box(a,Vector3(1.06,1.02,0.08),SHELL,Y*rot)
				k.box(a+normal*0.056,Vector3(0.94,0.91,0.08),INK,Y*rot)
				k.box(a+normal*0.105+Y*0.16,Vector3(0.82,0.48,0.035),Color("427689"),Y*rot,5)
				k.box(a+normal*0.128,Vector3(0.048,0.92,0.05),edge,Y*rot)
				k.box(a+normal*0.15-Y*0.52,Vector3(1.25,0.11,0.4),SHELL,Y*rot)
	var a:=p+Y*s.y
	k.box(a+Vector3(0,0.65,-0.52),Vector3(s.x*0.6,1.22,s.z*0.46),SHELL)
	k.box(a+Vector3(0,1.31,-0.52),Vector3(s.x*0.6+0.26,0.17,s.z*0.46+0.2),edge)
	if id%2==0:
		antenna(a+X*0.72,3.9)
	else:
		k.tube(a+Vector3(1,1.55,0.28),0.91,2.46,SLATE,Vector3.ZERO,20)
		for h in [0.63,1.96,2.78]:
			k.tube(a+Vector3(1,h,0.28),0.93,0.105,SHELL,Vector3.ZERO,20)

func antenna(p:Vector3,h:float):
	k.tube(p+Y*h/2,0.044,h,INK)
	for j in 3:
		k.box(p+Y*(h-j*0.32),Vector3(1.1-j*0.22,0.04,0.06),SLATE)
	k.tube(p+Y*(h+0.06),0.073,0.14,RED,Vector3.ZERO,8,2)

func palm(p:Vector3,h:float):
	var top:=p+Vector3(rng.randf_range(-0.85,0.86),h,rng.randf_range(-0.6,0.65))
	for i in 12:
		var a:=p.lerp(top,i/12.0)
		var b:=p.lerp(top,(i+1)/12.0)
		k.pipe(a,b,0.24-i*0.008,Color("885636").lightened(0.04*(i%2)),9)
	for i in 14:
		var dir:=X.rotated(Y,i*2.4)
		var side:=dir.cross(Y)
		var rise:=rng.randf_range(0.6,2.6)
		var length:=rng.randf_range(2.1,4.2)
		var c:=Color("3c6a4a").lightened(rng.randf_range(0,0.19))
		var prev:=top
		for j in range(1,7):
			var frac:=j/6.0
			var n:=top+dir*frac*length+Y*(sin(frac*2.55)*rise-frac*frac*1.28)
			k.bar(prev,n,0.32*(1.1-frac)+0.05,0.065,c)
			for l in [-1,1]:
				var end:Vector3=prev+side*l*(0.18+0.45*sin(frac*PI))+dir*0.4-Y*0.38
				k.bar(prev,end,0.22,0.07,c)
			prev=n

func crane(p:Vector3,dir:float):
	var top:=p+Y*15
	var c:=Color("c97c3b")
	for i in [-1,1]:
		for j in [-1,1]:
			k.bar(p+Vector3(3*i,0,j*1.1),top+Vector3(i,0,j*1.1),0.53,0.52,c)
	k.box(top,Vector3(21,1.12,2.65),c)
	k.box(top+Vector3(6*dir,-1.4,0),Vector3(3,2.4,2.1),INK)
	k.box(top+Vector3(6*dir,-1.4,0),Vector3(3.04,1.14,2.14),FOAM)
	k.bar(top-X,top+Y*5,0.38,0.5,c)
	k.bar(top+X,top+Y*5,0.38,0.5,c)
	for i in [-1,1]:
		k.pipe(top+Y*5,top+X*i*10,0.051,SLATE)
		k.pipe(top+X*(7.5*dir+i*0.35),top+X*(7.5*dir+i*0.35)-Y*4,0.035,INK)
	k.box(top+X*dir*7.5-Y*4,Vector3(1.28,0.46,0.55),SUN)

func surrounds():
	for i in [-1,1]:
		k.box(Vector3(23.35*i,1.35,0),Vector3(0.7,2.7,55),SHELL)
		k.box(Vector3(23.33*i,2.75,0),Vector3(0.96,0.22,55),INK)
		k.box(Vector3(0,1.4,i*27.35),Vector3(48,2.8,0.7),Color("e8c499"))
		k.box(Vector3(0,2.87,i*27.35),Vector3(48,0.2,1),SLATE)
		for j in range(-5,6):
			k.box(Vector3(22.93*i,1.37,j*5.1),Vector3(0.26,2.74,0.38),SLATE)
			k.box(Vector3(j*4.5,1.37,26.93*i),Vector3(0.48,2.74,0.27),SHELL)
		for z in [-22,-1,16]:
			var p:=Vector3(23.54*i,0,z)
			k.tube(p+Y*4.7,0.094,9.4,SLATE)
			k.box(p+Y*9.4,Vector3(2.48,0.73,0.52),INK)
			for j in 5:
				k.box(p+Y*9.4+X*(j-2)*0.45,Vector3(0.34,0.52,0.56),WHITE,Vector3.ZERO,2)
		for j in 8:
			var p:=Vector3(i*rng.randf_range(31,52),0,rng.randf_range(-30,30))
			var h:=rng.randf_range(4,16)
			k.box(p+Y*h/2,Vector3(8,h,8),[SHELL,SLATE,Color("bdc8c2")][j%3])
			k.box(p+Y*h,Vector3(8.6,0.32,8.7),INK)
		for x in [-17,-5,13]:
			palm(Vector3(x,0,29*i),rng.randf_range(7.2,10.0))
		for z in [-15,5,20]:
			palm(Vector3(25*i,0,z),rng.randf_range(6.0,10.0))
	# White harbor tower with a teal gallery and a signal beacon.
	var tower:=Vector3(1,0,-36)
	k.tube(tower+Y*6.6,2.5,13.2,SHELL,Vector3.ZERO,16)
	for h in [5,9.7,12.8]:
		k.tube(tower+Y*h,2.55,0.94,RED,Vector3.ZERO,16)
	k.tube(tower+Y*13.6,3.25,0.47,INK,Vector3.ZERO,16)
	k.tube(tower+Y*14.9,2.1,2.6,AQUA,Vector3.ZERO,16)
	for i in 12:
		k.tube(tower+Y*14.9+X.rotated(Y,i*TAU/12)*2.08,0.09,2.6,INK)
	k.tube(tower+Y*16.25,2.6,0.38,INK,Vector3.ZERO,16)
	k.ell(tower+Y*16.25,Vector3(4.5,2.4,4.5),RED)
	antenna(tower+Y*17,2.4)
	crane(Vector3(-18,0,-40),1)
	crane(Vector3(12,0,38),-1)
	for i in 44:
		var angle:=TAU*i/44
		var p:Vector3 = X.rotated(Y,angle)*rng.randf_range(70,120)
		k.ell(p-Y*6,Vector3(52,rng.randf_range(24,49),32),Color("8e9b9c"),Z*rng.randf_range(-0.33,0.33))
