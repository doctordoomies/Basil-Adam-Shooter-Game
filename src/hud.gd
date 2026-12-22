extends Control
const Gear:=preload("res://src/gear.gd")
const Arena:=preload("res://src/arena.gd")
const Symbols:=preload("res://src/symbols.gd")
const Unit:=preload("res://src/unit.gd")
const Sans=preload("res://fonts/DMSans-Bold.ttf")
const Title=preload("res://fonts/BarlowCondensed-Bold.ttf")
const WHITE:=Color("f6faf9")
const DIM:=Color("b6c6ca")
const MINT:=Color("5af7ca")
const CYAN:=Color("6bccff")
const RED:=Color("ff635b")
const GOLD:=Color("ffd184")
const INK:=Color("0a1a22")
const BLACK:=Color("07121b")
const GLASS:=Color("08151fcd")
const LIGHT:=Color("ffffff2a")
const MID:=Color("243640")
const OUT:=Color("051219c0")
const KEYS:=["Q","C","X"]
const MAP_SIZE:=200.0
const BASE:=Vector2(1600,900)
var g
var sym:=Symbols.new(self)
var frost:=ColorRect.new()
var hover:=-1
var buttons:Dictionary={}
var pointer:=Vector2.ZERO
var W:=1600.0
var H:=900.0
var C:=Vector2(800,450)
var origin:=Vector2.ZERO
var dark_gradient:GradientTexture2D
var light_gradient:GradientTexture2D

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(frost)
	frost.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frost.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://src/frost.gdshader")
	frost.material=mat
	frost.visible=false
	frost.show_behind_parent=true
	dark_gradient=gradient(Color("020d19cb"),Color("020d1900"))
	light_gradient=gradient(Color("020d1900"),Color("020d19df"))

func gradient(a:Color,b:Color) -> GradientTexture2D:
	var r:=GradientTexture2D.new()
	r.gradient=Gradient.new()
	r.gradient.colors=PackedColorArray([a,b])
	r.fill_from=Vector2.ZERO
	r.fill_to=Vector2(0,1)
	return r

func box(x:float,y:float,w:float,h:float,c:Color):
	draw_rect(Rect2(x,y,w,h),c)

func border(r:Rect2,c:Color,w:=1.0):
	draw_rect(r,c,false,w)

func line(x:float,y:float,xx:float,yy:float,c:Color,w:=1.0):
	draw_line(Vector2(x,y),Vector2(xx,yy),c,w,true)

func txt(s:String,x:float,y:float,sz:int,c:=WHITE,align:=0,display:=false,shadow:=false):
	var f:Font=Title if display else Sans
	var width:=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	var p:=Vector2(x-width*(align+1)*0.5,y+(f.get_ascent(sz)-f.get_descent(sz))*0.5).round()
	if shadow: draw_string_outline(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,4,OUT)
	draw_string(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func title(s:String,x:float,y:float,sz:int,c:=WHITE,align:=0,shadow:=false):
	txt(s,x,y,sz,c,align,true,shadow)

func chip(s:String,x:float,y:float,w:=28.0,c:=WHITE):
	box(x-w/2,y-12,w,24,Color("0617228a"))
	border(Rect2(x-w/2,y-12,w,24),Color(c,0.67))
	txt(s,x,y,14,c)

func time_string() -> String:
	var seconds:=maxi(0,ceili(g.clock))
	return "%d:%02d"%[seconds/60,seconds%60]

func cash(n:int) -> String:
	if n<1000: return str(n)
	return str(int(n/1000))+","+("%03d"%(n%1000))

func _draw():
	if not g or not g.me: return
	W=size.x
	H=size.y
	C=size*0.5
	origin=(size-BASE)*0.5
	hover=-1
	buttons.clear()
	pointer=get_local_mouse_position()
	var stop:bool=g.menu!="" or g.phase==g.Phase.FINISHED
	frost.visible=stop
	if stop:
		pointer-=origin
		draw_set_transform(origin)
		if g.phase==g.Phase.FINISHED: results()
		elif g.menu=="PAUSE": pause_panel()
		else:
			nav()
			if g.menu=="SHOP": shop_panel()
			elif g.menu=="MAP": map_panel()
			else: scores()
		draw_set_transform(Vector2.ZERO)
	else:
		game_view()

func game_view():
	var a:Unit=g.units[g.spectator]
	if g.in_smoke(a.pos,a.pos+Vector2(0.0001,0.001)):
		draw_rect(Rect2(Vector2.ZERO,size),Color("8299a3fc"))
	draw_texture_rect(dark_gradient,Rect2(0,0,W,148),false)
	draw_texture_rect(light_gradient,Rect2(0,H-181,W,181),false)
	for f in g.feed.size():
		var row:Dictionary=g.feed[f]
		var c1:=MINT if row.a.team==0 else RED
		var c2:=MINT if row.b.team==0 else RED
		var yy:float=105.0+f*37
		box(W-312,yy-15,280,32,GLASS)
		box(W-313,yy-15,3,32,c1)
		txt(row.a.tag,W-210,yy,15,c1,1)
		sym.weapon(row.a.gun,Vector2(W-170,yy),53,WHITE)
		txt(row.b.tag,W-124,yy,15,c2,-1)
		if row.head: sym.icon(22,Vector2(W-47,yy),18,GOLD)
	if g.phase==g.Phase.LIVE:
		for b in g.units:
			if b.team==0 and b!=a and b.alive:
				marker(b.point(2.17),b.tag,MINT,b.idx==g.carrier)
		if g.planted or (g.carrier<0 and g.attack==0):
			marker(Vector3(g.device.x,1.26,g.device.y),"CHARGE   %d M"%roundi(a.pos.distance_to(g.device)),RED if g.planted else GOLD,true)
	if g.phase in [g.Phase.BUY,g.Phase.LIVE] and a.alive:
		crosshair(a)
	radar(Vector2(32,29),MAP_SIZE,false)
	var location:="MID"
	if a.pos.y>18: location="ATTACKER SPAWN"
	elif a.pos.y < -18: location="DEFENDER SPAWN"
	elif g.site_at(a.pos)>=0: location="SITE  "+g.site_label(g.site_at(a.pos))
	elif absf(a.pos.x)>10: location="A  LANE" if a.pos.x<0 else "B  LANE"
	box(32,29+MAP_SIZE,MAP_SIZE,30,GLASS)
	txt(location,32+MAP_SIZE/2,44+MAP_SIZE,14)
	round_bar(a)
	readouts(a)
	if g.phase==g.Phase.BUY:
		buy_prompt()
	elif g.phase==g.Phase.END:
		banner("ROUND WON" if g.won else "ROUND LOST",g.reason,MINT if g.won else RED)
	elif g.notice_time>0:
		box(C.x-182,119,364,38,GLASS)
		title(g.announcement,C.x,137,21,GOLD)
	if not g.me.alive and g.phase==g.Phase.LIVE:
		box(C.x-215,H-214,430,73,GLASS)
		title("SPECTATING    /    "+a.tag,C.x,H-192,26,MINT)
		txt("Eliminated by "+g.fall_killer+"     •     Click to switch",C.x,H-164,15)
	elif g.me.alive and g.phase==g.Phase.LIVE:
		prompts()
	if g.me.hurt>0 and g.me.alive:
		var intensity:float=g.me.hurt/0.36
		var dir:float
		dir=g.hurt_dir-PI/2
		draw_arc(C,130,dir-0.46,dir+0.46,36,Color(RED,intensity),8,true)
		draw_rect(Rect2(Vector2.ZERO,size),Color(RED,0.12*intensity))

func marker(p:Vector3,s:String,c:Color,device:bool):
	var cam:Camera3D=g.camera
	if cam.is_position_behind(p): return
	var v:=cam.unproject_position(p)
	if v.y<108 or v.x<28 or v.x>W-28 or v.y>H-130: return
	if device: sym.icon(21,v-Vector2(0,19),20,GOLD)
	txt(s,v.x,v.y,13,c,0,false,true)
	line(v.x-5,v.y+12,v.x,v.y+16,c,2.5)
	line(v.x,v.y+16,v.x+5,v.y+12,c,2.5)

func crosshair(a:Unit):
	var gap:=5+a.recoil*1.8+a.vel.length()*0.6
	if g.zoom<0.8:
		for d in [Vector2.UP,Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT]:
			draw_line(C+d*gap,C+d*(gap+7),OUT,4)
			draw_line(C+d*gap,C+d*(gap+7),WHITE,2)
	draw_circle(C,3,OUT)
	draw_circle(C,1.9,Color("4affbc") if g.zoom<0.8 else Color("ff3939"))
	if g.hitmarker>0:
		for j in 4:
			var d:=Vector2.from_angle(PI/4+j*PI/2)
			draw_line(C+d*10,C+d*19,INK,4,true)
			draw_line(C+d*10,C+d*19,GOLD if g.critical else WHITE,2.2,true)

func radar(p:Vector2,side:float,large:bool):
	var center:=p+Vector2.ONE*side*0.5
	var ratio:=side/59.0
	draw_rect(Rect2(p,Vector2.ONE*side),Color("081921d9"))
	border(Rect2(p,Vector2.ONE*side),Color("e6fffa82"),1.1)
	var m:=Rect2(center-Arena.EXTENT*ratio,Arena.EXTENT*ratio*2)
	draw_rect(m,Color("52656bd4"))
	border(m,DIM,1)
	for i in 2:
		var loc:Vector2=center+Arena.SITES[i]*ratio
		var col:=GOLD if i==0 else MINT
		draw_circle(loc,ratio*4.4,Color(col,0.33))
		draw_arc(loc,ratio*4.4,0,TAU,28,col,1.25,true)
	for r in g.arena.blocks:
		var r2:=Rect2(center+r.position*ratio,r.size*ratio)
		draw_rect(r2,Color("182932"))
		border(r2,Color("cadae67e"),0.8)
	for i in 2:
		var loc:Vector2=center+Arena.SITES[i]*ratio
		title(g.site_label(i),loc.x,loc.y,34 if large else 20,GOLD if i==0 else MINT,0,true)
	for j in 4:
		var v:=center+Vector2(-1 if j%2 else 1,-1 if j<2 else 1)*side/2
		draw_line(v,v+Vector2(signf(center.x-v.x)*11,0),WHITE,2)
		draw_line(v,v+Vector2(0,signf(center.y-v.y)*11),WHITE,2)
	for s in g.smokes: draw_circle(center+s.pos*ratio,3.2*ratio,Color("dae8eee6"))
	if g.planted or (g.carrier<0 and g.attack==0):
		sym.icon(21,center+g.device*ratio,28 if large else 17,RED if g.planted else GOLD)
	var eye:Unit=g.units[g.spectator]
	for a in g.units:
		if not a.alive or a==eye: continue
		if a.team==1 and a.spotted<=0 and (g.scan<=0 or a.pos.distance_to(g.me.pos)>23): continue
		var at:Vector2=center+a.pos*ratio
		var c:=MINT if a.team==0 else RED
		var r:=6.0 if large else 3.4
		draw_circle(at,r+1.5,BLACK)
		draw_circle(at,r,c)
		if a.idx==g.carrier: draw_arc(at,r+2.5,0,TAU,18,GOLD,1.3)
		if large: txt(a.tag,at.x,at.y-18,14,c,0,false,true)
	var here:Vector2=center+eye.pos*ratio
	var f:=eye.facing
	var l:=f.orthogonal()
	var k:=1.65 if large else 1.0
	var tri:=PackedVector2Array([here+f*11*k,here-f*7*k-l*7*k,here-f*4*k,here-f*7*k+l*7*k])
	draw_colored_polygon(tri,CYAN)
	tri.append(tri[0])
	draw_polyline(tri,WHITE,1.5,true)

func round_bar(a:Unit):
	var x:=C.x
	var color:=RED if g.planted or g.clock<10 else WHITE
	var poly:=PackedVector2Array([Vector2(x-252,0),Vector2(x+252,0),Vector2(x+226,64),Vector2(x+60,64),Vector2(x+47,76),Vector2(x-47,76),Vector2(x-60,64),Vector2(x-226,64)])
	draw_colored_polygon(poly,Color("091920dc"))
	for t in 2:
		var i:=t*2-1
		var c:=MINT if t==0 else RED
		line(x+60*i,63,x+226*i,63,c,2)
		title(str(g.score[t]),x+89*i,30,44,c)
		for j in 5:
			var alive:bool=g.units[t*5+j].alive
			sym.icon(23,Vector2(x+i*(120+23*j),32),21,c if alive else Color("52606b"))
			if not alive: line(x+i*(120+23*j)-7,25,x+i*(120+23*j)+7,40,INK,2)
	title(time_string(),x,27,42,color)
	txt("ARMED" if g.planted else "RND  %02d"%g.round_no,x,57,14,RED if g.planted else DIM)
	var deg:=fposmod(rad_to_deg(a.facing.angle())+90,360)
	var cardinal:=["N","NE","E","SE","S","SW","W","NW"]
	for j in range(-10,11):
		var p:=x+((floorf(deg/5)+j)*5-deg)*4.8
		var i:=posmod(int(floor(deg/5))+j,72)
		var col:=Color(WHITE,1-absf(x-p)/275)
		if i%9==0: txt(cardinal[i/9],p,94,15,GOLD,0,false,true)
		else: line(p,89,p,94 if i%3 else 100,col,1.5)
	sym.icon(22,Vector2(W-100,46),27,WHITE)
	title(str(g.me.kills),W-68,45,31,WHITE,0,true)

func readouts(a:Unit):
	var y:=H-43
	sym.icon(18,Vector2(56,y-11),32,WHITE)
	title(str(a.hp),83,y-15,55,RED if a.hp<35 else WHITE,-1,true)
	sym.icon(20,Vector2(197,y-10),29,CYAN)
	title(str(a.shield),221,y-12,36,CYAN,-1,true)
	for j in 10:
		box(40+j*23,y+16,20,6,Color("617582"))
		box(40+j*23,y+16,20*clampf((a.hp-j*10)/10.0,0,1),6,MINT if a.hp>34 else RED)
	box(40,y-49,227,5,Color("435668"))
	box(40,y-49,227*a.shield/50.0,5,CYAN)
	txt("SHIELD",40,y-65,14,DIM,-1,false,true)
	if a==g.me:
		for j in 3:
			var x:=C.x+(j-1)*77
			var available:bool=g.loadout[j+2]>=0
			var c:=WHITE if available else Color("bfd1d594")
			box(x-32,y-51,64,68,Color("0718219e"))
			sym.icon(16+j,Vector2(x,y-28),31,c)
			txt(KEYS[j],x,y+3,14,c)
			box(x-31,y+16,62,3,MINT if available else Color("b3c8c947"))
	var n:int=g.ammo[g.active] if a==g.me else a.ammo
	var backup:int=g.reserve[g.active] if a==g.me else 90
	title(str(n),W-126,y-15,64,WHITE if n>5 else GOLD,1,true)
	txt("/  "+str(backup),W-109,y-6,23,DIM,-1,false,true)
	sym.weapon(a.gun,Vector2(W-262,y-14),134,WHITE)
	txt(Gear.label(a.gun).to_upper(),W-196,y+16,16,WHITE,1,false,true)
	if g.carrier==0 and not g.planted:
		sym.icon(21,Vector2(314,y-11),40,GOLD)
		txt("CHARGE",347,y-12,16,GOLD,-1,false,true)
		if g.phase==g.Phase.LIVE: txt("G   PASS",347,y+10,13,WHITE,-1,false,true)

func buy_prompt():
	var x:=C.x
	box(x-212,126,424,122,Color("091b25c7"))
	box(x-212,126,424,3,MINT)
	var tag:="ATTACK   /   PLANT AT A OR B" if g.attack==0 else "DEFEND   /   PROTECT A AND B"
	txt(tag,x,150,15,MINT)
	title("BUY PHASE",x,185,43)
	chip("B",x-130,225)
	txt("Shop",x-106,225,17,WHITE,-1)
	chip("ENTER",x+11,225,70)
	txt("Deploy",x+58,225,17,WHITE,-1)
	box(32,270,200,40,GLASS)
	txt("CREDITS",46,290,14,DIM,-1)
	title(cash(g.me.credits),216,289,25,MINT,1)
	txt("M   MAP        TAB   SCORES        ESC   CONTROLS",C.x,H-124,14,WHITE,0,false,true)

func prompts():
	var x:=C.x
	var y:=C.y+104
	var caption:String=g.action_text
	if caption!="":
		box(x-148,y,296,53,GLASS)
		chip("E",x-112,y+24,28,MINT)
		txt("HOLD TO "+caption,x+19,y+24,17)
		box(x-148,y+49,296*g.action_size,4,MINT)
	elif g.me.reload_time>0:
		title("RELOADING",x,y+23,21,WHITE,0,true)
		box(x-70,y+44,140,4,BLACK)
		box(x-70,y+44,140*(1-g.me.reload_time/Gear.STOCK[g.me.gun][6]),4,MINT)
	elif g.ammo[g.active]==0:
		title("R   RELOAD" if g.reserve[g.active]>0 else "EMPTY   /   SWITCH WEAPONS",x,y+22,22,GOLD,0,true)
	if g.kill_time>0:
		sym.icon(22,Vector2(x-90,H-166),28,GOLD)
		txt("ELIMINATED   "+g.victim,x+19,H-166,16,WHITE,0,false,true)
	if g.planted and g.defuser>=0:
		var progress:float=g.units[g.defuser].interaction/5
		if progress>0:
			txt("DEFUSING",x,174,16,WHITE,0,false,true)
			box(x-80,192,160,6,GLASS)
			box(x-80,192,160*progress,6,CYAN)

func banner(a:String,b:String,c:Color):
	var x:=C.x
	box(x-251,164,502,118,Color("091924e7"))
	box(x-251,164,502,4,c)
	title(a,x,211,59,c)
	txt(b,x,257,18)

func register(id:int,r:Rect2) -> bool:
	buttons[id]=r
	var hot:=r.has_point(pointer)
	if hot: hover=id
	return hot

func press(id:int,r:Rect2,label:String,primary:=false):
	var hot:=register(id,r)
	var c:=WHITE if hot else MINT
	draw_rect(r,c if primary else (Color("ffffff37") if hot else Color("ffffff13")))
	if not primary: border(r,Color("c6e5eb6d"))
	txt(label,r.get_center().x,r.get_center().y,19,INK if primary else WHITE)

func nav():
	box(0,0,1600,94,Color("071622b7"))
	for j in 3:
		var x:=52+j*164
		var tab:String=g.TABS[j]
		var enabled:bool=j!=2 or g.phase==g.Phase.BUY
		var hot:bool=enabled and register(30+j,Rect2(x,0,155,94))
		var active:bool=g.menu==tab
		if active or hot:
			box(x,0,155,94,Color("45f9c92b"))
			box(x,91,155,3,MINT)
		txt(tab,x+78,52,17,MINT if active else (WHITE if enabled else Color("738589")))
	title(time_string(),800,47,46,RED if g.planted else WHITE)
	txt("PORT AZURE     /     ROUND  %02d" % g.round_no,1443,49,17,DIM,1)
	press(33,Rect2(1475,28,74,41),"ESC")
	line(52,116,1548,116,Color("ffffff5e"),1.2)

func profile():
	box(53,157,281,139,Color("c9e3e81b"))
	box(53,157,4,139,MINT)
	box(63,167,83,77,Color("173e46"))
	sym.icon(23,Vector2(104,207),68,MINT)
	title("YOU",160,183,30,WHITE,-1)
	txt("ATTACKER" if g.attack==0 else "DEFENDER",161,218,15,MINT,-1)
	txt("BALANCE",73,269,14,DIM,-1)
	title(cash(g.me.credits),313,266,33,WHITE,1)
	txt("MIN. NEXT ROUND",57,324,14,DIM,-1)
	title(cash(3800 if g.round_no==3 else mini(9000,g.me.credits+2400)),328,323,24,WHITE,1)
	line(53,348,334,348,Color("ffffff4c"))
	txt("EQUIPPED",54,386,14,DIM,-1)
	sym.weapon(g.me.gun,Vector2(252,387),114,MINT)
	line(53,421,334,421,Color("ffffff4c"))

func item(id:int,x:float,y:float,w:float,h:float):
	var r:=Rect2(x,y,w,h)
	var selected:=register(id,r)
	var equipped:bool=g.loadout[Gear.group(id)]==id
	var focused:bool=selected
	var can:bool=g.trade_cost(id)<=g.me.credits
	var shade:=Color("eef7fe1d") if can else Color("e9f6ff0b")
	if equipped: shade=Color("20d5a459")
	if focused: shade=Color("1aba96d8") if can else Color("853e489b")
	draw_rect(r,shade)
	border(r,MINT if equipped or focused else Color("eaffff21"),1.65 if equipped or focused else 1)
	var c:=WHITE if equipped or can or focused else Color("bac7d09c")
	if id<16:
		sym.weapon(id,Vector2(x+w/2,y+h*0.38),w*0.795,c)
	else:
		sym.icon(id,Vector2(x+w*0.5,y+h*0.397),minf(h*0.5,w*0.42),c)
	txt(Gear.label(id).to_upper(),x+w-13,y+h-18,15,c,1)
	var tag:String="OWNED" if equipped else ("FREE" if id==0 else cash(Gear.cost(id)))
	if equipped and id>=19: tag=str(g.me.shield)+" SHIELD"
	if equipped and id in [16,17,18]: tag="READY"
	txt(tag,x+w-13,y+h-39,14,MINT if equipped and not selected else c,1)
	if not equipped and id!=0:
		var tw:=Sans.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
		sym.icon(21,Vector2(x+w-24-tw,y+h-39),13,c)
	if equipped:
		line(x+13,y+h-19,x+18,y+h-14,MINT,2)
		line(x+18,y+h-14,x+28,y+h-25,MINT,2)

func group_label(label:String,x:float,y:float,w:float):
	txt(label,x+w*0.5,y-20,15,DIM)

func shop_panel():
	profile()
	var w:=183.0
	var h:=142.0
	var x:=366.0
	for j in 6:
		var xx:=x+j*196
		group_label(["SIDEARMS","SMGS","RIFLES","MARKSMAN","UTILITY","ARMOR"][j],xx,172,w)
		match j:
			0,2:
				for row in 4:
					item(([3,2,1,0] if j==0 else [11,10,9,8])[row],xx,172+row*151,w,h)
			1:
				item(5,xx,172,w,127)
				item(4,xx,308,w,127)
				group_label("SHOTGUNS",xx,474,w)
				item(7,xx,474,w,h)
				item(6,xx,625,w,h)
			3:
				for row in 3: item(14-row,xx,172+row*141,w,132)
				group_label("MACHINE GUNS",xx,625,w)
				item(15,xx,625,w,h)
			4:
				for row in 3: item(16+row,xx,172+row*162,w,153)
			5:
				item(20,xx,172,w,153)
				item(19,xx,334,w,153)
	var i:int=hover if hover>=0 and hover<21 else g.me.gun
	var k:=Gear.group(i)
	var owned:bool=g.loadout[k]==i
	title(Gear.label(i).to_upper(),54,467,38,MINT,-1)
	if i<16:
		var data:Array=Gear.STOCK[i]
		txt(data[2].to_upper(),55,504,15,DIM,-1)
		for j in 4:
			var yy:=555+j*43
			txt(["DAMAGE","FIRE RATE","MAGAZINE","RELOAD"][j],55,yy,15,DIM,-1)
			var values:=[str(data[3])+(" × 9" if data[2]=="Shotgun" else ""),str(data[4])+" RPM",str(data[5]),"%.2f S"%data[6]]
			title(values[j],328,yy,23,WHITE,1)
			line(54,yy+20,332,yy+20,Color("ffffff22"))
	else:
		draw_multiline_string(Sans,Vector2(55,519),Gear.EXTRA[i-16][2],HORIZONTAL_ALIGNMENT_LEFT,268,18,-1,WHITE)
	var cost:int=g.trade_cost(i)
	var action:="EQUIPPED" if owned else "BUY    /    "+cash(maxi(0,cost))
	if owned and g.old_loadout[k]!=i: action="RMB   /   REFUND  "+cash(Gear.cost(i))
	elif cost>g.me.credits: action="NEED  "+cash(cost-g.me.credits)+"  MORE"
	elif cost<0: action="SWAP   /   +"+cash(-cost)
	if i==19 and g.old_armor>=25 and g.old_loadout[5]==-1: action="STRONGER VEST EQUIPPED"
	title(action,54,746,23,RED if cost>g.me.credits else MINT,-1)
	line(52,798,1548,798,Color("ffffff52"))
	if g.old_armor>0 and g.loadout[5]==-1: txt("VEST   /   "+str(g.me.shield)+" SHIELD",1470,538,14,CYAN)
	txt("LMB    BUY OR SWAP       /       RMB    REFUND THIS ROUND",53,841,16,DIM,-1)
	if g.notice_time>0: txt(g.announcement,891,841,16,GOLD)
	press(34,Rect2(1249,814,298,56),"ENTER     /     DEPLOY",true)

func scores():
	for t in 2:
		var y:=155+t*328
		var c:=MINT if t==0 else RED
		box(229,y,1142,61,Color(c,0.13))
		box(229,y,4,61,c)
		title(str(g.score[t]),270,y+28,36,c)
		title("YOUR TEAM" if t==0 else "OPPONENTS",320,y+30,27,c,-1)
		txt("ATTACKING" if t==g.attack else "DEFENDING",542,y+31,16,c,-1)
		for j in 3:
			txt(["STATUS","KILLS","DEATHS"][j],906+j*174,y+31,16,DIM)
		for j in 5:
			var a:Unit=g.units[t*5+j]
			var yy:=y+66+j*48
			box(229,yy,1142,44,Color("ffffff25") if a==g.me else Color("ffffff0e"))
			sym.icon(23,Vector2(270,yy+22),27,c if a.alive else DIM)
			txt(a.tag,320,yy+22,18,WHITE if a.alive else DIM,-1)
			if a.team==0:
				sym.weapon(a.gun,Vector2(585,yy+22),86,DIM)
				if a.idx==g.carrier: sym.icon(21,Vector2(710,yy+22),25,GOLD)
			txt("IN PLAY" if a.alive else "OUT",906,yy+22,15,c if a.alive else DIM)
			title(str(a.kills),1080,yy+21,23)
			title(str(a.deaths),1254,yy+21,23)
	txt("SEARCH & DESTROY     /     FIRST TO 4     /     SIDES SWAP AFTER ROUND 3",800,833,16,DIM)

func map_panel():
	radar(Vector2(280,151),688,true)
	title("PORT AZURE",1024,209,56,WHITE,-1)
	txt("SEARCH & DESTROY     /     5 v 5",1027,259,17,MINT,-1)
	line(1026,296,1400,296,LIGHT)
	for j in 5:
		var y:=345+j*58
		draw_circle(Vector2(1037,y),6,[CYAN,MINT,RED,GOLD,WHITE][j])
		txt(["Your position","Allied operator","Spotted enemy","Charge","Plant zones   /   A and B"][j],1063,y,19,WHITE,-1)
	line(1026,632,1400,632,LIGHT)
	txt("Hold E while stationary to",1026,687,18,DIM,-1)
	txt("plant inside a site or defuse",1026,718,18,DIM,-1)
	txt("near an armed charge.",1026,749,18,DIM,-1)

func pause_panel():
	title("BREAKWATER",184,128,61,MINT,-1)
	txt("MATCH PAUSED     /     PORT AZURE",187,184,17,DIM,-1)
	press(40,Rect2(187,231,436,65),"RESUME",true)
	var names:=["MOUSE SENSITIVITY","VOLUME","GRAPHICS"]
	var values:=[str(roundi(g.sensitivity*20000)),str(roundi(g.audio.volume*100))+"%",["LOW","MEDIUM","HIGH"][g.quality]]
	for j in 3:
		var y:=359+j*69
		txt(names[j],187,y,16,DIM,-1)
		press(41+j*2,Rect2(405,y-21,44,42),"–")
		txt(values[j],516,y,16)
		press(42+j*2,Rect2(579,y-21,44,42),"+")
	press(47,Rect2(187,551,436,51),"F11    /    TOGGLE FULLSCREEN")
	press(48,Rect2(187,615,436,51),"RESTART MATCH")
	press(49,Rect2(187,679,436,51),"QUIT TO DESKTOP")
	line(717,120,717,779,LIGHT)
	title("CONTROLS",801,158,40,WHITE,-1)
	var data:=[["Move  /  Sprint","W A S D    /    SHIFT"],["Jump  /  Crouch","SPACE    /    CTRL"],["Fire  /  Aim","LMB    /    RMB"],["Primary  /  Sidearm","1    /    2"],["Reload","R"],["Armory  /  Start round","B    /    ENTER"],["Plant or defuse","HOLD  E"],["Pass charge to teammate","G"],["Smoke  /  Pulse  /  Heal","Q    /    C    /    X"],["Scoreboard  /  Map","TAB    /    M"],["Spectate next ally","LMB"]]
	for j in data.size():
		var yy:=231+j*46
		txt(data[j][0],804,yy,18,DIM,-1)
		txt(data[j][1],1401,yy,17,WHITE,1)
		line(804,yy+21,1401,yy+21,Color("ffffff22"))
	txt("9 BOTS     /     INTELLIGENCE   55 / 100",805,771,16,MINT,-1)

func results():
	var victory:bool=g.score[0]>g.score[1]
	var c:=MINT if victory else RED
	title("VICTORY" if victory else "DEFEAT",800,242,110,c)
	txt("PORT AZURE     /     SEARCH & DESTROY",800,325,21,DIM)
	title("%d     –     %d"%[g.score[0],g.score[1]],800,438,98)
	txt("%d KILLS       /       %d DEATHS       /       %d ROUNDS"%[g.me.kills,g.me.deaths,g.round_no],800,543,21,WHITE)
	press(48,Rect2(605,619,390,68),"ENTER     /     PLAY AGAIN",true)
	press(49,Rect2(605,703,390,59),"QUIT TO DESKTOP")

func click(p:Vector2,mouse:int):
	var id:=-1
	for key in buttons:
		if buttons[key].has_point(p-origin):
			id=key
			break
	if id<0: return
	if id<21 and g.menu=="SHOP":
		if mouse in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: g.shop(id,mouse==MOUSE_BUTTON_RIGHT)
		return
	if mouse!=MOUSE_BUTTON_LEFT: return
	g.sound("click")
	match id:
		30,31,32: g.set_menu(g.TABS[id-30])
		33: g.set_menu("")
		34: g.deploy()
		40: g.toggle_pause()
		41,42: g.sensitivity=clampf(g.sensitivity+(1 if id==42 else -1)*0.00025,0.0005,0.0055)
		43,44: g.audio.volume=clampf(g.audio.volume+(1 if id==44 else -1)*0.05,0,1)
		45,46: g.graphics(clampi(g.quality+(1 if id==46 else -1),0,2))
		47: g.toggle_full()
		48: g.restart()
		49: g.get_tree().quit()
	if id in [41,42,43,44,45,46]: g.save_settings()
