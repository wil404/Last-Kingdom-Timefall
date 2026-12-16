extends SceneTree
const World=preload("res://world.gd")
const Store=preload("res://store.gd")
func _initialize():
	var meta=Store.new().defaults()
	var counts=[0,0,0,0,0]
	var roles=[]
	for c in World.CARDS:
		counts[c.kind]+=1
		if not c.kind: roles.append(str(c.role)+c.skill)
	assert(counts==[60,40,35,20,25])
	var wins=0
	for run in 10:
		var w=World.new()
		w.start(meta,run,run%5,1)
		var d=w.d
		for i in 4:
			assert(w.play(4,Vector2(314+i*34,624)))
			w.order(d.units[2+i],World.KEEP,1)
		for j in 1600:
			w.step()
			if d.result: break
		if d.result==1: wins+=1
	print("Opening rush: ",wins,"/10 wins")
	var practical=0
	for run in 5:
		var w=World.new()
		w.start(meta,run,run,0)
		var d=w.d
		var sent=false
		for j in 2000:
			if j%50==0:
				for slot in d.shop.size():
					var id=d.shop[slot]
					if id>=0 and id<60: w.buy(slot)
				for i in range(d.hand.size()-1,-1,-1):
					var id=d.hand[i]
					if id<60:
						w.play(i,Vector2(350,624))
					elif id in [155,157]: w.play(i,World.HOME)
				if j==650:
					sent=true
					for u in d.units.values():
						if not u.team and not u.b: w.order(u,World.KEEP,1)
			w.step()
			if d.result: break
		print("Starter campaign ",run," outcome ",d.result," after ",d.time," army ",d.units.size())
		if d.result==1 and sent: practical+=1
	assert(practical>0)
	for id in 180: meta.levels[id]=5
	for faction in 5:
		var w=World.new()
		w.start(meta,54321+faction,faction,1)
		var d=w.d
		assert(w.connected())
		for j in 121: w.step()
		assert(d.units.size()>=3)
		for j in 7:
			var u=w.add([1,7,18,30,35,40,46][j],Vector2(350+j*20,624))
			w.order(u,World.KEEP,1)
		for j in 1800:
			w.step()
			if d.result: break
		print("faction ",faction," outcome ",d.result," after ",d.time, " base ",d.units[1].hp)
		if d.result==1:
			assert(w.settle()>0)
			assert(w.settle()==0)
	assert(meta.wins>=1)
	for id in 180:
		var w=World.new()
		w.start(meta,123,0,0)
		var d=w.d
		var p=Vector2(350,620)
		var squad=w.add(18,Vector2(408,620))
		var enemy=w.add(25,Vector2(414,620),1)
		if id>=100 and id<135:
			p=enemy.p
			if id==104: p=World.KEEP
			if id==129: p=World.HOME
			if id==116:
				var dead=w.add(0,p)
				dead.hp=-10
				w.casualties()
		d.hand=[id]
		var success=w.play(0,p,[squad.key])
		if not success: print("Cannot place ",id)
		assert(success)
		for j in 12: w.step()
		assert(d.hand.size()!=1 or d.hand[0]!=id)
	print("180 CARD SCENARIOS PASS")
	quit()
