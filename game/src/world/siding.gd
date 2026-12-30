extends RefCounted
const F=preload("res://src/world/frontier.gd")
const Yard=preload("res://src/train/marshalling.gd")
var previous
var train
var site=-1
func open(g):
 var ui=g.atlas
 if ui.n.active or ui.n.a.end:return
 site=ui.n.a.city
 ui.panel(g,"signal")
 if F.scan(ui.n):
  g.sound(5)
  ui.commit(g)
func start(g):
 var n=g.atlas.n
 if n.active or n.a.end or n.a.city!=site or F.has(n.a,"cleared",site):return
 if previous==null:
  previous=g.freight
  train=g.s
 g.freight=Yard.new()
 F.configure(n,g.freight.f)
 g.s=g.freight.f.train
 g.ride.reset(g.s)
 g.phase=0
 g.atlas.panel(g,"spur")
func leave(g):
 if previous!=null:
  g.freight=previous
  g.s=train
  g.phase=0
  g.ride.reset(g.s)
  previous=null
  train=null
 g.atlas.panel(g,"map")
func key(g,k):
 if k==KEY_ESCAPE:act(g,"back")
 elif g.panel=="net_signal":
  if k==KEY_ENTER:act(g,"explore")
 elif g.freight.f.success:
  if k in [KEY_1,KEY_2]:act(g,"loot" if k==KEY_1 else "relay")
 elif k==KEY_R:act(g,"restart")
 elif k==KEY_SPACE:act(g,"go")
 elif k in [KEY_1,KEY_2,KEY_3,KEY_4]:act(g,"gear"+str(k-KEY_1))
func act(g,id):
 var ui=g.atlas
 if id=="back":
  leave(g)
  return
 if g.panel=="net_signal":
  if id=="explore":start(g)
  return
 var f=g.freight.f
 if f.success:
  if id in ["loot","relay"]:
   var result=F.settle(ui.n,f,site,id=="relay")
   if result:
    leave(g)
    ui.note=result
    g.sound(2)
    ui.commit(g)
  return
 if id=="restart" or (id=="go" and f.reason):start(g)
 elif not f.reason:
  if id=="go":g.live=not g.live
  elif id in ["gear0","gear1","gear2","gear3"]:
   var index=int(id.right(1))
   if index!=f.notch:
    f.notch=index
    g.machinery.cue("brake" if index>=2 else "lever",g.gain())
 g.queue_redraw()
func advance(g,dt):
 var yard=g.freight
 var f=yard.f
 if yard.console.follow(f,dt,g.motion):g.queue_redraw()
 if not g.live:return
 g.phase+=minf(.25,dt)
 while g.phase>=.05 and g.live:
  g.phase-=.05
  var crossed=f.passed
  f.step()
  yard.motion.step(f)
  g.ride.braking=maxf(0,-f.force/f.mass)
  if f.reason:
   g.phase=0
   g.live=false
   yard.console.dragging=false
   g.sound(2 if f.success else 3)
  elif not crossed and f.passed:g.sound(1)
 g.queue_redraw()
func rewards(g,n,y,picking):
 var key=F.CARGO[site]
 var actual=mini(30-n.a[n.KEYS[key]],F.supply(n))
 var amount="%s +%d    /    %d 币"%[n.GOODS[key],actual,F.money(n)]
 for i in range(2):
  var x=247+483*i
  var c=g.GOLD if i==0 else g.ICE
  g.box(x,y,461,104,Color("152936"))
  g.box(x,y,4,104,c)
  g.text(x+20,y+34,"回收    /    "+amount if i==0 else "架设电台    /    加入同盟",19,c)
  g.text(x+20,y+69,("库存上限 30，超出部分无法带走" if actual<F.supply(n) else "物资与铁路币立即入库") if i==0 else "本地归同盟，邻区压力降低一级",16,g.PALE)
  g.text(x+20,y+92,"适合补充途中消耗" if i==0 else "往后交付到任意同盟站多得 8 币",15,g.PALE)
  if picking:g.pad(x,y+124,461,53,["1    装车带走","2    架设电台"][i],["loot","relay"][i],i==0)
func landscape(g,x,y,industrial,c):
 var ink=Color("111f28")
 if industrial:
  for j in range(3):
   var px=x+j*65
   var top=y-160+j*29
   g.box(px,top,29,y-top,ink)
   for i in range(3):g.box(px,top+i*17+5,29,8,Color("a14635"))
   g.box(px-3,top-2,35,5,c)
  for j in range(4):
   var px=x-43+70*j
   g.draw_colored_polygon(PackedVector2Array([Vector2(px,y),Vector2(px,y-71),Vector2(px+70,y-98),Vector2(px+70,y)]),ink)
   for i in range(3):g.box(px+12+16*i,y-54,11,32,Color(c,.46))
 else:
  g.box(x-59,y-81,284,81,ink)
  g.box(x-91,y-93,348,15,ink)
  g.box(x-91,y-93,348,4,c)
  for j in range(6):g.box(x-38+j*43,y-62,25,26,Color(c,.68))
  g.box(x+78,y-170,5,85,ink)
  for i in range(1,4):g.draw_arc(Vector2(x+81,y-157),12*i,3.65,5.77,16,c,2,true)
  g.world.glow(g,x+81,y-157,36,36,c)
func render(g):
 var n=g.atlas.n
 var owner=F.faction(n,site)
 var c=F.COLORS[owner]
 if g.panel=="net_signal":
  g.box(0,0,1440,810,g.INK)
  g.draw_texture_rect(g.SCENERY[F.LINE[site]],Rect2(0,-130,1440,720),false,Color(.65,.78,.85))
  g.box(0,0,1440,810,Color(g.INK,.34))
  landscape(g,955,321,F.KIND[site]=="废弃工业区",c)
  g.box(211,320,1018,419,g.INK)
  g.box(211,320,1018,4,c)
  g.box(238,147,540,145,Color(g.INK,.91))
  g.text(263,187,"截获信号     /     "+n.CITIES[site]+"    ·    "+F.KIND[site],18,c)
  g.text(261,248,F.SITES[site],42)
  g.text(267,280,F.FACTIONS[owner]+"    ·    "+["调度宽限 6 秒","回收物资多 1 份","少 4 秒，回收多 14 币"][owner],17,c)
  g.text(250,367,F.NOTES[site],20,g.PALE)
  g.text(250,410,"%d 米支线    /    %d 秒    /    %d 米处限速 %d m/s    /    停入末端 24 米停车区"%[F.LENGTH[site],F.seconds(n),roundi(.46*F.LENGTH[site]),n.Fleet.SAFE[F.LINE[site]]],18,g.GOLD)
  if F.has(n.a,"cleared",site):
   g.text(250,519,"已架设同盟电台    /    邻区压力降低" if F.has(n.a,"beacons",site) else "物资已回收    /    此处已搜寻完毕",25,c)
  else:
   g.text(250,459,"使用站内调车组，不消耗主线天数或燃料。停稳后从下列奖励中选一项。",17,g.ICE)
   rewards(g,n,484,false)
   g.pad(740,639,456,57,"进入支线    ↵","explore",true)
  g.pad(247,639,270,57,"返回地图    Esc","back")
  return
 var yard=g.freight
 var f=yard.f
 var s=g.s
 var travel=s.x+s.v*g.phase
 g.scenery(travel,travel,s.t*.05+g.phase)
 landscape(g,950+(s.route[5]-travel)*4,333,F.KIND[site]=="废弃工业区",c)
 yard.consist(g,1.0,travel)
 g.world.weather(g,travel,s.t*.05+g.phase)
 g.box(0,0,1440,121,Color(g.INK,.93))
 g.text(46,43,"支 线 调 车    /    "+F.FACTIONS[owner],17,c)
 g.text(45,92,F.SITES[site],31)
 g.text(396,46,"当前坡度 %+d‰     /     逆风 %d m/s"%[f.grade(),s.wind],18,g.PALE)
 g.text(396,90,"已通过限速区" if f.passed else "前方 %d m    /    落石限速 %d m/s"%[ceil(f.crossing-s.x),f.SAFE[f.map]],22,g.ICE if f.passed else g.GOLD)
 g.text(993,44,"封锁倒计时",17,g.PALE)
 g.text(993,91,"%.1f s"%f.time_left(),31,g.GOLD)
 g.pad(1190,34,202,54,"返回    Esc","back")
 var margin=f.stopping()-f.left()
 var msg="空格发车   /   1 牵引   2 滑行   3 常用制动   4 紧急制动"
 if g.live:
  msg="留意停车预测，三角标进入青色区后按 3" if f.passed else "红刻度是限速点    /    提前按 2 滑行，超速时按 3"
  if f.passed and s.v<4:msg="按 1 恢复牵引，留意剩余时间"
  if margin>=0:msg="保持制动，停稳后可领取奖励" if f.notch==2 else "已进入制动窗口，按 3"
  if margin>24:msg="预计越线，按 4 紧急制动"
 elif s.t:msg="暂停中   /   可预选挡位   ·   空格继续   ·   R 重试"
 yard.console.frame(g,msg,g.RED if margin>24 else g.GOLD)
 yard.console.controls(g,f)
 if not f.reason:return
 g.hits.clear()
 g.box(0,0,1440,810,Color(g.INK,.72))
 g.box(206,174,1028,466,g.INK)
 g.text(248,245,F.SITES[site]+"    /    "+("调车完成" if f.success else "未能进站"),29,c)
 if f.success:
  g.text(248,298,"用时 %.2f 秒    ·    停入 %.1f 米    /    选择一项，确认后自动保存"%[s.t*.05,-f.left()],19,g.PALE)
  rewards(g,n,334,true)
  g.pad(249,553,288,47,"放弃奖励并返回    Esc","back")
 else:
  g.text(248,348,f.reason,21,g.RED)
  g.text(248,408,"重试不消耗天数和物资。",18,g.PALE)
  g.pad(248,522,364,56,"返回地图    Esc","back")
  g.pad(737,522,454,56,"重新调车    R","restart",true)
