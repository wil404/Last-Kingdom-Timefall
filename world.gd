extends "res://balance.gd"
signal sound(id)
signal event(code, id)
signal checkpoint
var rng = RandomNumberGenerator.new()
var nav = AStarGrid2D.new()
var d = {}
var meta = {}
var flags = {}
var active = {}
var objects = {}
var local = {}
var income = 0
var shots = []
var particles = []
var fight = 0.0
const HOME = Vector2(208,624)
const KEEP = Vector2(1840,624)
const EMPTY = Vector2(-1,-1)
const BLOCK = [135,136,142,143,144,149,150]
const GOOD = ["heal","faith","rally","guard","haste","clean","armor","drain","crit","repair","flame","ward","rebirth"]
const SPAWNS = {"ent":55,"golem":51}
const ROWS = ["kills","loss","built","razed","earned","spent","bought","links"]
func _init():
	nav.region = Rect2i(0,0,W,H)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()

func start(profile, number, faction, diff):
	meta = profile
	rng.seed = number
	d = {"uid":str(Time.get_unix_time_from_system()),"number":number,"faction":faction,"diff":diff,"time":0.0,"day":1,"gold":GOLD,"hand":[],"shop":[],"tier":0,"perks":[],"rolls":0,"lock":-1,"units":{},"land":[],"next":0,"orders":{},"effects":[],"dead":[],"result":0,"stats":{},"seen":[],"ai":12.0,"plan":13.0,"goal":0,"groups":{},"tick":0,"shots":[],"levels":meta.levels.duplicate(),"spec":meta.spec.duplicate(),"pool":meta.levels.keys()}
	for k in ROWS: d.stats[k]=0
	shots=d.shots
	add(73,HOME,0,true)
	add(73,KEEP,1,true)
	rebuild()
	for i in 235:
		var id = [135,136,137,138,139,139,139,140,141,142,143,145,147,148,150,151,154][rng.randi_range(0,16)]
		var p = center(id,Vector2(rng.randi_range(1,W-2),rng.randi_range(1,H-2))*32)
		if min(p.distance_to(HOME),p.distance_to(KEEP))<220 or abs(p.y-624)<80: continue
		if valid(id,p):
			d.land.append({"id":id,"p":p})
			mark(id,p)
	for k in [1,0,2,3,4]:
		var options = pool(k)
		for j in [4,4,2,1,1][k]:
			var id = pick(options)
			if k==1 and j==0: id=pick(options.filter(func(v):return CARDS[v].gold>0))
			d.hand.append(id)
			if options.size()>1: options.erase(id)
	links()
	refresh()

func load_run(profile,data):
	meta=profile
	d=data
	rng.state=d.random
	shots=d.shots
	rebuild()
	links()

func snapshot():
	d.random=rng.state
	return d

func pool(kind):
	return d.pool.filter(func(v):return CARDS[v].kind==kind)

func pick(a):
	return a[rng.randi_range(0,a.size()-1)]

func lv(id):
	return d.levels.get(id,1)

func has(k):
	return flags.get(k,0)

func grant(k,n=1):
	flags[k]=mini(3,has(k)+n)

func gain(n):
	d.gold+=n
	d.stats.earned+=n
	sound.emit(1)

func pay(n):
	if n>d.gold: return false
	d.gold-=n
	d.stats.spent+=n
	sound.emit(2)
	return true

func price(id):
	return maxi(5,roundi(CARDS[id].cost*maxf(0.52,1.0-0.09*has("discount")-0.09*int(4 in d.perks)-0.025*(lv(id)-1))))

func slots():
	return SLOTS[d.tier]+int(0 in d.perks)+int(6 in d.perks)+int(7 in d.perks)+has("slot")

func stock(i):
	if i==0 and 7 in d.perks:
		var rare=d.pool.filter(func(v):return CARDS[v].rare>=2)
		if rare: return pick(rare)
	if i==1 and 6 in d.perks: return rng.randi_range(0,179)
	return pick(d.pool)

func refresh():
	for i in maxi(slots(),d.lock+1):
		if i>=d.shop.size(): d.shop.append(stock(i))
		elif i!=d.lock: d.shop[i]=stock(i)
	d.shop.resize(maxi(slots(),d.lock+1))
	d.lock=-1

func buy(i):
	var id=d.shop[i]
	if id<0 or not pay(price(id)): return false
	d.shop[i]=-1
	if d.lock==i: d.lock=-1
	d.hand.append(id)
	d.stats.bought+=1
	if 5 in d.perks and d.stats.bought%4==0: d.hand.append(id)
	return true

func upgrade(i=-1):
	if i<0:
		if d.tier==4 or not pay(COST[d.tier]): return false
		d.tier+=1
		d.rolls+=1
	else:
		if i in d.perks or not pay(PERKS[i]): return false
		d.perks.append(i)
		if i==1: d.rolls+=1
		if i==6 or i==7: d.shop[7-i]=stock(7-i)
	while d.shop.size()<slots(): d.shop.append(stock(d.shop.size()))
	sound.emit(3)
	return true

func reroll():
	if d.rolls<=0 or not pay(0 if 2 in d.perks else 8): return false
	d.rolls-=1
	refresh()
	return true

func add(id,p,team=0,base=false):
	var c=CARDS[id]
	var level=1 if team or base else lv(id)
	var b=c.kind==1
	var count=1 if b else c.n+int(level>=2)*maxi(1,c.n/4)+int(c.skill=="mass")*4
	var hp=MAIN_HP if base else c.hp*count
	if b and not base: hp*=1+0.18*(level-1)
	if team: hp*=DIFFICULTY[d.diff]*(1+minf(1.5,d.day*0.045))
	var key=d.next
	d.next+=1
	var u={"key":key,"id":id,"p":p,"team":team,"base":base,"b":b,"hp":float(hp),"maxhp":float(hp),"count":count,"level":level,"cd":0.0,"status":{},"goal":EMPTY,"target":-1,"path":[],"last":EMPTY,"walk":false,"hit":0.0,"attack":0.0,"state":"idle","revived":false}
	d.units[key]=u
	return u

func cell(p):
	return Vector2i((p/32).floor())

func center(id,p):
	var c=CARDS[id]
	if c.kind not in [1,3]: return p
	return (p/32).floor()*32+Vector2.ONE*(16 if c.size%2 else 0)

func area(id,p):
	var s=Vector2i.ONE*CARDS[id].size
	return Rect2i(cell(p-Vector2(s)*16),s)

func mark(id,p):
	var r=area(id,p)
	for x in range(r.position.x,r.end.x):
		for y in range(r.position.y,r.end.y):
			objects[Vector2i(x,y)]=id
	if id in BLOCK or (CARDS[id].kind==1 and id!=77): nav.fill_solid_region(r)

func rebuild():
	nav.fill_solid_region(nav.region,false)
	objects.clear()
	for l in d.land: mark(l.id,l.p)
	for u in d.units.values():
		if u.b: mark(u.id,u.p)
		else: u.last=EMPTY;u.path=[]

func open(t):
	return nav.is_in_boundsv(t) and not nav.is_point_solid(t)

func nearest(p):
	var a=cell(p)
	for r in 8:
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				var t=a+Vector2i(x,y)
				if open(t): return t
	return Vector2i(-1,-1)

func entrances(u):
	var r=area(u.id,u.p)
	var result=[]
	for i in r.size.x:
		for t in [r.position+Vector2i(i,-1),r.position+Vector2i(i,r.size.y),r.position+Vector2i(-1,i),r.position+Vector2i(r.size.x,i)]:
			if open(t): result.append(t)
	return result

func connected():
	var west=entrances(d.units[0])
	var east=entrances(d.units[1])
	for a in west:
		for b in east:
			if nav.get_id_path(a,b): return true
	return false

func approach_building(u,v,speed):
	var options=entrances(v)
	options.sort_custom(func(a,b):return a.distance_squared_to(cell(u.p))<b.distance_squared_to(cell(u.p)))
	for t in options:
		var p=Vector2(t)*32+Vector2.ONE*16
		approach(u,p,speed)
		if u.walk: return
	if u.target==v.key: u.target=-1

func valid(id,p,selection=[]):
	var c=CARDS[id]
	if not nav.is_in_boundsv(cell(p)): return false
	if c.kind==4: return id not in d.orders or id in [155,164,165]
	if c.kind==2:
		if c.skill=="blink": return open(cell(p)) and selection.any(func(k):return k in d.units and not d.units[k].b)
		if c.skill=="raise": return d.dead.any(func(g):return g.team==0 and g.p.distance_to(p)<=radius(id))
		if c.skill in SPAWNS: return open(cell(p))
		if c.skill in ["fire","storm","poison"]: return true
		return d.units.values().any(func(u):return eligible(u,id,p))
	if c.kind in [0,1] and not d.units.values().any(func(u):return not u.team and u.b and u.p.distance_to(p)<(355 if u.base else 185)): return false
	if c.kind==0: return open(cell(p))
	var rect=area(id,p)
	if not nav.region.encloses(rect): return false
	for x in range(rect.position.x,rect.end.x):
		for y in range(rect.position.y,rect.end.y):
			if Vector2i(x,y) in objects: return false
	if id in BLOCK or c.kind==1:
		for u in d.units.values():
			if not u.b and rect.has_point(cell(u.p)): return false
		nav.fill_solid_region(rect)
		var good=connected()
		nav.fill_solid_region(rect,false)
		return good
	return true

func play(i,p,selection=[]):
	var id=d.hand[i]
	var c=CARDS[id]
	p=center(id,p)
	if not valid(id,p,selection): return false
	d.hand.remove_at(i)
	match c.kind:
		0: add(id,p)
		1:
			add(id,p)
			d.stats.built+=1
			rebuild()
		2: cast(id,p,selection)
		3:
			d.land.append({"id":id,"p":p,"level":lv(id)})
			rebuild()
		4:
			if id not in [155,164,165]: d.orders[id]=lv(id)
			else: d.effects.append({"id":id,"p":EMPTY,"t":15+lv(id)*5})
			match id:
				155: gain(83+lv(id)*12)
				157: d.hand.append(0);d.hand.append(13)
				161: gain(95)
				164:
					for u in d.units.values():
						if not u.team: u.status.clear();heal(u,100)
				165: d.hand.append(2);d.hand.append(26)
				172: d.hand.append(30)
				179: heal(d.units[0],550)
	if lv(id)==5 and c.kind!=0: gain(12)
	sound.emit([4,5,6,5,3][c.kind])
	links()
	return true

const EDICTS = ["","interest","","haste","discount","roll","","fort","faith","","","harvest","income","ore40","wood","rally","armor","horse","magic","heal","house","slot","draft","tax","last"]
var index = {}
func missing(rule,p,extra=-1):
	var need=rule[0].duplicate()
	need.erase(extra)
	var checked={}
	for id in rule[0]:
		if id not in need or id in checked: continue
		checked[id]=true
		for pos in index.get(id,[]):
			if pos==EMPTY or pos.distance_to(p)<=LINK_RADIUS: need.erase(id)
	return need

# A preview must use the same anchor as the live recipe, even when placing
# the last component on the opposite side of the district.
func preview(i,id,p):
	var rule=RULES[i]
	var candidates=index.get(rule[0][0],[]).duplicate()
	if rule[0][0]==id: candidates.append(p)
	var best=rule[0].duplicate()
	best.erase(id)
	var anchor=p
	for pos in candidates:
		if CARDS[id].kind!=4 and pos.distance_to(p)>LINK_RADIUS: continue
		var required=missing(rule,pos,id)
		if required.size()<=best.size():
			best=required
			anchor=pos
	return [anchor,best]

func links():
	index={}
	local={}
	active={}
	flags={}
	var anchors={}
	for l in d.land:
		index.get_or_add(l.id,[]).append(l.p)
		if l.get("level",1)>=3:
			grant(["income","fort","range","range","ward","ward","heal","fish","fish","roll","armor","armor","horse","armor","fort","magic","magic","rally","heal","harvest"][l.id-135])
	for id in d.orders:
		index[id]=[EMPTY]
		grant(EDICTS[id-155],1+int(d.orders[id]>=4))
	for e in d.effects: index.get_or_add(e.id,[]).append(e.p)
	for u in d.units.values():
		if u.team or u.hp<=0: continue
		index.get_or_add(u.id,[]).append(u.p)
		anchors.get_or_add(u.id,[]).append(u)
		if u.b and not u.base: grant(CARDS[u.id].skill,1+int(u.level>=3))
	for i in RULES.size():
		var rule=RULES[i]
		for u in anchors.get(rule[0][0],[]):
			if not missing(rule,u.p).is_empty(): continue
			local.get_or_add(u.key,[]).append(rule[1])
			if u.b and i>2: grant(rule[1])
			active.get_or_add(i,[]).append(u.key)
			if i not in d.seen:
				d.seen.append(i)
				d.stats.links+=1
				event.emit("link",i)
	income=8+has("tax")*6+has("income")*3
	for u in d.units.values():
		if u.team or not u.b or u.base: continue
		var m=1.0+0.12*(u.level-1)
		for fx in local.get(u.key,[]):
			m+=0.4 if fx=="ore40" else 0.3
		if u.id==60: m+=has("ore40")*0.4
		if u.id==61: m+=has("house")*0.6
		if u.id==66: m+=has("harvest")*0.3
		if u.id==64: m+=has("wood")*0.15
		if u.id==65: m+=has("fish")*0.15
		for pos in index.get(154,[]):
			if u.p.distance_to(pos)<155: m+=0.3;break
		income+=roundi(CARDS[u.id].gold*minf(3,m))

func daily():
	d.day+=1
	d.rolls=d.tier+int(1 in d.perks)+has("roll")
	refresh()
	for k in DAILY:
		if has(k): d.hand.append(DAILY[k])
	if has("interest"): gain(mini(90,int(d.gold*0.12)))
	if 161 in d.orders: gain(20)

func radius(id):
	return CARDS[id].radius+8*(lv(id)-1)

func eligible(u,id,p):
	var c=CARDS[id]
	if u.p.distance_to(p)>radius(id): return false
	if c.skill=="repair": return u.b and not u.team
	if c.skill=="quake": return u.b and u.team
	if c.skill in GOOD: return not u.team and not u.b
	return u.team and (not u.b or c.skill in ["burn","blast","break","chain","storm","fire"])

func status(u,k,t):
	u.status[k]=maxf(u.status.get(k,0),t)

func heal(u,power):
	if u.hp>0: u.hp=minf(u.maxhp,u.hp+power*(1.5 if terrain(u)==153 else 1.0))

func resurrect(g):
	var u=add(g.id,Vector2(nearest(g.p))*32+Vector2.ONE*16,g.team)
	u.hp*=0.58
	u.revived=true
	d.dead.erase(g)

func cast(id,p,selection):
	var c=CARDS[id]
	var k=c.skill
	var duration=6+lv(id)*2
	d.effects.append({"id":id,"p":p,"t":duration})
	burst(p,Color("9beeff"),radius(id))
	if k in SPAWNS: add(SPAWNS[k],p);return
	if k=="blink":
		for key in selection:
			if key in d.units and not d.units[key].b:
				var u=d.units[key]
				u.p=p
				order(u,EMPTY)
		return
	if k=="raise":
		for g in d.dead.duplicate():
			if not g.team and p.distance_to(g.p)<=radius(id): resurrect(g)
		return
	var jump=p
	var targets=d.units.values().filter(func(u):return eligible(u,id,p))
	targets.sort_custom(func(a,b):return a.p.distance_to(p)<b.p.distance_to(p))
	for u in targets:
		var power=c.power*(1+0.15*has("magic")+0.12*(lv(id)-1))
		if k in GOOD:
			if k=="clean": u.status.clear()
			heal(u,power)
			status(u,k,duration)
		else:
			if k=="chain":
				shots.append({"p":jump,"key":u.key,"damage":power,"k":"stun","team":0})
				jump=u.p
				continue
			if k=="loot": gain(8)
			if k=="execute" and u.hp/u.maxhp<0.45: power=u.hp+10
			hurt(u,power,true)
			status(u,k,duration if k not in ["freeze","stun","fear"] else duration*0.5)

func terrain(u):
	return objects.get(cell(u.p),-1)

func burst(p,color,r=28):
	particles.append({"p":p,"color":color,"r":r,"t":0.55})

func soldiers(u):
	return maxi(1,ceili(u.count*u.hp/u.maxhp))

func hurt(u,amount,magic=false):
	if amount<=0 or u.hp<=0: return
	var c=CARDS[u.id]
	var a=4 if u.b else c.armor
	if not u.team: a+=has("armor")+(has("fort")*3 if u.b else 0)
	if "armor" in u.status: a+=6
	if "break" in u.status: a=0
	if not u.team and u.b and u.id in [76,77]: a+=has("wall")*2
	if magic: a=5 if c.skill in ["faith","ward","magic"] or "ward" in u.status else 0
	if "guard" in u.status or c.skill=="guard" or "guard" in local.get(u.key,[]): amount*=0.7
	if "curse" in u.status: amount*=1.35
	if terrain(u) in [139,140,141]: amount*=0.8
	u.hp-=amount*12.0/(12+a)
	u.hit=0.16
	if not u.team and fight<=0: event.emit("attack",u.key);sound.emit(7)
	fight=4.0
	if u.hp<=0 and "rebirth" in u.status:
		u.hp=u.maxhp*0.5
		u.status.erase("rebirth")

func casualties():
	var changed=false
	for u in d.units.values():
		if u.hp>0: continue
		if u.base:
			d.result=1 if u.team else -1
			return
		changed=true
		burst(u.p,Color("ffa356"),65 if u.b else 29)
		if u.b:
			sound.emit(8)
			event.emit("ruin",u.id)
		elif not u.revived: d.dead.append({"p":u.p,"id":u.id,"team":u.team,"t":28.0})
		if u.team:
			d.stats["razed" if u.b else "kills"]+=1
			gain(12+4*has("loot"))
		elif not u.b: d.stats.loss+=1
		d.units.erase(u.key)
	if changed:
		rebuild()
		links()

func order(u,p,target=-1):
	u.goal=p
	u.target=target
	u.path=[]
	u.last=EMPTY

func approach(u,p,speed):
	if p==EMPTY or u.p.distance_to(p)<6: return
	if cell(p)!=cell(u.last) or not u.path:
		u.last=p
		var dest=nearest(p)
		if not open(dest): return
		u.path=nav.get_id_path(cell(u.p),dest,true)
		if u.path: u.path.pop_front()
	var point=p
	if u.path: point=Vector2(u.path[0])*32+Vector2.ONE*16
	elif not open(cell(p)) or cell(u.p)!=cell(p): return
	var next=u.p.move_toward(point,speed*TICK)
	if open(cell(next)): u.p=next;u.walk=true;u.charge=true
	if u.path and u.p.distance_to(point)<2: u.path.pop_front()

func role(u):
	return CARDS[u.id].get("role",-1)

func counter(a,b):
	return (a==2 and b in [4,5]) or (a in [4,5] and b==3) or (a==6 and b==-1) or (a==1 and b==0)

func traits(u):
	var c=CARDS[u.id]
	var tags=[c.skill]+u.status.keys()+local.get(u.key,[])
	if u.team: tags.append(["drain","rage","parry","burn","swift"][d.faction])
	if u.level==5: tags.append("splash" if d.spec.get(u.id,0)==0 else "drain")
	return tags

func strike(v,damage,k,team):
	hurt(v,damage,k in ["magic","freeze","burn","curse","flame","frost","fire"])
	if k in ["splash","flame","blast"]:
		burst(v.p,Color.ORANGE,54)
		for other in d.units.values():
			if other.team!=team and other!=v and other.p.distance_to(v.p)<60: hurt(other,damage*0.43)
	if k in ["stun","freeze","frost"]: status(v,"stun",0.48)
	if k in ["poison","venom"]: status(v,"poison",4)
	if k in ["flame","fire"]: status(v,"burn",3)
	if k in ["slow","curse","break","burn"]: status(v,k,3)

func attack(u,v,tags,reach):
	var c=CARDS[u.id]
	var power=22.0 if u.b else float(c.atk*soldiers(u))
	var delay=1.4 if u.b else c.cd
	if not u.team:
		power*=1+0.08*has("rally")+0.09*has("faith")+0.14*local.get(u.key,[]).size()
		if role(u) in [4,5]: power*=1+0.2*has("horse")
		if role(u)==6: power*=1+0.2*has("siege")
		if role(u)==8: power*=1+0.2*has("magic")
		if u.b: power*=1+0.18*has("tower")+0.12*(u.level-1)
		if has("last") and d.units[0].hp<700: power*=1.6
		delay/=1+0.09*has("haste")
	elif d.faction==1: power*=1.18
	if counter(role(u),role(v)): power*=1.75
	if "mass" in local.get(u.key,[]): power+=c.atk*3
	if "ram" in tags and v.b: power*=2.0
	if "charge" in local.get(u.key,[]): power*=1.25
	if "charge" in tags and u.get("charge",true): power*=1.6;u.charge=false
	if "rage" in tags: power*=2.0-u.hp/u.maxhp
	if "execute" in tags and v.hp<v.maxhp*0.4: power*=1.8
	if "pierce" in tags or "break" in tags: status(v,"break",2)
	if "parry" in tags: status(u,"guard",0.65)
	if "ward" in tags: status(u,"ward",2)
	if "faith" in tags or "rally" in tags: power*=1.25
	if "curse" in tags: power*=0.72
	if "drain" in tags or (not u.team and has("drain")): heal(u,power*0.19)
	if rng.randf()<(0.38 if "crit" in tags else 0.07): power*=1.75
	if "haste" in tags or u.level>=4: delay*=0.75
	if terrain(u)==147 and role(u) in [4,5]: power*=1.3
	if terrain(u)==151 and role(u)==8: power*=1.5
	if "loot" in tags and not u.team and v.hp<=power: gain(5)
	var k=c.skill
	if role(u)==8 and k not in ["freeze","burn","curse","splash"]: k="magic"
	for tag in ["splash","burn","flame","poison","slow","stun","freeze","venom"]:
		if tag in tags: k=tag
	if reach>=80:
		shots.append({"p":u.p,"key":v.key,"damage":power,"k":k,"team":u.team})
		if "volley" in tags:
			for other in d.units.values():
				if other.team!=u.team and other!=v and u.p.distance_to(other.p)<reach:
					shots.append({"p":u.p,"key":other.key,"damage":power*0.55,"k":k,"team":u.team})
					break
		sound.emit(9)
	else:
		strike(v,power,k,u.team)
		sound.emit(10)
	u.cd=delay
	u.attack=0.36

func think(u):
	var c=CARDS[u.id]
	u.walk=false
	u.cd-=TICK
	u.hit-=TICK
	u.attack-=TICK
	for s in u.status.keys():
		u.status[s]-=TICK
		if u.status[s]<=0: u.status.erase(s)
	if "poison" in u.status: hurt(u,TICK*6,true)
	if "burn" in u.status or terrain(u)==152: hurt(u,TICK*8,true)
	if "stun" in u.status or "freeze" in u.status or u.hp<=0: return
	if u.b and c.skill not in ["tower","fort","blast","frost","fire"]: return
	var tags=traits(u)
	var reach=159 if u.b else c.reach
	if "reach" in tags: reach*=1.38
	if "ram" in tags: reach=32
	if "shoot" in tags or "venom" in tags: reach=126
	if u.level>=3: reach+=15
	var land=terrain(u)
	if reach>75:
		if land in [137,138]: reach+=40 if land==137 else 65
		if not u.team: reach+=12*has("range")
	var speed=c.get("speed",0)
	if "swift" in tags or "haste" in tags: speed*=1.4
	if "slow" in tags or land in [139,140,141,145,146,148]: speed*=0.48 if role(u) in [1,4,5] or land in [140,146] else 0.73
	if "fear" in tags and not u.b:
		approach(u,KEEP if u.team else HOME,speed)
		return
	var v=d.units.get(u.target)
	var best=maxf(148,reach+15)
	if v==null:
		if u.target!=-1: u.goal=EMPTY
		u.target=-1
		for other in d.units.values():
			if other.team==u.team or other.hp<=0: continue
			var distance=u.p.distance_to(other.p)-(CARDS[other.id].size*16 if other.b else 0)
			if distance<best:
				best=distance
				v=other
	var moving=u.goal!=EMPTY and u.p.distance_to(u.goal)>10
	if not moving: u.goal=EMPTY
	var manual=moving and u.target==-1 and (not u.team or u.get("retreat",false))
	if v!=null and not manual:
		var dist=u.p.distance_to(v.p)-(CARDS[v.id].size*16 if v.b else 0)
		if dist<=reach+6:
			u.state="attack"
			if u.cd<=0: attack(u,v,tags,reach)
			return
		if not u.b:
			u.state="pursue"
			if v.b: approach_building(u,v,speed)
			else: approach(u,v.p,speed)
	elif moving:
		u.state="march"
		approach(u,u.goal,speed)
	else: u.state="idle"

func pulse():
	links()
	for e in d.effects:
		var c=CARDS[e.id]
		if c.skill in ["fire","storm","poison"]:
			for v in d.units.values():
				if v.team and e.p.distance_to(v.p)<radius(e.id):
					hurt(v,c.power*0.68,true)
					if c.skill=="fire": status(v,"burn",2)
	for u in d.units.values():
		var tags=traits(u)
		if not u.team:
			if has("heal") or has("hospital"): heal(u,has("heal")+has("hospital")*2)
			if has("ward"): status(u,"ward",2)
			if has("clean") and d.tick%60==0: u.status.erase("poison");u.status.erase("burn")
		if u.team and not u.b and u.p.distance_to(KEEP)<185: heal(u,5)
		if u.walk and not u.team: sound.emit(11)
		if "raise" in tags or (u.team and d.faction==0 and u.base):
			for g in d.dead:
				if g.team==u.team and g.p.distance_to(u.p)<190:
					resurrect(g)
					break
		if u.b or role(u) in [7,10] or "heal" in tags:
			for v in d.units.values():
				if v.team!=u.team or v.p.distance_to(u.p)>145: continue
				if "heal" in tags: heal(v,7)
				if "repair" in tags and v.b: heal(v,14)
				if CARDS[u.id].skill in ["rally","haste","faith"]: status(v,CARDS[u.id].skill,2)

func strategy():
	var f=d.faction
	var enemy=[]
	var allies=[]
	var threat=null
	var score=-INF
	for v in d.units.values():
		if v.team:
			if not v.b: enemy.append(v)
			continue
		allies.append(v)
		if v.p.distance_to(KEEP)<325: threat=v
		var utility=rng.randf()*3+v.p.x/480.0+2.0*(1.0-v.hp/v.maxhp)
		if v.base: utility+=4
		if v.b and CARDS[v.id].gold>0 and not v.base: utility+=8 if f in [1,4] else 3
		for guard in d.units.values():
			if not guard.team and guard!=v and guard.p.distance_to(v.p)<150: utility-=1
		if utility>score: score=utility;d.goal=v.key
	if d.time>=d.ai and enemy.size()<MAX_ENEMIES:
		var id=pick(ENEMIES[f])
		var top=-1.0
		for candidate in ENEMIES[f]:
			var value=rng.randf()*4
			if threat and CARDS[candidate].role==6: value-=3
			for a in allies:
				if counter(CARDS[candidate].role,role(a)): value+=0.9
			if value>top: top=value;id=candidate
		var p=KEEP+Vector2(-95,rng.randf_range(-100,100))
		if f==3 and rng.randf()<0.45: p=Vector2(rng.randf_range(620,1300),rng.randf_range(160,1050))
		var spawn=nearest(p)
		if not open(spawn) or not nav.get_id_path(spawn,nearest(HOME)): spawn=entrances(d.units[1])[0]
		var unit=add(id,Vector2(spawn)*32+Vector2.ONE*16,1)
		enemy.append(unit)
		d.ai=d.time+maxf(4.0,(RECRUIT_SECONDS-d.day*1.1)*rng.randf_range(0.82,1.19)/DIFFICULTY[d.diff]*(0.78 if f==0 else 1.0))
		if f==2 and d.day>=2 and rng.randf()<0.4:
			var spot=center(75,Vector2(rng.randf_range(960,1610),rng.randf_range(380,840)))
			if not objects.has(cell(spot)) and open(cell(spot)) and not d.units.values().any(func(a):return cell(a.p)==cell(spot)):
				nav.fill_solid_region(area(75,spot))
				if connected(): add(75,spot,1);rebuild()
				else: nav.fill_solid_region(area(75,spot),false)
	if d.time<d.plan: return
	d.plan=d.time+3
	for u in enemy:
		u.retreat=false
		var goal=d.units[d.goal]
		if threat!=null and (f==2 or u.p.distance_to(KEEP)<620 or d.units[1].hp<700): goal=threat
		elif u.hp<u.maxhp*(0.39 if f==4 else 0.19) and u.p.distance_to(KEEP)<980:
			u.retreat=true
			order(u,KEEP+Vector2(-107,0))
			continue
		elif f==2 and enemy.size()<3 and u.p.x>1400:
			order(u,Vector2(1470,620))
			continue
		elif f in [1,4] and u.p.x>1160:
			var flank=Vector2(940,320 if u.key%2 else 910)
			var danger=0.0
			for a in allies:
				if a.p.distance_to(flank)<240: danger+=1
			if danger>1: flank.y=1220-flank.y
			order(u,Vector2(nearest(flank))*32+Vector2.ONE*16)
			continue
		elif u.key%4==0: goal=d.units[0]
		order(u,goal.p,goal.key if role(u)==6 else -1)

func step():
	if d.result: return
	d.tick+=1
	d.time=d.tick*TICK
	fight-=TICK
	for group in [particles,d.dead,d.effects]:
		for e in group.duplicate():
			e.t-=TICK
			if e.t<=0: group.erase(e)
	if d.tick%5==0 and d.tick%10!=0: links()
	if d.tick%10==0:
		pulse()
		strategy()
	if d.tick%100==0: gain(income)
	var dawn=d.time>=d.day*DAY
	if dawn: daily()
	for shot in shots.duplicate():
		var v=d.units.get(shot.key)
		if v==null: shots.erase(shot);continue
		shot.p=shot.p.move_toward(v.p,35)
		if shot.p==v.p:
			strike(v,shot.damage,shot.k,shot.team)
			shots.erase(shot)
	for u in d.units.values():
		think(u)
		if u.b: continue
		for v in d.units.values():
			if v.b or u==v: continue
			if u.p.distance_squared_to(v.p)<28*28:
				var push=v.p.direction_to(u.p) if v.p!=u.p else Vector2.RIGHT.rotated(u.key)
				if open(cell(u.p+push*1.4)): u.p+=push*1.4
	casualties()
	if dawn and not d.result: checkpoint.emit()

func settle():
	if not d.result or d.uid in meta.paid: return 0
	meta.paid.append(d.uid)
	meta.runs+=1
	if d.result==1: meta.wins+=1
	var s=d.stats
	var activity=s.built+s.bought+s.links
	var reward=REWARD[0]*mini(d.day-1,activity)+mini(s.kills,5+activity*4)*REWARD[1]+s.razed*REWARD[2]+REWARD[3]*int(d.result==1)
	d.records=[]
	for k in ROWS:
		meta.total[k]=meta.total.get(k,0)+s[k]
		if s[k]>meta.best.get(k,0):
			meta.best[k]=s[k]
			d.records.append(k)
			reward+=REWARD[5]
	for i in d.seen:
		if i not in meta.known: meta.known.append(i)
	var tests=[s.kills>0,s.links>=3,s.built>=8,d.tier==4,d.day>=6,d.result==1,meta.wins>=5,meta.known.size()>=30]
	for i in tests.size():
		if tests[i] and i not in meta.badges: meta.badges.append(i);reward+=REWARD[4]
	meta.shards+=reward
	d.reward=reward
	return reward
