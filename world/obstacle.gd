@tool
extends Node3D
const S = preload("res://world/shapes.gd")
const INK := "203952"
const MILK := "fffbee"
const LEMON := "ffc434"
const AQUA := "11b9b0"
const RED := "fa552a"
@export_enum("Pad","Tunnel","Ramp","Tower","Crate","Windsock") var kind := 0
@export var pad_height := 0.85
@export var deck_width := 3.0

func _ready() -> void:
	match kind:
		0: _pad()
		1: _tunnel()
		2: _ramp()
		3: _tower()
		4: _crate()
		5: _windsock()
	S.batch(self)

func _pad() -> void:
	var w := deck_width
	var h := pad_height
	S.solid(self,Vector3.UP*h*0.5,Vector3(w,h,w))
	S.box(self,Vector3.UP*(h-0.115),Vector3(w,0.23,w),AQUA)
	S.box(self,Vector3.UP*(h-0.267),Vector3(w-0.012,0.075,w-0.012),MILK)
	S.box(self,Vector3.UP*(h-0.30)*0.5,Vector3(w-0.08,h-0.30,w-0.08),"15748a")
	for a in [-1,1]:
		for b in [-1,1]:
			S.box(self,Vector3(a*(w/2-0.136),(h-0.30)*0.5,b*(w/2-0.136)),Vector3(0.22,h-0.30,0.22),INK)
			S.box(self,Vector3(a*(w/2-0.32),h+0.006,b*(w/2-0.13)),Vector3(0.46,0.01,0.085),MILK)
			S.box(self,Vector3(a*(w/2-0.13),h+0.006,b*(w/2-0.32)),Vector3(0.085,0.01,0.46),MILK)
		S.box(self,Vector3(a*0.224,h-0.555,w/2-0.032),Vector3(0.53,0.108,0.034),LEMON,Vector3(0,0,-a*28))

func _tunnel() -> void:
	# 1.34 m of usable clearance. Roof can also be reached from the crates.
	S.solid(self,Vector3(0,1.675,0),Vector3(4.32,0.67,5.2),RED)
	S.box(self,Vector3(0,2.016,0),Vector3(4.05,0.012,4.9),"ff9151")
	for side in [-1,1]:
		S.solid(self,Vector3(side*1.9,0.67,0),Vector3(0.50,1.34,5.2),INK)
		S.box(self,Vector3(side*2.16,0.88,0),Vector3(0.034,0.15,5.19),MILK)
		for end in [-1,1]:
			S.box(self,Vector3(side*1.9,0.66,end*2.61),Vector3(0.46,1.32,0.028),LEMON)
			for i in range(4):
				S.box(self,Vector3(side*1.9,0.18+i*0.31,end*2.635),Vector3(0.46,0.13,0.035),INK,Vector3(0,0,side*24))
			for i in [-1,0,1]:
				S.box(self,Vector3(i*1.04+side*0.162,1.68,end*2.616),Vector3(0.416,0.13,0.031),MILK,Vector3(0,0,side*34))
			S.box(self,Vector3(side*1.4,1.285,end*1.6),Vector3(0.26,0.076,1.45),"fff5ae")
		S.box(self,Vector3(side*1.45,0.013,0),Vector3(0.103,0.016,6.48),LEMON)

func _ramp() -> void:
	# Walk up local -Z from ground to a 3 m platform.
	var angle := rad_to_deg(atan2(3.0,8.0))
	var length := sqrt(73.0)
	S.solid(self,Vector3(0,1.36,0),Vector3(3.8,0.30,length),"bf764b",Vector3(angle,0,0))
	for i in range(16):
		var t := i / 16.0 + 0.03125
		S.box(self,Vector3(0,t*3+0.03,4-t*8),Vector3(3.78,0.024,0.492),"efaa61",Vector3(angle,0,0))
	for side in [-1,1]:
		S.box(self,Vector3(side*1.78,1.56,0),Vector3(0.15,0.06,length),MILK,Vector3(angle,0,0))
		for i in range(1,5):
			S.solid(self,Vector3(side*1.64,i*0.348,4-i*1.95),Vector3(0.23,i*0.696,0.23),INK)
	S.solid(self,Vector3(0,2.8,-5.95),Vector3(3.8,0.4,4.1),AQUA)
	for x in [-1.6,1.6]:
		S.solid(self,Vector3(x,1.3,-7.73),Vector3(0.28,2.6,0.28),INK)

func _tower() -> void:
	S.solid(self,Vector3(0,2.4,0),Vector3(3.7,4.8,3.7),MILK)
	S.box(self,Vector3(0,0.5,0),Vector3(3.74,1.0,3.74),RED)
	S.box(self, Vector3(0,1.04,1.886),Vector3(1.14,2.08,0.05),INK)
	S.box(self, Vector3(0,1.52,1.92),Vector3(0.88,0.61,0.04),"6acbdc")
	for i in range(6):
		for j in range(2):
			var x := (i-2.5)*0.616
			var y := 3.44 + j*0.616
			if (i+j)%2 == 0:
				for side in [-1,1]:
					S.box(self,Vector3(x,y,side*1.858),Vector3(0.616,0.616,0.024),RED)
					S.box(self,Vector3(side*1.858,y,x),Vector3(0.024,0.616,0.616),RED)
	S.solid(self,Vector3(0,4.77,0),Vector3(5.46,0.36,5.46),INK)
	S.solid(self,Vector3(0,5.78,0),Vector3(4.73,1.66,4.73),"2588a1")
	for side in [-1,1]:
		for i in range(5):
			var x := (i-2)*1.16
			S.box(self,Vector3(x,5.78,side*2.372),Vector3(0.116,1.67,0.116),INK)
			S.box(self,Vector3(side*2.372,5.78,x),Vector3(0.116,1.67,0.116),INK)
		S.box(self,Vector3(0,6.36,side*2.37),Vector3(4.68,0.21,0.02),"72d4d8")
	S.solid(self,Vector3(0,6.72,0),Vector3(5.34,0.30,5.34),MILK)
	S.box(self,Vector3(0,6.94,0),Vector3(5.18,0.16,5.18),RED)
	S.tube(self,Vector3(0,7.88,0),Vector3(0.12,1.94,0.12),INK)
	S.oval(self,Vector3(0,8.87,0),Vector3.ONE*0.34,LEMON)
	S.tube(self,Vector3(-1.09,7.38,0),Vector3(0.94,0.72,0.94),INK)
	S.oval(self,Vector3(-1.09,7.88,0),Vector3.ONE*1.64,MILK)

func _crate() -> void:
	S.solid(self,Vector3.UP*0.525,Vector3(1.05,1.05,1.05),"cb7641")
	for side in [-1,1]:
		for k in [-1,1]:
			S.box(self,Vector3(side*0.461,0.525,k*0.461),Vector3(0.149,1.065,0.149),"ffbc68")
			S.box(self,Vector3(0,0.525+side*0.456,k*0.466),Vector3(1.067,0.15,0.15),"ffbc68")
			S.box(self,Vector3(k*0.466,0.525+side*0.456,0),Vector3(0.15,0.15,1.067),"ffbc68")
		S.box(self,Vector3(0,0.525,side*0.526),Vector3(1.081,0.132,0.035),"ffbc68",Vector3(0,0,45))
		S.box(self,Vector3(side*0.526,0.525,0),Vector3(0.035,0.132,1.081),"ffbc68",Vector3(45,0,0))

func _windsock() -> void:
	S.solid(self,Vector3(0,2.4,0),Vector3(0.132,4.8,0.132),INK)
	S.tube(self,Vector3.UP*0.25,Vector3(0.42,0.5,0.42),MILK)
	S.oval(self,Vector3.UP*4.8,Vector3.ONE*0.214,LEMON)
	for i in range(6):
		var w := 0.82-i*0.086
		S.tube(self,Vector3(0.34+i*0.343,4.42-i*0.089,0),Vector3(w,0.385,w),RED if i%2==0 else MILK,Vector3(0,0,75))
