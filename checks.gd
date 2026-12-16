extends SceneTree
const World=preload("res://world.gd")
const Store=preload("res://store.gd")

func _initialize():
	var meta=Store.new().defaults()
	var w=World.new()
	for seed_value in 35:
		w.start(meta,seed_value,seed_value%5,seed_value%4)
		var d=w.d
		assert(w.connected())
		var types=[0,0,0,0,0]
		var available=false
		for id in d.hand:
			types[World.CARDS[id].kind]+=1
			if World.CARDS[id].get("gold",0)>0: available=true
		assert(types==[4,4,2,1,1] and available)
		assert(d.shop.size()==5 and d.rolls==0 and d.gold==World.GOLD)
		var other=World.new()
		other.start(meta,seed_value,seed_value%5,seed_value%4)
		assert(d.land==other.d.land and d.shop==other.d.shop and d.hand==other.d.hand)
	print("35 seeds reproducible")
	var saved=w.snapshot().duplicate(true)
	var seen={}
	var covered={}
	for i in World.RULES.size():
		w.load_run(meta,saved.duplicate(true))
		var rule=World.RULES[i]
		var key=rule[0].duplicate()
		key.sort()
		assert(str(key) not in seen)
		seen[str(key)]=true
		var d=w.d
		d.land=[]
		var p=Vector2(960,720)
		for id in rule[0]:
			covered[id]=true
			match World.CARDS[id].kind:
				0,1: w.add(id,p)
				2: d.effects.append({"id":id,"p":p,"t":5})
				3: d.land.append({"id":id,"p":p})
				4: d.orders[id]=1
			p.x+=32
		w.links()
		assert(i in w.active)
		d.units.erase(2)
		w.links()
		assert(i not in w.active)
	assert(covered.size()==180)
	print(seen.size()," recipes activate and expire")
	w.start(meta,1,1,1)
	var d=w.d
	d.land=[]
	w.rebuild()
	w.add(60,Vector2(304,624))
	w.add(61,Vector2(304,656))
	w.add(61,Vector2(304,688))
	var forge=w.add(69,Vector2(336,656))
	d.land.append({"id":135,"p":Vector2(384,608)})
	w.rebuild()
	w.links()
	assert(w.income==8+4+4+20)
	forge.hp=0
	w.casualties()
	assert(w.income==8+4+4+16)
	assert(w.open(Vector2i(10,20)))
	var entrances=w.entrances(d.units[0])
	for j in entrances.size()-1: w.nav.set_point_solid(entrances[j])
	assert(not w.valid(76,Vector2(entrances.back())*32+Vector2.ONE*16))
	w.rebuild()
	assert(w.connected())
	d.gold=5000
	for i in 4: assert(w.upgrade())
	assert(d.shop.size()==10 and d.rolls==4)
	for i in 8:
		assert(w.upgrade(i))
		assert(not w.upgrade(i))
	d.lock=2
	var locked=d.shop[2]
	w.daily()
	assert(d.shop[2]==locked and d.rolls==5)
	for j in 4: assert(w.buy(j))
	assert(d.hand.size()==17)
	print("Economy, route guard and shop PASS")
	quit()
