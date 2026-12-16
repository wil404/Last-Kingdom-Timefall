extends Node2D
const B=preload("res://balance.gd")
const World=preload("res://world.gd")
const FX=preload("res://lexicon.gd").FX
const CARDS=B.CARDS
const RULES=B.RULES
const GOLD=Color("f5cd79")
const IVORY=Color("fff1d2")
const MUTED=Color("a7bdd0")
const INK=Color("0c1625")
const PANEL=Color("142539")
const EDGE=Color("5d7385")
const TEAL=Color("72e4ba")
const RED=Color("ff8876")
const TYPES=["Войска|Troops","Здания|Buildings","Магия|Spells","Земли|Terrain","Указы|Edicts"]
const RARE=["Обычная|Common","Необычная|Uncommon","Редкая|Rare","Эпическая|Epic","Легендарная|Legendary"]
const COLORS=[MUTED,TEAL,Color("79bdff"),Color("d4a0ff"),GOLD]
const FACTIONS=["Армия мёртвых|Undead army","Варварская орда|Barbarian horde","Имперский легион|Imperial legion","Демоническое вторжение|Demon invasion","Кочевники|Nomads"]
const BASES=["Некрополь|Necropolis","Великий лагерь|Great camp","Имперская цитадель|Imperial citadel","Демонический портал|Hellgate","Ставка хана|Khan's court"]
const LORE=["Воскрешают павших у базы. Держите фронт вдали от неё.|Raise the dead near their keep. Fight away from it.","Сильны в ближнем бою. Прикройте золотые шахты.|Melee raiders. Protect your mines.","Собирают армию, строят форты. Нанесите ранний удар.|Mass troops and build forts. Strike early.","Открывают порталы в тылу. Оставьте резерв.|Teleport behind the lines. Keep reserves.","Обходят с флангов. Выставьте копейщиков.|Flanking riders. Deploy spears."]
const STATS=["Убито отрядов|Squads killed","Потери|Squads lost","Построено|Built","Разрушено|Razed","Доход|Earned","Потрачено|Spent","Покупки|Bought","Синергии|Synergies"]
const MINI=Rect2(1198,490,220,130)
var db=preload("res://store.gd").new()
var music=preload("res://music.gd").new()
var world
var meta
var opt
var d={}
var saved
var font
var sheets=[preload("res://art/army.png"),preload("res://art/town.png"),preload("res://art/wild.png"),preload("res://art/spells.png"),preload("res://art/edicts.png"),preload("res://art/extra.png")]
var sky=preload("res://art/sky.png")
var page="home"
var prev="home"
var buttons=[]
var hover=-1
var chosen=-1
var pick_start=Vector2.ZERO
var selection=[]
var box_start=Vector2(-1,-1)
var dragging=false
var pan=false
var mini_drag=false
var before={}
var cam=Vector2.ZERO
var zoom=1.0
var speed=1
var acc=0.0
var faction=0
var diff=1
var number=""
var query=""
var filters=[0,0,0,0,0]
var offset=0
var detail=0
var recipe_page=0
var turn=0
var handfilter=0
var sorting=false
var merchant=true
var toast=""
var ttl=0.0
var binding=-1
var tutorial=-1
var grass
var clock=0.0
var shake=0.0
var mouse=Vector2.ZERO
var scale_ui=1.0


func _ready():
	get_tree().auto_accept_quit=false
	if "--smoke" in OS.get_cmdline_user_args(): db.prefix="user://ui-test-" if OS.has_feature("template") else "res://.tools/ui-"
	font=ThemeDB.fallback_font
	meta=db.read_slot("profile",db.defaults())
	opt=meta.options
	saved=db.current(meta)
	music.opt=opt
	add_child(music)
	apply_settings()
	make_grass()
	if "--smoke" in OS.get_cmdline_user_args(): smoke()

func capture(id):
	if "--capture" in OS.get_cmdline_user_args():
		get_viewport().get_texture().get_image().save_png("res://.tools/"+id+".png")

func smoke():
	for view in ["home","setup","cards","links","army","foes","stats","awards","credits","options"]:
		page=view
		await get_tree().process_frame
		await get_tree().process_frame
		capture(view)
	begin(false,true)
	world.play(0,Vector2(350,620))
	world.play(5,Vector2(470,610))
	for view in ["game","perks","pause","journal"]:
		page=view
		await get_tree().process_frame
		await get_tree().process_frame
		capture(view)
	page="game"
	for i in d.hand.size():
		chosen=i
		await get_tree().process_frame
	page="result"
	d.units[1].hp=0
	world.casualties()
	world.settle()
	await get_tree().process_frame
	await get_tree().process_frame
	capture("result")
	music.silence()
	await get_tree().create_timer(0.15).timeout
	print("UI PASS")
	get_tree().quit()

func make_grass():
	var img=Image.create(512,512,false,Image.FORMAT_RGB8)
	var noise=FastNoiseLite.new()
	noise.frequency=0.027
	var r=RandomNumberGenerator.new()
	r.seed=49
	for y in 512:
		for x in 512:
			var a=noise.get_noise_2d(x,y)
			var col=Color("648748").lerp(Color("93aa54"),snappedf(0.5+a*0.52,0.15))
			img.set_pixel(x,y,col)
	for i in 3500:
		var x=r.randi_range(0,508)
		var y=r.randi_range(1,510)
		var col=Color("50723e") if i%2 else Color("afbc61")
		img.set_pixel(x,y,col)
		img.set_pixel(x+1,y,col)
		if i%6==0: img.set_pixel(x+2,y-1,Color("ffdc87") if i%30==0 else col)
	grass=ImageTexture.create_from_image(img)

func apply_settings():
	Engine.max_fps=[30,60,120,0][opt[6]]
	scale_ui=[0.9,1.0,1.1][opt[10]]
	if DisplayServer.get_name()=="headless": return
	DisplayServer.window_set_vsync_mode(opt[7])
	get_window().mode=Window.MODE_FULLSCREEN if opt[4] else Window.MODE_WINDOWED
	if not opt[4]:
		get_window().size=[Vector2i(1152,648),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)][opt[5]]

func tr2(t):
	return t.get_slice("|",meta.lang) if "|" in t else t

func title(id):
	return CARDS[id].en if meta.lang else CARDS[id].ru

func notify(t):
	toast=tr2(t)
	ttl=3.0

func persist():
	if not db.save("profile",meta): notify("Ошибка записи профиля|Profile save failed")

func checkpoint():
	if d.get("lesson",false): return
	saved=world.snapshot().duplicate(true)
	if not db.save("run",saved): notify("Ошибка записи забега|Run save failed")

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		speed=0
		if world and d and not d.result: checkpoint()
		persist()
		music.silence()
		await get_tree().create_timer(0.15).timeout
		get_tree().quit()

func begin(resume,lesson=false):
	before.clear()
	world=World.new()
	world.sound.connect(music.play)
	world.event.connect(report)
	world.checkpoint.connect(checkpoint)
	if resume: world.load_run(meta,saved.duplicate(true))
	else:
		world.start(meta,128 if lesson else (number.to_int() if number else randi()),0 if lesson else faction,0 if lesson else diff)
		if lesson:
			world.d.lesson=true
			world.d.hand=[60,135,69,61,61,62,18,13,7,30,100,105,155]
			world.d.gold=300
	d=world.d
	cam=d.get("cam",Vector2(470,624))
	zoom=d.get("zoom",1.24)
	turn=0
	speed=1
	acc=0
	tutorial=d.get("tutorial",0 if lesson else -1)
	selection=[]
	handfilter=0
	chosen=-1
	merchant=true
	page="game"
	checkpoint()

func report(code,id):
	match code:
		"link": notify(tr2("Новая связь: |New link: ")+tr2(FX[RULES[id][1]]))
		"attack": notify(tr2("Под атакой: |Under attack: ")+title(d.units[id].id));shake=0.25
		"ruin": notify(tr2("Разрушено: |Destroyed: ")+title(id))

func _process(delta):
	clock+=delta
	ttl-=delta
	shake-=delta
	mouse=get_local_mouse_position()
	music.mode=0
	if page=="result": music.mode=3 if d.result==1 else 4
	if page=="game":
		if chosen>=d.hand.size(): chosen=-1
		music.mode=2 if world.fight>0 else 1
		var vec=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		for i in 4:
			if Input.is_physical_key_pressed(meta.keys[i]): vec+=[Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT][i]
		if vec.length()>0:
			cam+=vec.normalized()*delta*[340,600,860][opt[8]]/zoom
			advance(0)
		bounds()
		d.cam=cam
		d.zoom=zoom
		d.tutorial=tutorial
		acc+=minf(delta,0.25)*speed
		while acc>=B.TICK and speed:
			acc-=B.TICK
			before.clear()
			for u in d.units.values():
				if not u.b: before[u.key]=u.p
			world.step()
			if d.result:
				if d.get("lesson",false):
					d.reward=0
					d.records=[]
				else:
					world.settle()
					persist()
					saved=null
				page="result"
				break
		selection=selection.filter(func(k):return k in d.units)
		if tutorial==2 and d.stats.earned>0: advance(2)
		if tutorial==3 and 0 in world.active: advance(3)
		if tutorial==4 and 2 in world.active: advance(4)
	queue_redraw()

func bounds():
	var half=Vector2(720,405)/zoom
	cam=cam.clamp(half,Vector2(B.W,B.H)*32-half)

func screen(p):
	return ((p-cam)*zoom+Vector2(720,405)).round()

func at(p):
	return (p-Vector2(720,405))/zoom+cam

func rect(x,y,w,h):
	return Rect2(x,y,w,h)

func frame(r,col=PANEL,line=EDGE):
	draw_rect(r,INK)
	draw_rect(r.grow(-2),line,false,2)
	draw_rect(r.grow(-4),col)
	draw_line(r.position+Vector2(6,5),r.position+Vector2(r.size.x-6,5),line.lightened(0.1))
	for p in [r.position+Vector2(3,3),r.end-Vector2(6,6)]: draw_rect(Rect2(p,Vector2.ONE*3),GOLD)

func label(x,y,t,size=18,col=IVORY,width=500,align=0):
	t=tr2(str(t))
	size=roundi(size*scale_ui)
	while size>10 and font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width: size-=1
	draw_string(font,Vector2(x,y+size),t,align,width,size,col)

func btn(x,y,w,h,t,action,arg=0,on=false,enabled=true):
	var r=rect(x,y,w,h)
	var over=r.has_point(mouse) and enabled
	frame(r,Color("365369") if over else (Color("55412b") if on else PANEL),GOLD if on or over else EDGE)
	label(x+6,y+(h-23)/2,t,18,GOLD if on else (IVORY if enabled else EDGE),w-12,1)
	if enabled: buttons.append([r,action,arg])
	return over

func sprite(sheet,i,p,s,tint=Color.WHITE):
	var texture=sheets[sheet]
	var step=texture.get_width()/6.0
	var src=Rect2(Vector2(i%6,i/6)*step+Vector2.ONE*3,Vector2.ONE*(step-6))
	draw_texture_rect_region(texture,Rect2((p-Vector2.ONE*s/2).round(),Vector2.ONE*round(s)),src,tint)

func icon(id,p,s,tint=Color.WHITE):
	var c=CARDS[id]
	sprite(c.sheet,c.icon,p,s,tint)

func foe_icon(f,id,p,s,tint=Color.WHITE):
	if id in B.SPECIAL[f]: sprite(5,B.SPECIAL[f][id],p,s,tint)
	elif B.ENEMIES[f][0]==id: sprite(0,30+f,p,s,tint)
	else: icon(id,p,s,tint)

func _draw():
	buttons=[]
	hover=-1
	if page in ["game","perks","pause","journal"]:
		field()
		if page=="game": hud()
		else:
			draw_rect(rect(0,0,1440,810),Color(0.02,0.04,0.09,0.76))
			overlay()
	else:
		draw_texture_rect(sky,rect(0,0,1440,810),false)
		if page=="home": home()
		else:
			draw_rect(rect(0,0,1440,810),Color(0.03,0.06,0.12,0.61))
			frame(rect(65,40,1310,730),Color("101e30"),GOLD)
			btn(1170,64,170,44,"Назад|Back","back")
			match page:
				"setup","foes": setup()
				"cards","army","links": library()
				"options": settings()
				_: history()
	if ttl>0:
		frame(rect(465,65,510,43),INK,GOLD)
		label(475,74,toast,18,GOLD,490,1)

func home():
	draw_rect(rect(0,0,495,810),Color(0.02,0.05,0.11,0.52))
	label(39,44,"LAST KINGDOM",52,IVORY,415,1)
	label(40,113,"T I M E F A L L",28,GOLD,412,1)
	draw_line(Vector2(82,170),Vector2(410,170),GOLD,2)
	sprite(2,23,Vector2(246,170),48)
	var names=["Новый забег|New run","Продолжить|Continue","Обучение|Tutorial","Коллекция|Collection","Синергии|Synergies","Войска|Troops","Противники|Enemies","Статистика|Statistics","Достижения|Achievements","Настройки|Settings","Авторы|Credits","Выход|Quit"]
	var views=["setup","resume","tutorial","cards","links","army","foes","stats","awards","options","credits","quit"]
	for i in names.size():
		var big=i<3 or i==11
		var y=218+58*i if i<3 else (638 if i==11 else 404+54*((i-3)/2))
		btn(50 if big else 50+(i-3)%2*200,y,392 if big else 192,50,names[i],views[i],0,i==0,i!=1 or saved!=null)
	sprite(2,21,Vector2(77,742),32)
	label(104,729,str(meta.shards),20,GOLD)
	btn(318,720,124,44,"RU  /  EN","lang")

func setup():
	label(106,62,"Новый забег|New run" if page=="setup" else "Противники|Enemies",34,GOLD)
	for i in 5:
		var x=105+i*250
		btn(x,148,230,220,"","faction",i,i==faction)
		sprite(1,30+i,Vector2(x+115,238),153)
		label(x+7,318,FACTIONS[i],18,IVORY,216,1)
	label(110,399,BASES[faction],25,GOLD)
	label(110,439,LORE[faction],19,MUTED,1190)
	if page=="setup":
		for i in 4: btn(106+i*219,516,205,48,["Лёгкая|Easy","Обычная|Normal","Тяжёлая|Hard","Кошмар|Nightmare"][i],"diff",i,diff==i)
		label(110,595,"Seed • "+(number+"_" if number else tr2("введите цифры или оставьте пустым|type digits or leave blank")),21)
		if saved: label(110,676,"Новая игра заменит сохранённый забег|Starting replaces the saved run",18,RED)
		btn(990,627,332,70,"Начать|Start","start",0,true)
	else:
		for i in 12:
			var id=B.ENEMIES[faction][i]
			var x=112+i%4*300
			var y=500+i/4*70
			foe_icon(faction,id,Vector2(x+26,y+28),53)
			label(x+64,y+2,B.NAMES[faction][i],18,IVORY,221)
			label(x+64,y+27,fx(id),14,MUTED,221)

func fx(id):
	return tr2(FX.get(CARDS[id].skill,""))

func summary(id,level=1):
	var c=CARDS[id]
	match c.kind:
		0: return "%d × %d HP   •   %d ATK   •   %d DEF   •   R %d"%[c.n+int(c.skill=="mass")*4+int(level>=2)*maxi(1,c.n/4),c.hp,c.atk,c.armor,c.reach+int(level>=3)*15]
		1: return "%d HP   •   %d×%d   •   +%d / 10 s"%[c.hp*(1+0.18*(level-1)),c.size,c.size,c.gold*(1+0.12*(level-1))]
		2: return "R %d   •   %d   •   %d s"%[c.radius+8*(level-1),c.power*(1+0.12*(level-1)),6+2*level]
		3: return "%d×%d  •  "%[c.size,c.size]+tr2("Свободные клетки|Vacant cells")
	return tr2("Применить на карте|Use on map")

func recipe(i):
	var a=[]
	for id in RULES[i][0]: a.append(title(id))
	return " + ".join(a)

func related(id):
	return range(RULES.size()).filter(func(i):return id in RULES[i][0])

func library():
	var links=page=="links"
	var choices=[]
	var heading={"cards":"Коллекция|Collection","army":"Войска|Troops","links":"Синергии|Synergies"}
	label(100,62,heading[page],32,GOLD)
	label(446,73,tr2("Поиск: |Search: ")+query+"_",20,MUTED,420)
	sprite(2,21,Vector2(973,89),33)
	label(1000,74,meta.shards,21,GOLD)
	var captions=["Тип|Type","Редкость|Rarity","Цена|Price","Уровень|Level","Открытие|Unlocked"]
	var values=[["—"]+TYPES,["—"]+RARE,["—","< 40","40 – 79","80+"],["—","1","2","3","4","5"],["—","Да|Yes","Нет|No"]]
	for i in 5:
		if links and i not in [0,4]: continue
		btn(100+i*248,134,236,44,tr2(captions[i])+": "+tr2(values[i][filters[i]]),"filter",i,filters[i]>0)
	for id in (RULES.size() if links else (60 if page=="army" else 180)):
		var name_text=(recipe(id)+" "+tr2(FX[RULES[id][1]])) if links else title(id)
		if query and not query.to_lower() in name_text.to_lower(): continue
		var known=id in meta.known if links else id in meta.levels
		if filters[4] and known!=(filters[4]==1): continue
		if links:
			if filters[0] and not RULES[id][0].any(func(k):return CARDS[k].kind==filters[0]-1): continue
		else:
			var c=CARDS[id]
			if filters[0] and filters[0]!=c.kind+1: continue
			if filters[1] and filters[1]!=c.rare+1: continue
			if filters[2] and filters[2]!=mini(3,c.cost/40+1): continue
			if filters[3] and filters[3]!=meta.levels.get(id,0): continue
		choices.append(id)
	var count=8 if links else 18
	offset=clampi(offset,0,maxi(0,(choices.size()-1)/count))
	if choices and detail not in choices: detail=choices[0]
	for i in count:
		var j=offset*count+i
		if j>=choices.size(): break
		var id=choices[j]
		if links:
			var y=196+i*59
			frame(rect(100,y,1230,55))
			label(120,y+13,recipe(id),18,TEAL if id in meta.known else IVORY,833)
			label(960,y+13,FX[RULES[id][1]],17,GOLD,355)
		else:
			var x=100+i%3*253
			var y=196+i/3*78
			btn(x,y,246,73,"","detail",id,id==detail)
			icon(id,Vector2(x+35,y+36),56)
			label(x+71,y+11,title(id),17,IVORY if id in meta.levels else MUTED,167)
			label(x+71,y+37,"Lv %d    •    %d G"%[meta.levels.get(id,0),CARDS[id].cost],15,COLORS[CARDS[id].rare])
	btn(102,687,65,46,"<","offset",-1)
	label(178,697,"%d / %d    •    %d"%[offset+1,maxi(1,ceili(float(choices.size())/count)),choices.size()],18,MUTED,200,1)
	btn(390,687,65,46,">","offset",1)
	if links or not choices: return
	var id=detail
	var c=CARDS[id]
	var level=meta.levels.get(id,0)
	var cost=World.PRICE[c.rare] if not level else World.LEVEL[mini(4,level)]
	frame(rect(872,196,460,536),PANEL,COLORS[c.rare])
	icon(id,Vector2(948,273),118)
	label(1019,223,title(id),24,GOLD,294)
	label(1019,266,tr2(TYPES[c.kind])+" / "+tr2(RARE[c.rare]),16,COLORS[c.rare],290)
	label(1019,294,"Lv %d / 5    •    %d G"%[level,c.cost],17)
	label(898,352,fx(id),21,TEAL,401)
	label(898,391,summary(id,maxi(1,level)),17,IVORY,405)
	if level<5:
		label(898,421,"» "+summary(id,level+1),17,MUTED,405)
		var bonus=["Открыть для забегов|Unlock for runs","Состав / сила|Roster / power","Дальность / эффект|Range / effect","Темп / эффект|Tempo / effect","Специализация / +12 G|Specialty / +12 G"][level]
		if level>0 and c.kind==3: bonus="III: бонус земли  •  V: +12 G|III: land bonus  •  V: +12 G"
		if level>0 and c.kind==4: bonus="IV: сила указа  •  V: +12 G|IV: edict power  •  V: +12 G"
		label(898,450,tr2(bonus)+("  •  −2.5% G" if level else ""),15,GOLD,400)
	var related_ids=related(id)
	label(898,493,tr2("Связи  |Links  ")+str(related_ids.size()),17,GOLD)
	if related_ids:
		var i=related_ids[recipe_page%related_ids.size()]
		label(898,528,recipe(i),17,IVORY,395)
		label(898,557,FX[RULES[i][1]],17,TEAL,333)
		btn(1247,549,56,39,">","nextlink")
	if level<5: btn(900,643,401,61,tr2("Открыть|Unlock" if not level else "Улучшить|Upgrade")+"   •   "+str(cost),"level",cost,true,meta.shards>=cost)
	elif c.kind==0:
		btn(900,641,401,61,["Взрыв|Splash","Вампиризм|Drain"][meta.spec.get(id,0)],"spec",id,true)

const OPTIONS=["Общая громкость|Master","Музыка|Music","Эффекты|Effects","Интерфейс|Interface","Полный экран|Fullscreen","Разрешение|Resolution","Кадры в секунду|FPS","VSync","Камера|Camera","Масштабирование|Zoom speed","Интерфейс • размер|UI scale","Тряска камеры|Screen shake","Меньше эффектов|Reduced FX","Метки фракций|Team labels"]
const KEYS=["Вверх|Up","Вниз|Down","Влево|Left","Вправо|Right","Пауза|Pause","Замок|Castle","Отряд|Squad"]
func settings():
	label(106,62,"Настройки|Settings",35,GOLD)
	btn(885,64,200,44,"RU  /  EN","lang")
	var toggle=["Нет|Off","Да|On"]
	var values=[[],[],[],[],toggle,["1152×648","1280×720","1600×900","1920×1080"],["30","60","120","∞"],toggle,["1","2","3"],["1","2","3"],["90%","100%","110%"],toggle,toggle,toggle]
	for i in 14:
		var x=100+i/7*424
		var y=153+i%7*80
		label(x,y,OPTIONS[i],16,MUTED)
		btn(x,y+24,373,43,str(opt[i])+"%" if i<4 else values[i][opt[i]],"option",i)
	for i in 7:
		var y=153+i*80
		label(970,y,KEYS[i],16,MUTED)
		btn(970,y+24,340,43,"..." if binding==i else OS.get_keycode_string(meta.keys[i]),"key",i)

func history():
	if page=="credits":
		label(115,86,"Авторы и лицензии|Credits & licenses",34,GOLD)
		for i in 5: label(118,210+i*75,["Last Kingdom: Timefall  •  2026","Код и дизайн: Codex • графика: OpenAI ImageGen|Code & design: Codex • art: OpenAI ImageGen","Музыка и эффекты: процедурный синтез|Music and effects: procedural synthesis","Godot 4.5.1  •  MIT  •  godotengine.org/license","GODOT-LICENSE.txt  •  GODOT-COPYRIGHT.txt"][i],21,IVORY,1170)
		return
	if page=="awards":
		label(110,69,"Достижения|Achievements",35,GOLD)
		var a=["Первая кровь • 1 победа в бою|First blood • one kill","Три связи|Three synergies","Зодчий • 8 зданий|Builder • 8 structures","Купец • торговец V|Merchant V","Выжить 5 дней|Survive 5 days","Первая победа|First victory","Пять побед|Five victories","Открыть 30 синергий|Discover 30 synergies"]
		for i in 8:
			var y=155+69*i
			sprite(2,23 if i in meta.badges else 22,Vector2(160,y+26),48)
			label(212,y+9,a[i],22,GOLD if i in meta.badges else MUTED)
		return
	var end=page=="result"
	label(110,70,("Победа|Victory" if d.result==1 else "Поражение|Defeat") if end else "Статистика|Statistics",36,GOLD)
	if end:
		label(115,150,"%s   •   %d:%02d   •   %s %d   •   Seed %d"%[tr2(FACTIONS[d.faction]),d.time/60,int(d.time)%60,tr2("Дней|Days"),d.day-1,d.number],22,IVORY,1150)
		sprite(2,21,Vector2(1010,378),144)
		label(880,467,"Обучение|Tutorial" if d.get("lesson",false) else "+ "+str(d.reward),36,GOLD,260,1)
		btn(848,609,333,64,"Коллекция|Collection","cards")
	else: label(110,147,tr2("Забеги / победы: |Runs / victories: ")+"%d / %d"%[meta.runs,meta.wins],22)
	for i in 8:
		var key=World.ROWS[i]
		var y=232+i*57
		label(125,y,STATS[i],20,MUTED)
		label(494,y,d.stats[key] if end else meta.total.get(key,0),21)
		label(620,y,("★" if end and key in d.records else "")+tr2(" Рекорд: | Best: ")+str(meta.best.get(key,0)),18,GOLD)

func field():
	if shake>0 and opt[11] and speed: draw_set_transform(Vector2(sin(clock*96)*3,0))
	for x in 4:
		for y in 3: draw_texture_rect(grass,Rect2(screen(Vector2(x,y)*512),Vector2.ONE*ceil(512*zoom+1)),false)
	for l in d.land:
		var p=screen(l.p)
		if l.id in [139,140,141,153]: p.x+=round(sin(d.time*2+l.p.x)*zoom)
		if not rect(-150,-150,1740,1110).has_point(p): continue
		icon(l.id,p,32*CARDS[l.id].size*zoom)
	for e in d.effects:
		if e.p==World.EMPTY: continue
		draw_arc(screen(e.p),world.radius(e.id)*zoom,0,TAU,36,Color(0.65,0.93,1,0.48),2)
		icon(e.id,screen(e.p),30)
	for g in d.dead:
		if g.t>27.5:
			icon(g.id,screen(g.p),40*(g.t-27.5),Color(1,0.5,0.35))
		else: sprite(2,31,screen(g.p),21,Color(1,1,1,0.6))
	for u in d.units.values():
		var draw_pos=u.p
		if u.key in before and speed and before[u.key].distance_to(u.p)<24: draw_pos=before[u.key].lerp(u.p,acc/B.TICK)
		var p=screen(draw_pos)
		if not rect(-170,-170,1780,1150).has_point(p): continue
		var col=RED if u.team else TEAL
		var c=CARDS[u.id]
		var s=32*c.size*zoom
		var selected=u.key in selection
		var tint=Color(1,0.48,0.35) if u.hit>0 else Color.WHITE
		if selected:
			draw_arc(p,s*0.56,0,TAU,32,GOLD,3)
			var last=p
			for t in u.path:
				var next=screen(Vector2(t)*32+Vector2.ONE*16)
				draw_line(last,next,Color(1,0.9,0.52,0.8),2)
				last=next
		if u.b:
			sprite(c.sheet,30+d.faction if u.team and u.base else c.icon,p-Vector2(0,s*0.1),s*1.25,tint)
			if not opt[12] and (u.hp<u.maxhp*0.45 or u.id in [60,69,88]):
				for j in 4:
					var f=fmod(d.time*0.72+j*0.25,1.0)
					var smoke_pos=p+Vector2(sin(j+d.time)*s*0.11,-s*(0.39+f*0.5))
					draw_rect(Rect2(smoke_pos,Vector2.ONE*(4+f*6)),Color(0.82,0.83,0.78,0.68-f*0.65))
				if u.hp<u.maxhp*0.45: sprite(3,18,p,s*(0.5+sin(d.time*13)*0.07))
			if u.base or c.gold:
				var flag=p-Vector2(0,s*0.56)
				draw_line(flag,flag-Vector2(0,20),INK,2)
				for j in 17: draw_line(flag+Vector2(j,-20+sin(d.time*5+j*0.4)*2),flag+Vector2(j,-11+sin(d.time*5+j*0.4)*2),col,2)
			p.y-=s*0.68
		else:
			var n=world.soldiers(u)
			for i in n:
				var shift=Vector2((i%3-mini(n-1,2)*0.5)*11,(i/3)*8-5)
				shift.y+=sin(d.time*(15 if u.walk else 4)+i)*(2 if u.walk else 0.6)
				shift.x+=u.attack*16*(-1 if u.team else 1)
				var size=(29 if n<4 else 21)*zoom
				if u.team:
					if i%4==3: sprite(0,30+d.faction,p+shift*zoom,size,tint)
					else: foe_icon(d.faction,u.id,p+shift*zoom,size,tint*Color("ffbca8"))
				else: icon(u.id,p+shift*zoom,size,tint)
			p.y-=24*zoom
			for j in 5:
				draw_line(p+Vector2(-23+j,5+j),p+Vector2(23-j,5+j),col,1)
			frame(rect(p.x-25,p.y-32,51,34),INK,GOLD if selected else col)
			if u.team: foe_icon(d.faction,u.id,p+Vector2(-10,-16),23)
			else: icon(u.id,p+Vector2(-10,-16),23)
			label(p.x+3,p.y-27,n,15,col,19,1)
			if u.status: label(p.x+26,p.y-27,"+" if u.status.keys()[0] in World.GOOD else "−",20,IVORY)
		if u.hp<u.maxhp or u.base or not u.b or selected:
			draw_rect(rect(p.x-25,p.y,51,6),INK)
			draw_rect(rect(p.x-24,p.y+1,49*maxf(0,u.hp/u.maxhp),4),col)
		if opt[13]: label(p.x-40,p.y-18,"X" if u.team else "O",16,IVORY)
	for shot in world.shots:
		draw_rect(Rect2(screen(shot.p),Vector2.ONE*6),GOLD if not shot.team else RED)
	if not opt[12]:
		for e in world.particles:
			for i in 19:
				var p=screen(e.p+Vector2.RIGHT.rotated(i*TAU/19)*e.r*(1-e.t))
				draw_rect(Rect2(p,Vector2.ONE*5),e.color)
	draw_set_transform(Vector2.ZERO)
	if page!="game": return
	if box_start.x>=0: draw_rect(Rect2(box_start,mouse-box_start).abs(),GOLD,false,2)
	if chosen>=0 and chosen<d.hand.size() and inside(mouse): ghost(d.hand[chosen])

func ghost(id):
	var c=CARDS[id]
	var p=world.center(id,at(mouse))
	var pos=screen(p)
	var ok=world.valid(id,p,selection)
	var col=TEAL if ok else RED
	if c.kind in [1,3]:
		var step=32*zoom
		var origin=screen(Vector2.ZERO)
		for i in B.W: draw_line(origin+Vector2(i*step,0),origin+Vector2(i*step,1280*zoom),Color(0,0,0,0.2))
		for i in B.H: draw_line(origin+Vector2(0,i*step),origin+Vector2(2048*zoom,i*step),Color(0,0,0,0.2))
		var r=Rect2(pos-Vector2.ONE*step*c.size/2,Vector2.ONE*step*c.size)
		draw_rect(r,Color(col,0.38))
		draw_rect(r,col,false,3)
	if c.kind==2: draw_arc(pos,world.radius(id)*zoom,0,TAU,48,col,3)
	icon(id,pos,c.size*32*zoom,Color(col,0.86))
	var lines=[]
	for i in related(id):
		var rule=RULES[i]
		var prediction=world.preview(i,id,p)
		var need=prediction[1]
		if need.is_empty():
			lines.push_front("+ "+recipe(i)+"  •  "+tr2(FX[rule[1]]))
			for part in rule[0]:
				for other in world.index.get(part,[]):
					if other.distance_to(prediction[0])<=B.LINK_RADIUS: draw_arc(screen(other),29*zoom,0,TAU,24,GOLD,3)
		else:
			var names=[]
			for k in need: names.append(title(k))
			lines.append("− "+" + ".join(names)+"  •  "+tr2(FX[rule[1]]))
	if lines:
		var x=clampf(mouse.x+44,10,807)
		if mouse.x>760: x=mouse.x-380
		var y=clampf(mouse.y-96,135 if tutorial>=0 else 60,492)
		frame(rect(x,y,340,19+24*mini(lines.size(),4)))
		for i in mini(lines.size(),4): label(x+11,y+7+i*24,lines[i],15,TEAL if lines[i].begins_with("+") else IVORY,317)

func inside(p):
	return p.y>57 and p.y<630 and (not merchant or p.x<1176) and not MINI.has_point(p)

func hand():
	var a=range(d.hand.size()).filter(func(i):return not handfilter or CARDS[d.hand[i]].kind==handfilter-1)
	if sorting: a.sort_custom(func(i,j):return d.hand[i]<d.hand[j])
	return a

func hud():
	frame(rect(0,0,1440,57))
	sprite(2,20,Vector2(31,28),35)
	label(56,13,d.gold,21,GOLD,78)
	label(138,16,"+%d / 10 s"%world.income,16,TEAL,115)
	label(273,14,tr2("День |Day ")+str(d.day)+"    •    %02d s"%(60-int(d.time)%60),19)
	for i in 4: btn(480+i*65,7,60,43,["II","×1","×2","×3"][i],"speed",i,speed==i)
	btn(755,7,136,43,"Замок|Castle","castle")
	btn(898,7,140,43,"Связи|Links","journal")
	btn(1045,7,168,43,"Торговец|Merchant","merchant",0,merchant)
	btn(1220,7,112,43,"Опции|Settings","options")
	btn(1339,7,94,43,"Меню|Menu","pause")
	if merchant:
		frame(rect(1177,57,263,426))
		sprite(0,35,Vector2(1214,95),59)
		label(1252,74,tr2("Торговец |Merchant ")+str(d.tier+1),20,GOLD,170)
		var h=mini(51,int(260.0/d.shop.size()))
		for i in d.shop.size():
			var id=d.shop[i]
			var y=128+i*h
			if id<0:
				label(1203,y,"—",15,EDGE)
				continue
			var r=rect(1188,y,240,h-1)
			var over=r.has_point(mouse)
			draw_rect(r,Color("3a495a") if over else INK)
			draw_rect(rect(1189,y,3,h-2),COLORS[CARDS[id].rare])
			icon(id,Vector2(1197+h*0.47,y+h/2),h-3)
			label(1202+h,y+(h-19)/2,title(id),15,TEAL if d.lock==i else IVORY,172-h)
			label(1373,y+(h-19)/2,world.price(id),15,GOLD if d.gold>=world.price(id) else RED,42,2)
			buttons.append([r,"buy",i])
			if over: hover=id
		btn(1188,392,115,39,"↑ %d G"%B.COST[d.tier] if d.tier<4 else "MAX","upgrade",0,false,d.tier<4)
		btn(1306,392,122,39,"↻ %d • %d G"%[d.rolls,0 if 2 in d.perks else 8],"reroll")
		btn(1188,435,240,39,"Улучшения|Upgrades","perks")
	frame(MINI.grow(6))
	draw_rect(MINI,Color("557646"))
	var ratio=MINI.size/Vector2(B.W*32,B.H*32)
	for l in d.land: draw_rect(Rect2(MINI.position+l.p*ratio,Vector2.ONE*4),Color("364b3c") if l.id not in [142,143] else Color("71b4dd"))
	for u in d.units.values(): draw_rect(Rect2(MINI.position+u.p*ratio-Vector2.ONE*2,Vector2.ONE*(8 if u.base else 4)),RED if u.team else TEAL)
	draw_rect(Rect2(MINI.position+at(Vector2.ZERO)*ratio,Vector2(1440,810)*ratio/zoom),IVORY,false,1)
	frame(rect(0,630,1440,180))
	btn(10,641,133,40,(["Все|All"]+TYPES)[handfilter],"handfilter")
	btn(10,687,133,40,"Сортировка|Sort","sort",0,sorting)
	btn(10,735,62,54,"<","turn",-1)
	btn(80,735,63,54,">","turn",1)
	var a=hand()
	turn=clampi(turn,0,maxi(0,(a.size()-1)/10))
	for i in 10:
		if i+10*turn>=a.size(): break
		var j=a[i+10*turn]
		var id=d.hand[j]
		var c=CARDS[id]
		var x=155+i*102
		var y=641-(9 if j==chosen else 0)
		var r=rect(x,y,98,153)
		var over=r.has_point(mouse)
		frame(r,Color("294359") if over else INK,GOLD if j==chosen else COLORS[c.rare])
		label(x+6,y+6,TYPES[c.kind],12,[TEAL,GOLD,Color("c89fff"),Color("bbdc7c"),RED][c.kind],86,1)
		icon(id,Vector2(x+49,y+62),74)
		label(x+4,y+102,title(id),15,IVORY,90,1)
		label(x+6,y+126,"Lv %d  •  %d G"%[world.lv(id),c.cost],12,COLORS[c.rare],86,1)
		buttons.append([r,"pick",j])
		if over: hover=id
	var show=hover if hover>=0 else (d.hand[chosen] if chosen>=0 and chosen<d.hand.size() else -1)
	if show>=0:
		label(1187,647,title(show),20,GOLD,232)
		label(1187,680,fx(show),16,TEAL,232)
		label(1187,706,summary(show,world.lv(show)),15,IVORY,232)
		label(1187,732,RARE[CARDS[show].rare],15,MUTED)
		var rows=related(show)
		if rows: label(1187,759,recipe(rows[int(clock/2)%rows.size()]),14,IVORY,230)
	elif selection:
		var u=d.units[selection[0]]
		label(1187,652,title(u.id)+" ×"+str(selection.size()),19,GOLD,230)
		label(1187,690,"%d / %d HP"%[u.hp,u.maxhp],18)
		label(1187,728,fx(u.id),16,TEAL,230)
		label(1187,760,summary(u.id,u.level),15,MUTED,230)
	else:
		label(1187,656,"ЛКМ • выбор|LMB • select",16)
		label(1187,690,"ПКМ • приказ / отмена|RMB • order / cancel",16)
		label(1187,730,"%d / %d    •    %d"%[turn+1,maxi(1,ceili(a.size()/10.0)),a.size()],17,GOLD)
	if show>=0 and hover>=0:
		var px=clampf(mouse.x-342,12,825)
		var py=clampf(mouse.y-110,132,490)
		frame(rect(px,py,339,124),INK,COLORS[CARDS[show].rare])
		label(px+13,py+8,title(show),19,GOLD,311)
		label(px+13,py+37,fx(show),16,TEAL,310)
		label(px+13,py+63,summary(show,world.lv(show)),15,IVORY,310)
		var tip=["Рядом со своей постройкой|Near a friendly building","Свободная земля у поселения|Free land near settlement","Цель: противники|Target: enemies","Свободные клетки|Vacant cells","В любой точке карты|Anywhere on the map"][CARDS[show].kind]
		if CARDS[show].skill in World.GOOD: tip="Цель: союзники|Target: allies"
		if CARDS[show].skill in World.SPAWNS: tip="Свободная клетка|Vacant tile"
		if show==116: tip="Цель: павшие союзники|Target: fallen allies"
		if show==117: tip="Сначала выделите отряд|Select a squad first"
		if show==104: tip="Цель: вражеское здание|Target: enemy structure"
		label(px+13,py+88,tip,15,MUTED,310)
	if tutorial>=0:
		frame(rect(20,70,1000,63),PANEL,GOLD)
		label(36,86,LESSONS[tutorial],18,IVORY,770)
		btn(822,81,75,41,">","next")
		btn(903,81,105,41,"Пропуск|Skip","skip")

const LESSONS=["Сдвиньте камеру: WASD, стрелки или средняя кнопка.|Pan with WASD, arrows or middle mouse.","Перетащите шахту на свободную зелёную клетку около замка.|Drag the mine to a green tile near your castle.","Каждые 10 секунд приходит золото. Дождитесь дохода.|Wait for gold. Income arrives every ten seconds.","Поставьте гору у шахты: добыча возрастёт на 30%.|Place a mountain near the mine to get 30% more.","Добавьте рядом кузницу для горного комплекса.|Add a forge nearby for a mining complex.","Разыграйте лучников около замка.|Deploy archers near the castle.","Выберите отряд ЛКМ и отправьте его вправо ПКМ. В бою он атакует сам.|Select a squad and right-click to march. Attacks are automatic.","Купите карту у торговца справа за золото.|Buy a card from the merchant on the right.","Улучшите торговца за 100 золота, чтобы открыть обновления.|Upgrade the merchant for 100 gold to unlock rerolls.","Огненный шар: накройте противника кругом заклинания.|Cast Fireball with an enemy inside its circle.","Разрушьте главную базу справа. Потеря своего замка завершит забег.|Destroy the eastern keep. Losing your castle ends the run.","Тратьте осколки в коллекции после забега. Нажмите > для продолжения.|Spend shards in Collection after the run. Press > to continue."]
func advance(i):
	if tutorial==i and i>=0:
		tutorial+=1
		if tutorial>=LESSONS.size(): tutorial=-1

const PERKS=["Витрина • ещё один слот|Display • one more slot","Караван • +1 обновление|Caravan • extra reroll","Бартер • бесплатные обновления|Barter • free rerolls","Бронь • ПКМ сохраняет слот на одно обновление|Reserve • RMB holds one slot through refresh","Скидка • 9%|Discount • 9%","Оптом • копия каждой четвёртой покупки|Wholesale • double every fourth purchase","Чёрный рынок • слот с закрытыми и открытыми картами|Black market • slot includes locked cards","Самоцвет • редкий слот|Gem • rare slot"]
func overlay():
	frame(rect(301,108,838,589),PANEL,GOLD)
	if page=="pause":
		var practice=d.get("lesson",false)
		label(335,149,"Пауза|Pause",32,GOLD,770,1)
		for i in 4: btn(475,246+88*i,490,65,["Продолжить|Resume","Настройки|Settings","Обучение|Tutorial" if practice else "Сохранить|Save","В меню|Return" if practice else "Сохранить и выйти в меню|Save & return"][i],["game","options","tutorial" if practice else "save","leave"][i])
		return
	btn(968,128,140,45,"Назад|Back","game")
	if page=="perks":
		label(338,130,"Улучшения торговца|Merchant upgrades",26,GOLD)
		for i in 8: btn(339,193+i*59,765,51,tr2(PERKS[i])+"   •   "+str(B.PERKS[i])+" G","perk",i,i in d.perks,i not in d.perks)
	else:
		label(338,130,"Действующие связи и указы|Active links & edicts",25,GOLD)
		var lines=[]
		for id in d.orders: lines.append(title(id)+"  •  "+fx(id))
		for i in world.active: lines.append(recipe(i)+"  •  "+tr2(FX[RULES[i][1]]))
		offset=clampi(offset,0,maxi(0,(lines.size()-1)/10))
		for i in mini(10,lines.size()-10*offset): label(345,205+i*40,lines[i+offset*10],17,IVORY,744)
		btn(345,620,74,45,"<","offset",-1)
		label(442,631,lines.size(),18,GOLD)
		btn(504,620,74,45,">","offset",1)

func action(a,i=0):
	music.play(0)
	match a:
		"quit": _notification(NOTIFICATION_WM_CLOSE_REQUEST)
		"back":
			page=prev if page=="options" else "home"
			binding=-1
		"lang": meta.lang=1-meta.lang;persist()
		"faction": faction=i
		"diff": diff=i
		"start","tutorial","resume": begin(a=="resume",a=="tutorial")
		"save": checkpoint();page="game"
		"leave": checkpoint();world=null;d={};page="home"
		"options": prev=page;page="options"
		"option":
			opt[i]=(opt[i]+10)%110 if i<4 else (opt[i]+1)%(4 if i in [5,6] else (3 if i in [8,9,10] else 2))
			apply_settings()
			persist()
		"key": binding=i
		"detail": detail=i;recipe_page=0
		"nextlink": recipe_page+=1
		"level":
			if meta.shards>=i and meta.levels.get(detail,0)<5:
				meta.shards-=i
				meta.levels[detail]=meta.levels.get(detail,0)+1
				music.play(3)
				persist()
		"spec": meta.spec[i]=1-meta.spec.get(i,0);persist()
		"offset": offset+=i
		"filter": filters[i]=(filters[i]+1)%[6,6,4,6,3][i];offset=0
		"handfilter": handfilter=(handfilter+1)%6;turn=0
		"sort": sorting=not sorting
		"turn": turn+=i
		"pick": chosen=i;pick_start=mouse;dragging=true
		"merchant": merchant=not merchant
		"speed": speed=i
		"castle": cam=World.HOME
		"next": advance(tutorial)
		"skip": tutorial=-1
		"buy","upgrade","reroll","perk":
			if not speed: notify("Снимите паузу|Unpause first");return
			var success=false
			match a:
				"buy":
					success=world.buy(i)
					if success: advance(7)
				"upgrade":
					success=world.upgrade()
					if success: advance(8)
				"reroll": success=world.reroll()
				"perk": success=world.upgrade(i)
			if not success: notify("Недостаточно золота или обновлений|Not enough gold or rerolls")
		_:
			offset=0
			filters=[0,0,0,0,0]
			query=""
			page=a
	buttons.clear()

func deploy():
	if chosen<0 or chosen>=d.hand.size(): return
	if not speed: notify("Снимите паузу|Unpause first");return
	var id=d.hand[chosen]
	if world.play(chosen,at(mouse),selection):
		chosen=-1
		advance({60:1,18:5,100:9}.get(id,-1))
	else: notify("Нет цели или места. Стройте ближе к своим зданиям.|No target or space. Build near your structures.")

func clicked(p,team):
	var best=-1
	var closest=INF
	for u in d.units.values():
		if u.team!=team: continue
		var distance=p.distance_to(u.p)
		if not u.b: distance=minf(distance,p.distance_to(u.p-Vector2(0,35)))
		if distance<maxf(28,18*CARDS[u.id].size) and distance<closest:
			best=u.key
			closest=distance
	return best

func command(p):
	var target=clicked(p,1)
	var j=0
	for k in selection:
		if k not in d.units or d.units[k].b: continue
		var dest=p+Vector2(j%4,j/4)*34
		if not world.open(world.cell(dest)): dest=Vector2(world.nearest(dest))*32+Vector2.ONE*16
		world.order(d.units[k],dest,target)
		j+=1
		advance(6)
	if j: music.play(4)

func _input(e):
	mouse=get_local_mouse_position()
	if e is InputEventKey and e.pressed and not e.echo:
		if binding>=0:
			if e.keycode!=KEY_ESCAPE:
				meta.keys[binding]=e.physical_keycode
				persist()
			binding=-1
			return
		if e.keycode==KEY_ESCAPE:
			if page=="game":
				if chosen>=0: chosen=-1
				else: action("pause")
			elif page in ["perks","journal","pause"]: action("game")
			elif page!="home": action("back")
			return
		if page in ["cards","army","links"]:
			if e.keycode==KEY_BACKSPACE: query=query.left(-1)
			elif e.unicode>=32 and query.length()<28: query+=String.chr(e.unicode)
			offset=0
		if page=="setup":
			if e.keycode==KEY_BACKSPACE: number=number.left(-1)
			elif e.unicode>=48 and e.unicode<=57 and number.length()<15: number+=String.chr(e.unicode)
		if page!="game": return
		if e.physical_keycode==meta.keys[4]: speed=1 if not speed else 0
		if e.physical_keycode==meta.keys[5]: cam=World.HOME
		if e.physical_keycode==meta.keys[6] and selection: cam=d.units[selection[0]].p
		if e.keycode>=KEY_0 and e.keycode<=KEY_9:
			if e.ctrl_pressed: d.groups[e.keycode]=selection.duplicate()
			else: selection=d.groups.get(e.keycode,[]).filter(func(k):return k in d.units)
	if e is InputEventMouseMotion and page=="game":
		if pan: cam-=e.relative/zoom;advance(0)
		if mini_drag: cam=(mouse-MINI.position)/MINI.size*Vector2(B.W,B.H)*32;advance(0)
	if not e is InputEventMouseButton: return
	if not e.pressed:
		if e.button_index==MOUSE_BUTTON_MIDDLE: pan=false
		if e.button_index==MOUSE_BUTTON_LEFT:
			if page=="game":
				if dragging and mouse.distance_to(pick_start)>8 and inside(mouse): deploy()
				elif box_start.x>=0:
					if not e.shift_pressed: selection=[]
					var r=Rect2(box_start,mouse-box_start).abs()
					if r.size.length()<7:
						var k=clicked(at(mouse),0)
						if k>=0 and k not in selection: selection.append(k)
					else:
						for u in d.units.values():
							if not u.team and not u.b and (r.has_point(screen(u.p)) or r.has_point(screen(u.p)-Vector2(0,40))) and u.key not in selection: selection.append(u.key)
			box_start=Vector2(-1,-1)
			dragging=false
			mini_drag=false
		return
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var dir=1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1
		if page in ["cards","links","army","journal"]: offset-=dir
		elif page=="game":
			if mouse.y>=630: turn-=dir
			else:
				var p=at(mouse)
				zoom=clampf(zoom+dir*[0.08,0.16,0.25][opt[9]],0.71,2.4)
				cam+=p-at(mouse)
		return
	for b in buttons:
		if b[0].has_point(mouse):
			if e.button_index==MOUSE_BUTTON_LEFT: action(b[1],b[2])
			elif e.button_index==MOUSE_BUTTON_RIGHT and b[1]=="buy" and 3 in d.perks: d.lock=b[2]
			return
	if page!="game": return
	match e.button_index:
		MOUSE_BUTTON_MIDDLE: pan=true
		MOUSE_BUTTON_RIGHT:
			if chosen>=0: chosen=-1
			elif inside(mouse): command(at(mouse))
		MOUSE_BUTTON_LEFT:
			if MINI.has_point(mouse):
				mini_drag=true
				cam=(mouse-MINI.position)/MINI.size*Vector2(B.W,B.H)*32
			elif inside(mouse):
				if chosen>=0: deploy()
				else: box_start=mouse
