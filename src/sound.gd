extends Node
## Synthesized one-shots avoid runtime file streaming. Body, noise, transient
## and a short filtered tail are mixed once during map load.
const RATE:=22050
var sounds:Dictionary={}
var rng:=RandomNumberGenerator.new()
var local:Array[AudioStreamPlayer]=[]
var spatial:Array[AudioStreamPlayer3D]=[]
var cursor:=0
var world_cursor:=0
var volume:=0.75

func _ready():
	rng.seed=1772
	make("shot",0.48,132,0.88,0.17,16,1.0)
	make("heavy",0.73,94,0.9,0.134,12,1.0)
	make("pistol",0.32,226,0.86,0.23,22,1.0)
	make("bot",0.39,175,0.95,0.17,19,1.0)
	make("step",0.17,74,0.78,0.12,30,0.45)
	make("reload",0.96,741,0.97,0.55,23,0.58,[0.0,0.22,0.68])
	make("hit",0.11,1055,0.24,0.52,38,0.47)
	make("head",0.18,1624,0.18,0.6,33,0.51)
	make("kill",0.55,630,0.06,1,16,0.45,[0.0,0.076,0.13])
	make("hurt",0.28,94,0.49,0.36,18,0.85)
	make("click",0.12,890,0.68,0.54,69,0.38)
	make("buy",0.3,792,0.11,0.4,25,0.34,[0.0,0.082])
	make("deny",0.17,168,0.1,0.56,20,0.4)
	make("beep",0.11,1080,0.003,0.4,17,0.33)
	make("boom",1.65,59,0.94,0.076,3.85,1.0)
	make("go",0.74,262,0.035,1,10,0.4,[0.0,0.109,0.205])
	make("plant",0.8,552,0.068,1,13,0.46,[0.0,0.09,0.23,0.39])
	make("scan",0.7,513,0.18,0.36,8,0.45,[0.0,0.13,0.22])
	make("smoke",1.26,96,0.98,0.18,4,0.64)
	make("win",1.54,293.7,0.03,0.38,5,0.37,[0.0,0.16,0.32,0.49])
	make("loss",1.67,164.8,0.04,0.38,5,0.46,[0.0,0.23,0.46])
	for i in 12:
		var s:=AudioStreamPlayer.new()
		add_child(s)
		local.append(s)
	for i in 24:
		var s:=AudioStreamPlayer3D.new()
		add_child(s)
		s.unit_size=4
		s.max_distance=44
		s.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		spatial.append(s)

func make(key:String,duration:float,hz:float,noise:float,tone:float,decay:float,level:float,hits:=[0.0]):
	var audio:=AudioStreamWAV.new()
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate=RATE
	var buffer:=PackedByteArray()
	var size:=int(RATE*duration)
	buffer.resize(size*2)
	var low:=0.0
	for i in size:
		var t:=float(i)/RATE
		var sample:=0.0
		var n:=rng.randf_range(-1.0,1.0)
		low+=tone*(n-low)
		for j in hits.size():
			var u:float=t-hits[j]
			if u<0: continue
			var ratio:float=([1,0.84,0.75] if key=="loss" else [1,1.25,1.5,2.0])[j]
			var freq:=hz*ratio
			var v:=TAU*freq*u
			if noise>0.65: v+=freq*0.055*(1.0-exp(-u*70))
			var body:=sin(v)*0.76+sin(v*2.008)*0.19
			var dry:=low*1.66+n*exp(-u*130.0)*0.59
			sample+=((1-noise)*body+noise*dry)*exp(-u*decay)*minf(1,u*3300)
			if key in ["shot","bot","heavy","pistol","boom"]:
				sample+=0.62*sin(v)*exp(-u*decay*1.92)
				sample+=low*0.32*exp(-u*decay*0.48)
		buffer.encode_s16(i*2,int(clampf(sample*level,-1,1)*30000*minf(1,(duration-t)*95)))
	audio.data=buffer
	sounds[key]=audio

func play(key:String,actor=null):
	if volume<=0: return
	var stream
	if actor!=null:
		stream=spatial[world_cursor]
		world_cursor=(world_cursor+1)%spatial.size()
		stream.global_position=actor.chest()
	else:
		stream=local[cursor]
		cursor=(cursor+1)%local.size()
	stream.stream=sounds[key]
	stream.pitch_scale=rng.randf_range(0.95,1.06) if key in ["step","shot","bot","heavy","hurt","hit","pistol"] else 1.0
	stream.volume_db=linear_to_db(volume)-(7 if actor!=null else 3)
	stream.play()
