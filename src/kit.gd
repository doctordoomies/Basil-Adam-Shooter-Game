extends RefCounted
## Primitive batches are built once. Mesh resources are shared across the
## level, the nine animated characters and the foreground view model.
const FONT = preload("res://fonts/BarlowCondensed-Bold.ttf")
static var meshes := {}
static var mats := {}
static var grain:Texture2D
var root:Node3D
var batches := {}
var surface := 0
var cast := true
var layer := 1

func _init(parent:Node3D,style:=0,mask:=1):
	root = parent
	surface = style
	layer = mask
	cast = mask==1

static func mesh(shape:int) -> Mesh:
	if meshes.has(shape): return meshes[shape]
	var m:PrimitiveMesh
	if shape==0:
		m = BoxMesh.new()
	elif shape==1:
		m = SphereMesh.new()
		m.radial_segments = 12
		m.rings = 7
	else:
		m = CylinderMesh.new()
		m.height = 1
		m.rings = 0
		m.radial_segments = shape
	meshes[shape] = m
	return m

static func material(style:int) -> StandardMaterial3D:
	if mats.has(style): return mats[style]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.85
	if style==1:
		m.metallic = 0.20
		m.roughness = 0.34
	elif style==2:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif style==3 or style==4:
		if grain==null:
			var noise := FastNoiseLite.new()
			noise.frequency = 0.022
			noise.fractal_octaves = 5
			var im := noise.get_seamless_image(384,384,false,false,0.15)
			im.convert(Image.FORMAT_RGB8)
			var rng:=RandomNumberGenerator.new()
			rng.seed = 16
			for y in im.get_height():
				for x in im.get_width():
					var f := clampf(0.77+im.get_pixel(x,y).r*0.26+rng.randf_range(-0.05,0.05),0.0,1.0)
					im.set_pixel(x,y,Color(f,f,f))
			im.generate_mipmaps()
			grain = ImageTexture.create_from_image(im)
		m.albedo_texture = grain
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE*(0.28 if style==3 else 0.14)
	elif style==5:
		m.metallic = 0.16
		m.roughness = 0.26
	mats[style] = m
	return m

func part(shape:int,p:Vector3,size:Vector3,color:Color,rot:=Vector3.ZERO,style:=-1):
	var key := Vector2i(shape,style if style>=0 else surface)
	if not batches.has(key): batches[key] = []
	var xf := Transform3D(Basis.from_euler(rot).scaled_local(size),p)
	batches[key].append([xf,color])

func box(p:Vector3,s:Vector3,c:Color,r:=Vector3.ZERO,style:=-1):
	part(0,p,s,c,r,style)

func ell(p:Vector3,s:Vector3,c:Color,r:=Vector3.ZERO,style:=-1):
	part(1,p,s,c,r,style)

func tube(p:Vector3,radius:float,h:float,c:Color,r:=Vector3.ZERO,sides:=12,style:=-1):
	part(sides,p,Vector3(radius*2,h,radius*2),c,r,style)

func bar(a:Vector3,b:Vector3,w:float,h:float,c:Color,style:=-1):
	var d := a.direction_to(b)
	var v := Vector3.RIGHT if absf(d.y)>0.99 else Vector3.UP
	var r := Basis.looking_at(d,v).get_euler()
	box((a+b)/2.0,Vector3(w,h,a.distance_to(b)),c,r,style)

func pipe(a:Vector3,b:Vector3,r:float,c:Color,sides:=10,style:=-1):
	var rot := Basis(Quaternion(Vector3.UP,a.direction_to(b))).get_euler()
	tube((a+b)*0.5,r,a.distance_to(b),c,rot,sides,style)

func label(s:String,p:Vector3,scale_m:float,c:Color,rot:=Vector3.ZERO,lit:=true) -> Label3D:
	var l:=Label3D.new()
	l.font = FONT
	l.font_size = 128
	l.outline_size = 0
	l.text = s
	l.pixel_size = scale_m/88.0
	l.modulate = c
	l.position = p
	l.rotation = rot
	l.shaded = lit
	l.layers = layer
	l.double_sided = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	root.add_child(l)
	return l

func flush():
	for key:Vector2i in batches:
		var group:Array = batches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh(key.x)
		mm.instance_count = group.size()
		for i in group.size():
			mm.set_instance_transform(i,group[i][0])
			mm.set_instance_color(i,group[i][1])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = mm
		instance.material_override = material(key.y)
		instance.layers = layer
		if not cast: instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(instance)
	batches.clear()
