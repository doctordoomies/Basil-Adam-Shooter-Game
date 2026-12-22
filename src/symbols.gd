extends RefCounted
## Vector equipment silhouettes. All paths stay sharp at arbitrary UI scale.
var h:Control
var ink:Color
var at:=Vector2.ZERO
var scale:=1.0

func _init(host:Control):
	h=host

func begin(p:Vector2,s:float,c:Color):
	at=p
	scale=s
	ink=c

func rect(x:float,y:float,w:float,b:float,alpha:=1.0):
	h.draw_rect(Rect2(at+Vector2(x,y)*scale,Vector2(w,b)*scale),Color(ink,ink.a*alpha))

func shape(path:Array,alpha:=1.0):
	var points:=PackedVector2Array()
	for j in range(0,path.size(),2): points.append(at+Vector2(path[j],path[j+1])*scale)
	h.draw_colored_polygon(points,Color(ink,ink.a*alpha))

func line(ax:float,ay:float,bx:float,by:float,w:float):
	h.draw_line(at+Vector2(ax,ay)*scale,at+Vector2(bx,by)*scale,ink,w*scale,true)

func arc(x:float,y:float,r:float,from:float,to:float,w:float):
	h.draw_arc(at+Vector2(x,y)*scale,r*scale,from,to,32,ink,w*scale,true)

func weapon(i:int,center:Vector2,width:float,c:Color):
	begin(center-Vector2(width*0.5,width*0.147),width/120,c)
	if i<4:
		begin(center-Vector2(width*0.32,width*0.184),width/92,c)
		var n:float=[48,53,55,59][i]
		shape([6,7,10,3,n,3,n,12,26,14,17,14,9,17,4,15])
		shape([11,13,23,13,18,31,20,34,5,34,5,31])
		rect(27,13,12,2)
		rect(11,1,5,3)
		rect(n-4,1,3,3)
		line(33,14,30,21,1.6)
		line(30,21,20,21,1.6)
		line(26,14,25,18,1.6)
		for j in 4: line(10+j*2,5,8+j*2,11,0.8)
		if i==2: rect(54,4,13,6)
		if i==3:
			rect(15,7,20,10)
			shape([6,5,1,-1,4,-1,11,5])
		if i==1: rect(9,33,10,5)
		return
	var sniper:=i in [12,13,14]
	var short:=i in [4,5]
	var pump:=i in [6,7]
	var end:=87 if short else (86 if sniper else 99)
	var barrel:=102 if short else (120 if sniper or i==10 else 114)
	if short:
		line(8,12,34,12,3)
		line(8,12,5,26,3)
		line(5,25,31,15,2.3)
	elif pump or sniper:
		shape([0,11,24,11,32,13,48,12,41,18,29,18,2,28])
	else:
		shape([1,11,24,11,31,14,39,14,39,17,23,17,3,26,1,26])
		rect(7,9,20,2)
		rect(0,10,3,16)
		rect(23,11,10,6)
	shape([30,12,37,8,end-4,8,end,10,end,15,68,16,63,20,50,19,49,17,34,17,30,15])
	rect(end-1,10,barrel-end,3)
	rect(barrel-8,9,8,5)
	if i==10: rect(96,8,24,7)
	if not pump:
		shape([36,16,45,17,39,30,40,32,31,32,30,30])
		line(42,23,50,23,1.2)
		line(51,18,50,23,1)
		line(46,17,45,21,1)
		if i==15:
			rect(51,16,18,16)
		elif sniper:
			rect(52,17,11,8)
		elif short:
			shape([52,16,60,16,62,33,54,33])
		else:
			shape([52,18,63,17,66,26,71,31,61,36,56,29])
		if i!=8: rect(39,6,24,2)
	else:
		rect(67,14,42,3)
		rect(64,15,23,5)
		if i==7: rect(50,15,10,15)
	if sniper:
		rect(33,1,35,4)
		rect(30,0,8,6)
		rect(62,-1,10,8)
		rect(41,3,3,6)
		rect(57,3,3,6)
		rect(48,-2,6,7)
		if i==14: line(81,15,87,29,1.8)
	elif i in [4,8,9,11,15]:
		shape([43,8,44,1,49,1,53,8])
		rect(end-5,4,3,5)
	if i in [5,11]: line(77,15,73,26,4)
	# Cuts in the silhouette keep the forend and ejection port legible.
	var saved:=ink
	ink=Color("27394487")
	rect(42,10,14,2)
	for j in 6: rect(end-26+j*3.9,10,2,2)
	ink=saved

func icon(kind:int,p:Vector2,s:float,c:Color):
	begin(p-Vector2.ONE*s*0.5,s/40,c)
	match kind:
		16: # Smoke
			for i in 3:
				arc(11+9*i,22-4*(i%2),7,PI,TAU,3.2)
				line(4+i*9,27,18+i*9,27,3)
			line(8,33,32,33,2.8)
		17:
			for j in 3:
				var r:=5+j*5.2
				arc(20,20,r,0.43,PI-0.43,2.2)
				arc(20,20,r,PI+0.43,TAU-0.43,2.2)
			line(0,20,13,20,2)
			line(13,20,18,12,2.3)
			line(18,12,22,28,2.3)
			line(22,28,27,20,2.3)
			line(27,20,40,20,2)
		18:
			shape([16,4,24,4,24,16,36,16,36,24,24,24,24,36,16,36,16,24,4,24,4,16,16,16])
		19,20:
			var w:=2.7 if kind==19 else 3.4
			line(20,4,35,10,w)
			line(20,4,5,10,w)
			line(5,9,8,26,w)
			line(35,9,32,26,w)
			line(7,25,20,37,w)
			line(33,25,20,37,w)
			if kind==20: shape([20,10,29,14,27,24,20,30,13,24,11,14])
			else: shape([20,14,26,20,20,26,14,20])
		21: # Charge
			shape([20,1,37,18,31,18,20,7,9,18,3,18])
			shape([20,39,37,22,31,22,20,33,9,22,3,22])
			shape([20,11,26,20,20,29,14,20])
		22: # Elimination
			arc(20,17,13,PI*0.92,TAU+0.08*PI,6)
			rect(5,14,30,14)
			rect(12,23,16,11)
			ink=Color("203039")
			shape([9,17,18,20,16,24,10,23])
			shape([31,17,22,20,24,24,30,23])
			rect(16,30,2,6)
			rect(22,30,2,6)
		23: # Radio operator
			shape([2,38,5,31,15,27,25,27,35,31,38,38])
			shape([10,13,13,5,20,2,27,5,30,13,29,20,24,27,16,27,11,20])
			rect(7,13,26,6)
			ink=Color("26383d")
			shape([11,13,29,13,27,18,13,18])
			rect(16,21,8,4)
