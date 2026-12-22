extends Node3D
const Kit:=preload("res://src/kit.gd")
const Unit:=preload("res://src/unit.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("141e30")
const ARMOR:=Color("2c3c4c")
const BELT:=Color("495061")
const SAND:=Color("b2a081")
var legs: Array[Node3D]=[]
var torso := Node3D.new()
var flash := Node3D.new()
var pack := Node3D.new()
var team_color:Color
var shoulder:Color

func dress(a:Unit):
	a.model=self
	team_color=Color("29edca") if a.team==0 else Color("ff4544")
	shoulder=Color("177a85") if a.team==0 else Color("bc3641")
	var cloth:=Color("404b54") if a.team==0 else Color("54424b")
	var k:Kit
	for s in [-1,1]:
		var leg:=Node3D.new()
		add_child(leg)
		legs.append(leg)
		leg.position=Vector3(0.14*s,0.88,0)
		k=Kit.new(leg)
		k.pipe(Vector3.ZERO,Vector3(s*0.048,-0.423,-0.052),0.122,cloth)
		k.pipe(Vector3(s*0.048,-0.423,-0.05),Vector3(s*0.055,-0.79,0.01),0.092,INK)
		k.box(Vector3(s*0.04,-0.43,-0.119),Vector3(0.19,0.19,0.112),BELT,X*0.14)
		k.box(Vector3(s*0.054,-0.78,-0.045),Vector3(0.207,0.185,0.33),INK)
		k.box(Vector3(s*0.054,-0.835,-0.048),Vector3(0.216,0.074,0.345),ARMOR)
		k.box(Vector3(s*0.145,-0.22,-0.016),Vector3(0.087,0.203,0.18),ARMOR)
		k.flush()
	add_child(torso)
	k=Kit.new(torso)
	k.ell(Vector3(0,0.96,0),Vector3(0.54,0.38,0.42),INK)
	k.box(Vector3(0,1.205,0),Vector3(0.48,0.495,0.337),cloth)
	k.box(Vector3(0,1.25,-0.098),Vector3(0.5,0.41,0.255),ARMOR)
	k.box(Vector3(0,0.968,0),Vector3(0.534,0.109,0.408),INK)
	for j in 4:
		k.box(Vector3(-0.17+j*0.114,1.125,-0.24),Vector3(0.097,0.165,0.1),BELT)
	k.box(Vector3(0,1.26,0.176),Vector3(0.421,0.424,0.188),INK)
	k.box(Vector3(0,1.348,0.273),Vector3(0.36,0.055,0.015),team_color,Vector3.ZERO,2)
	for s in [-1,1]:
		k.box(Vector3(0.205*s,1.34,-0.208),Vector3(0.065,0.26,0.061),shoulder)
		k.ell(Vector3(0.303*s,1.358,0),Vector3(0.234,0.255,0.307),shoulder)
		var elbow:=Vector3(0.366*s,1.1,-0.129)
		var hand:=Vector3(0.11+0.038*s,1.315,-0.548+s*0.218)
		k.pipe(Vector3(0.311*s,1.329,0),elbow,0.093,cloth)
		k.pipe(Vector3(0.321*s,1.298,-0.018),Vector3(0.34*s,1.239,-0.053),0.102,team_color,10,2)
		k.pipe(elbow,hand,0.082,ARMOR)
		k.ell(hand,Vector3(0.164,0.157,0.184),INK)
		for d in [-1,1]:
			k.box(Vector3(s*0.12,1.312,0.286*d),Vector3(0.155,0.053,0.022),team_color,Z*s*0.48,2)
	k.tube(Vector3(0,1.48,0),0.117,0.19,INK)
	k.ell(Vector3(0,1.613,-0.025),Vector3(0.35,0.391,0.37),INK)
	k.ell(Vector3(0,1.735,-0.008),Vector3(0.41,0.28,0.451),ARMOR)
	k.box(Vector3(0,1.688,-0.107),Vector3(0.391,0.066,0.304),INK)
	k.box(Vector3(0,1.64,-0.198),Vector3(0.3,0.077,0.043),Color("ffb440") if a.team else FOAM,Vector3.ZERO,2)
	k.box(Vector3(0,1.545,-0.17),Vector3(0.168,0.138,0.107),BELT)
	for s in [-1,1]:
		k.tube(Vector3(s*0.187,1.636,0),0.094,0.073,shoulder,Z*PI/2)
	k.box(Vector3(0.115,1.383,-0.503),Vector3(0.103,0.135,0.86),INK)
	k.box(Vector3(0.115,1.403,-0.65),Vector3(0.108,0.064,0.412),BELT)
	k.box(Vector3(0.115,1.481,-0.388),Vector3(0.092,0.094,0.152),INK)
	k.box(Vector3(0.115,1.244,-0.548),Vector3(0.078,0.203,0.115),INK,X*0.24)
	k.pipe(Vector3(0.115,1.394,-0.919),Vector3(0.115,1.394,-1.071),0.027,INK)
	k.flush()
	torso.add_child(flash)
	flash.position=Vector3(0.115,1.394,-1.11)
	k=Kit.new(flash,2)
	k.ell(Vector3.ZERO,Vector3(0.178,0.165,0.386),Color("ffda68"))
	k.flush()
	torso.add_child(pack)
	k=Kit.new(pack)
	k.box(Vector3(0,1.217,0.341),Vector3(0.34,0.324,0.14),Color("e78725"))
	k.box(Vector3(0,1.217,0.419),Vector3(0.194,0.119,0.02),Color("fff5aa"),Vector3.ZERO,2)
	k.flush()

const FOAM:=Color("98f4ec")
func pose(a:Unit,has_pack:bool,hidden:bool):
	visible=not hidden and a.fall<1.0
	if not visible: return
	position=a.point()-Y*maxf(0,a.fall-0.65)*1.7
	rotation=Vector3(a.fall*1.35,atan2(-a.facing.x,-a.facing.y),a.fall*0.31)
	flash.visible=a.flash>0.015 and a.alive
	pack.visible=has_pack
	var stride:=minf(1,a.vel.length()/3.5)
	for i in 2:
		legs[i].rotation.x=sin(a.walk_phase)*0.50*stride*(1 if i==0 else -1)
	torso.position.y=absf(cos(a.walk_phase))*0.036*stride-0.22*minf(a.interaction,1)
	torso.rotation.x=-0.055*stride+0.15*a.hurt
	torso.rotation.z=sin(a.walk_phase)*0.045*stride
