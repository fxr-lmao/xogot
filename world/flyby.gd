extends Node3D

# Distant scenery only. Keep the flight path clear of the playable island.
const S = preload("res://world/shapes.gd")
const RED := "ed4831"
const IVORY := "fff8df"
const BLUE := "1d4059"
var prop: Node3D
var phase := -0.11

func _ready() -> void:
	# Nose points along local X.
	S.oval(self,Vector3.ZERO,Vector3(4.4,1.0,0.94),RED)
	S.oval(self,Vector3(0.22,0.37,0),Vector3(1.52,0.86,0.81),BLUE)
	S.oval(self,Vector3(-0.09,0.44,0),Vector3(0.117,0.79,0.825),IVORY)
	S.box(self,Vector3(0.3,0.01,0),Vector3(1.05,0.12,5.92),RED)
	S.oval(self,Vector3(-1.73,0.055,0),Vector3(1,0.12,2.12),IVORY)
	S.oval(self,Vector3(-1.84,0.35,0),Vector3(0.83,1.24,0.13),RED,Vector3(0,0,23))
	S.tube(self,Vector3(1.86,0,0),Vector3(0.83,0.42,0.83),IVORY,Vector3(0,0,90))
	S.oval(self,Vector3(2.16,0,0),Vector3(0.53,0.45,0.45),RED)
	for side in [-1,1]:
		S.box(self,Vector3(0.3,0.01,side*2.53),Vector3(1.06,0.134,0.44),IVORY)
		S.box(self,Vector3(0.32,-0.31,side*0.68),Vector3(0.09,0.74,0.095),BLUE)
		S.tube(self,Vector3(0.32,-0.67,side*0.68),Vector3(0.41,0.155,0.41),BLUE,Vector3(90,0,0))
	prop = S.joint(self,Vector3(2.1,0,0),"Propeller")
	S.oval(prop,Vector3.ZERO,Vector3(0.067,2.28,0.146),BLUE)
	S.batch(self,false)
	scale = Vector3.ONE*1.55

func _process(delta: float) -> void:
	phase += delta * 0.22
	position = Vector3(29*sin(phase),7.48+1.83*sin(phase*2),-29*cos(phase))
	rotation = Vector3(0.24,-phase,0.11*cos(phase*2))
	prop.rotate_x(32*delta)
