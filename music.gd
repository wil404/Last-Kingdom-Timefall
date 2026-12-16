extends Node
var opt=[]
var fx=[]
var cooldown={}
var band=[]
var beat=0
var timer=0.0
var mode=0
const SONGS=[
	[0,7,12,15,14,7,10,7, -5,2,7,10,9,7,2,7, -2,5,10,14,12,10,5,2, -7,0,4,7,10,7,4,0],
	[0,4,7,12,11,7,4,7,5,9,12,16,14,12,9,7,2,5,9,14,12,9,5,2,-5,2,7,11,9,7,2,7],
	[0,0,7,0,3,7,10,7,-2,-2,5,7,8,7,5,2,-4,-4,3,7,8,10,12,8,-5,2,7,2,11,7,2,7],
	[0,4,7,12,16,19,16,12,5,9,12,17,19,16,12,7],
	[12,7,3,0,10,5,2,-2,8,3,0,-4,7,2,-1,-5]]
var notes={}

func player():
	var p=AudioStreamPlayer.new()
	add_child(p)
	return p

func _ready():
	for i in 12:
		fx.append(player())
		fx[i].stream=tone([610,1040,735,880,107,158,490,281,55,390,681,77][i],0.13 if i in [0,4,9,10,11] else 0.39,i)
	for i in 10: band.append(player())
	for i in range(-19,22): notes[i]=tone(196*pow(2,i/12.0),1.1,-1)

func tone(freq,length,kind):
	var data=PackedByteArray()
	data.resize(int(16000*length))
	var phase=0.0
	for i in data.size():
		var t=float(i)/data.size()
		phase+=TAU*freq/16000*(1.0 if kind<0 else (1.0+0.65*t if kind in [1,2,3,6] else 1.0-0.7*t))
		var v=sin(phase)+0.4*sin(phase*2.003)+0.19*sin(phase*3)
		if kind in [4,5,8,9,10,11]: v=v*0.42+randf_range(-1,1)
		data[i]=int(v*66*pow(1-t,3)*minf(1,t*120))&255
	var a=AudioStreamWAV.new()
	a.mix_rate=16000
	a.format=AudioStreamWAV.FORMAT_8_BITS
	a.data=data
	return a

func play(i):
	var now=Time.get_ticks_msec()
	if cooldown.get(i,0)>now: return
	cooldown[i]=now+100
	fx[i].volume_db=linear_to_db(opt[0]*opt[3 if i in [0,2,3] else 2]*0.00006)
	fx[i].play()

func _process(delta):
	if not opt: return
	timer-=delta
	if timer>0: return
	timer=[0.26,0.3,0.17,0.24,0.43][mode]
	var song=SONGS[mode]
	var n=beat%song.size()
	for i in 2:
		if i and beat%4: continue
		var p=band[beat%8 if not i else 8+beat/4%2]
		p.stream=notes[song[n] if not i else song[n-n%8]-12]
		p.volume_db=linear_to_db(opt[0]*opt[1]*0.000045)
		p.play()
	beat+=1

func silence():
	set_process(false)
	for p in band+fx:
		p.stop()
		p.stream=null

