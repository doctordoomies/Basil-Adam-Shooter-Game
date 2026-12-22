extends RefCounted
## Shared footprint for drawing, navigation, player collision and bullet traces.
## Plane coordinates are (X, Z). Free-space paths are independent of render FPS.

const EXTENT := Vector2(23, 27)
const SITES := [Vector2(-16, -9), Vector2(16, -9)]
const RADIUS := 0.39
const PAD := 0.46
const SITE_RADIUS := 4.3
const INF_COST := 100000.0
var blocks: Array[Rect2] = []
var solids:Array[AABB] = []
var expanded:Array[AABB] = []
var heights: Array[float] = []
var styles: Array[String] = []
var stops: Array[Rect2] = []
var nodes: Array[Vector2] = []
var links: Array = []
var costs: Array = []

func _init():
	# Spawn plaza, two side approaches and staggered mid cover.
	build(-8.4, 15, 8.2, 7.8, 6.3, "blue")
	build(8.6, 14.5, 8.8, 8.8, 5.2, "ochre")
	build(-17.2, 19, 4.6, 2.1, 2.6, "orange_bin")
	build(19.9, 17.4, 3.7, 3.8, 3.0, "crate")
	build(-20.4, 9.6, 5.2, 7.4, 4.5, "sand")
	build(16.5, 8.9, 3.0, 4.3, 2.4, "crate")
	build(-2.5, 8.2, 3.2, 2.6, 2.4, "crate")
	build(1.3, 1.5, 3.4, 3.6, 3.3, "blue_bin")
	build(-9, 0, 6.8, 10, 5.1, "ochre")
	build(8.8, 0.5, 6.6, 10.6, 6.7, "blue")
	build(-15.2, 2.1, 2.7, 2.7, 2.15, "crate")
	build(20.6, 0.2, 4.8, 5.6, 4.6, "ochre")
	# Open courtyards, offset site cover and rear rotation lane.
	build(-21.2, -6.0, 3.6, 5.2, 2.8, "blue_bin")
	build(-14, -11.7, 2.5, 2.6, 2.15, "crate")
	build(13.8, -6.6, 2.5, 2.5, 2.35, "crate")
	build(20.4, -11.5, 5.2, 2.5, 2.6, "orange_bin")
	build(-8.5, -14.5, 7, 8.6, 5.4, "sand")
	build(8.7, -14.8, 6.5, 8.2, 5.5, "ochre")
	build(0.1, -10, 3.5, 4.3, 2.7, "orange_bin")
	build(-2.4, -18.0, 2.7, 2.1, 2.1, "crate")
	build(-19, -19.6, 4.5, 3.2, 2.5, "crate")
	build(17.3, -20.5, 6.8, 3, 3.0, "blue_bin")
	_graph()

func build(x:float, z:float, w:float, d:float, h:float, label:String):
	var r := Rect2(x - w/2, z - d/2, w, d)
	blocks.append(r)
	stops.append(r.grow(RADIUS))
	var box := AABB(Vector3(r.position.x,0,r.position.y),Vector3(w,h,d))
	solids.append(box)
	expanded.append(box.grow(RADIUS))
	heights.append(h)
	styles.append(label)

func walkable(p:Vector2) -> bool:
	if absf(p.x) > EXTENT.x-RADIUS or absf(p.y) > EXTENT.y-RADIUS:
		return false
	for r in stops:
		if r.has_point(p):
			return false
	return true

func slide(p:Vector2, delta:Vector2) -> Vector2:
	var q := p
	if walkable(p + Vector2(delta.x, 0)):
		q.x += delta.x
	if walkable(q + Vector2(0,delta.y)):
		q.y += delta.y
	return q

func clear(a:Vector2,b:Vector2,wide:=false) -> bool:
	var from := Vector3(a.x,1.3,a.y)
	var to := Vector3(b.x,1.3,b.y)
	for r in (expanded if wide else solids):
		if r.intersects_segment(from,to) != null:
			return false
	return true

func _graph():
	for r in blocks:
		var g := r.grow(PAD)
		for v in [g.position, g.end, Vector2(g.position.x,g.end.y), Vector2(g.end.x,g.position.y)]:
			if walkable(v):
				nodes.append(v)
	for i in nodes.size():
		var cost := PackedFloat32Array()
		var next := PackedInt32Array()
		for j in nodes.size():
			var ok := i==j or clear(nodes[i],nodes[j],true)
			cost.append(nodes[i].distance_to(nodes[j]) if ok else INF_COST)
			next.append(j if ok else -1)
		costs.append(cost)
		links.append(next)
	for k in nodes.size():
		for i in nodes.size():
			var dist:float = costs[i][k]
			if dist >= INF_COST:
				continue
			for j in nodes.size():
				var via:float = dist + costs[k][j]
				if via < costs[i][j]:
					costs[i][j] = via
					links[i][j] = links[i][k]

func route(start:Vector2, goal:Vector2) -> Array[Vector2]:
	var result:Array[Vector2] = []
	if clear(start,goal,true):
		result.append(goal)
		return result
	var ends:Array[int] = []
	for j in nodes.size():
		if clear(nodes[j],goal,true):
			ends.append(j)
	var best := INF_COST
	var begin := -1
	var finish := -1
	for i in nodes.size():
		var a := start.distance_to(nodes[i])
		if a+nodes[i].distance_to(goal) >= best or not clear(start,nodes[i],true):
			continue
		for j in ends:
			var d:float = a+costs[i][j]+nodes[j].distance_to(goal)
			if d < best:
				best = d
				begin = i
				finish = j
	while begin >= 0 and result.size() < nodes.size():
		result.append(nodes[begin])
		if begin == finish:
			break
		begin = links[begin][finish]
	result.append(goal)
	return result

func world_hit(origin:Vector3, dir:Vector3, distance:=120.0) -> float:
	var far := origin+dir*distance
	for box in solids:
		var hit = box.intersects_segment(origin,far)
		if hit != null:
			distance = minf(distance, origin.distance_to(hit))
	if dir.y < -0.001:
		distance = minf(distance,-origin.y/dir.y)
	for axis in [0,2]:
		if absf(dir[axis]) < 0.0001:
			continue
		var edge:float = EXTENT.x if axis == 0 else EXTENT.y
		var t:float = (signf(dir[axis])*edge - origin[axis])/dir[axis]
		if t>0 and origin.y+dir.y*t < 2.8:
			distance = minf(t,distance)
	return distance
