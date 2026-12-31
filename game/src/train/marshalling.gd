extends RefCounted
const Fleet=preload("res://src/train/freight.gd")
const Stock=preload("res://src/train/rolling_stock.gd")
const Cab=preload("res://src/ui/cab.gd")
const STEEL=Color("172b38")
const EDGE=Color("3a525e")
const PAINT=[Color("ffcd7c"),Color("fc8d59"),Color("83e8ed"),Color("bad0ac"),Color("8abffe"),Color("f2ebe0")]
const Duel=preload("res://src/combat/black_flag.gd")
const Guns=preload("res://src/combat/gunnery.gd")
var console=preload("res://src/ui/console.gd").new()
var motion=preload("res://src/train/freight_motion.gd").new()
var duel
var f=Fleet.new()
func engage(g):
 console.dragging=false
 console.handle=f.notch
 var boss=g.atlas.n.trip.boss
 duel=preload("res://src/combat/flagship.gd").new() if boss else Duel.new()
 duel.boss=boss
 duel.begin(f)
 g.panel="freight"
 g.live=false
 g.phase=0
 g.queue_redraw()
func combat_input(g,id):
 if g.saved_yard!=null:
  if id=="edit":
   g.exit_practice()
   return true
  if id=="restart" or ((duel.result or f.reason) and id=="go"):
   g.practice(false,duel.boss)
   return true
 if id in ["restart","edit"]:return false
 if f.reason:return false
 if duel.result:
  if id=="go":
   g.scenery_fx.retreat_tick=g.s.t
   g.scenery_fx.retreat_origin=duel.nose()
   duel=null
   motion.clear()
   g.live=true
  return true
 if id=="go" or id.begins_with("gear"):return false
 if id=="cycle":duel.cycle()
 elif id in ["lock0","lock1","lock2"]:duel.select(int(id.right(1)))
 elif g.live and id=="fire":duel.fire(g)
 elif g.live and id=="guard":duel.protect(g)
 return true
var selected=0
var hint=""
var shelf=ConfigFile.new()
var file="user://freight-10.ini"
var launch=0.0
var weak=0
var saved=true
var personal=0
func open(g):
 if FileAccess.file_exists(file):shelf.load(file)
 f.decode(shelf.get_value("yard","last",Fleet.STOCK[0]))
 selected=0
 edit(g)
func restore_draft():
 if f.damage.removed:f.decode(f.draft())
func edit(g):
 restore_draft()
 console.reset()
 motion.reset()
 duel=null
 if g.atlas.enabled:
  g.atlas.n.active=false
  f.map=g.atlas.n.offer(g.atlas.n.target).map
 g.live=false
 g.phase=0
 g.panel="works"
 hint=""
 selected=clampi(selected,0,f.cars.size()-1)
 f.reset()
 if g.atlas.enabled:f.load_stock(g.atlas.n.a.fleet,g.atlas.n.a.tech)
 f.step()
 launch=f.ratio
 weak=f.joint+1
 f.reset()
 if g.atlas.enabled:f.load_stock(g.atlas.n.a.fleet,g.atlas.n.a.tech)
 g.s=f.train
 g.ride.reset(g.s)
 g.queue_redraw()
func save():
 saved=shelf.save(file)==OK
 return saved
func start(g):
 restore_draft()
 console.reset()
 motion.reset()
 duel=null
 f.reset()
 if g.atlas.enabled:f.load_stock(g.atlas.n.a.fleet,g.atlas.n.a.tech)
 if f.blocked():
  hint=f.blocked()
  return
 f.reset()
 if g.atlas.enabled:g.atlas.n.active=false
 if g.atlas.enabled and not g.atlas.n.depart(f):
  hint="委托条件变化，请返回路网重选"
  return
 g.s=f.train
 g.ride.reset(g.s)
 g.phase=0
 g.live=false
 g.panel="freight"
 if g.atlas.enabled:
  g.scenery_fx.setup(g)
  g.onboard.reset(f)
 hint=""
 if not g.atlas.enabled:
  shelf.set_value("yard","last",f.code())
  save()
 g.queue_redraw()
func key(g,k):
 if g.panel=="works":
  if k>=KEY_1 and k<=KEY_6 and k-KEY_1<f.cars.size():act(g,"pick"+str(k-KEY_1))
  elif k==KEY_LEFT:act(g,"prev")
  elif k==KEY_RIGHT:act(g,"next")
  elif k==KEY_ENTER:act(g,"test")
  elif k==KEY_ESCAPE:act(g,"home")
  elif k==KEY_BACKSPACE:act(g,"remove")
  return
 if duel!=null and k in [KEY_Q,KEY_J,KEY_K]:
  act(g,{KEY_Q:"cycle",KEY_J:"fire",KEY_K:"guard"}[k])
  return
 if k==KEY_U:act(g,"watch")
 elif k==KEY_X:act(g,"release")
 elif k==KEY_C:act(g,"inside")
 elif k==KEY_ESCAPE:act(g,"edit")
 elif k==KEY_SPACE:act(g,"go")
 elif k==KEY_R:act(g,"restart")
 elif k>=KEY_1 and k<=KEY_4:act(g,"gear"+str(k-KEY_1))
func act(g,id):
 g.queue_redraw()
 var n=int(id.right(1)) if id.right(1).is_valid_int() else -1
 if id=="copy":
  DisplayServer.clipboard_set(f.code())
  hint="已复制  "+f.code()
  return
 if g.panel=="freight":
  if duel!=null and combat_input(g,id):return
  if g.saved_yard!=null and duel==null:
   if id=="edit":
    g.exit_practice()
    return
   if id=="restart" or (id=="go" and f.reason):
    g.practice(true)
    return
  if id=="watch" and g.atlas.enabled and not f.reason:g.manifest.open(g)
  elif id=="release" and g.atlas.enabled and not f.reason:
   if not f.damage.removed:
    g.atlas.cut_count=1
    g.atlas.note=""
    g.atlas.panel(g,"release")
  elif id=="inside" and g.atlas.enabled and not f.reason:g.onboard.open(g)
  elif id=="edit":edit(g)
  elif id=="restart" or (id=="go" and f.reason):start(g)
  elif id=="go":g.live=not g.live
  elif id.begins_with("gear") and not f.reason:
   if f.notch==n:return
   f.notch=n
   g.machinery.cue("brake" if n>=2 else "lever",g.gain(),1.12 if n==3 else 1.0)
  return
 if id=="home":
  if g.atlas.enabled:g.atlas.back_from_yard(g)
  else:g.go_title()
  return
 if id=="test":
  start(g)
  return
 if id.begins_with("pick"):
  selected=n
  hint=""
  return
 if id=="paste":
  if not f.decode(DisplayServer.clipboard_get()):
   hint="无效的 FT1 编组码，草稿已保留"
   return
  selected=0
 elif id.begins_with("save"):
  shelf.set_value("plans",str(n),f.code())
  hint="蓝图 %d 已保存"%(n+1) if save() else "写入失败，请检查磁盘空间"
  return
 elif id.begins_with("load"):
  if not f.decode(shelf.get_value("plans",str(n),"")):
   hint="这个蓝图槽为空或存档损坏"
   return
  selected=0
 elif id.begins_with("line"):
  f.map=n
 elif id=="preset":
  f.decode(Fleet.STOCK[f.map])
  selected=0
 elif id.begins_with("loco"):f.motor=n
 elif id.begins_with("add"):
  if f.cars.size()>=6:
   hint="最多挂接 6 节，先卸下一节"
   return
  f.cars.insert(selected+1,[n,0])
  selected+=1
 elif id.begins_with("fit"):f.cars[selected][1]=n
 elif id=="remove":
  if f.cars.size()==1:
   hint="至少保留一节挂车"
   return
  f.cars.remove_at(selected)
 elif id in ["prev","next"]:
  var target=selected+(-1 if id=="prev" else 1)
  if target<0 or target>=f.cars.size():return
  var car=f.cars.pop_at(selected)
  f.cars.insert(target,car)
  selected=target
 else:return
 edit(g)
 g.sound(1)
func advance(g,delta):
 if console.follow(f,delta,g.motion):g.queue_redraw()
 if not g.motion:motion.clear()
 elif (g.live or (duel!=null and duel.result)) and motion.update(minf(delta,.1)):g.queue_redraw()
 if not g.live:return
 g.phase+=minf(.25,delta)
 while g.phase>=.05 and g.live:
  g.phase-=.05
  var prev=f.passed
  var fires=f.damage.state.count(2)
  f.step()
  motion.step(f)
  if f.damage.state.count(2)>fires:g.sound(5)
  elif fires and f.train.t%60==0:g.machinery.fx(1,g.gain()*.55)
  if g.panel=="net_inside" and not f.reason:g.onboard.progress(g)
  if duel!=null and not f.reason:duel.step(g,f)
  if g.atlas.enabled and not f.reason:g.atlas.n.watch.tick(g)
  if g.atlas.enabled and not f.reason and g.atlas.n.interrupt(f):
   g.onboard.stop()
   g.atlas.encounter(g)
   break
  g.ride.braking=maxf(0,-f.force/f.mass)
  if f.passed and not prev:g.sound(1)
  if f.reason:
   g.live=false
   g.phase=0
   if g.panel in ["net_inside","net_watch"]:
    g.onboard.stop()
    g.panel="freight"
   if g.saved_yard!=null:pass
   elif f.success and g.atlas.enabled:
    g.atlas.arrive(g)
   elif f.success:
    personal=maxi(f.score,int(shelf.get_value("score",str(f.map),0)))
    shelf.set_value("score",str(f.map),personal)
    save()
   g.sound(2 if f.success else 3)
 g.queue_redraw()
# One renderer for the siding and the moving consist. The scale also applies
# to track displacement so the wheel tread rolls without apparent slip.
func vehicle(g,i,origin,scale,dist,moving):
 var loco=i==f.cars.size()
 var k=5 if loco else f.cars[i][0]
 var atlas=[0,1,2,0,2,3][k]
 var h=185 if atlas==1 else 154
 var color=PAINT[k]
 g.draw_set_transform(origin-Vector2(0,495)*scale,0,Vector2.ONE*scale)
 g.wheels(0,dist)
 if moving:
  motion.brakes(g,f,f.train.t*.05+g.phase)
  motion.slipstream(g,f,f.train.t*.05+g.phase)
 if loco:Stock.hardware(g,0,dist)
 if moving and g.motion:
  var left=motion.z[2*i]
  var right=motion.z[2*i+1]
  var pitch=atan2(right-left,183.0)
  var pivot=origin+Vector2(65,-45+left)*scale
  g.draw_set_transform(pivot-Vector2(65,450).rotated(pitch)*scale,pitch,Vector2.ONE*scale)
 g.draw_texture_rect_region(g.CARS,Rect2(0,450-h,317,h),g.ATLAS[atlas],Color.WHITE.lerp(Color("a6bdd7"),g.world.dark*.74 if moving else 0.0))
 if k==1:
  g.box(121,383,74,48,g.INK)
  for j in range(7):
   g.box(128+9*j,388,5,38,color if not moving or (f.notch==0 and f.train.remaining()>0) else EDGE)
  g.box(141,267,36,10,STEEL)
 if k==3:
  for j in range(5):
   var x=21+j*55
   g.box(x,324,54,106,Color("3c5149"))
   g.box(x+2,326,50,3,Color("8c9d87"))
   g.line(x+5,410,x+48,351,Color("233533"),7)
   for y in [334,421]:
    for u in [6,46]:g.draw_circle(Vector2(x+u,y),3,color)
  g.box(134,347,45,54,STEEL)
  g.box(137,351,39,6,color)
  g.line(145,367,156,384,color,6)
  g.line(156,384,170,367,color,6)
 if k==4:
  for cx in [103,211]:
   g.draw_circle(Vector2(cx,389),43,g.INK)
   g.draw_arc(Vector2(cx,389),34,0,TAU,32,color,8)
   for j in range(4):
    g.draw_line(Vector2(cx,389),Vector2(cx,389)+Vector2.from_angle(j*PI*.5+.76)*32,EDGE,6)
   for j in range(12):
    var pt=Vector2(cx,389)+Vector2.from_angle(j*PI/6)*34
    g.draw_circle(pt,2.3,STEEL)
   g.draw_circle(Vector2(cx,389),12,EDGE)
   g.draw_circle(Vector2(cx,389),8,g.GOLD)
   if moving and f.notch>1:
    g.world.glow(g,cx,389,54,54,Color(1,.32,.11,.68))
    g.draw_arc(Vector2(cx,389),36,0,TAU,32,g.RED,4)
 if loco:
  if moving:g.world.headlight(g,0)
 else:
  g.box(17,317,51,27,g.INK)
  g.mid(42,338,"0"+str(i+1),19,color)
  if f.cars[i][1]:
   g.box(244,317,55,27,g.INK)
   g.mid(271,338,["","电","钩","刹"][f.cars[i][1]],18,g.GOLD)
 if loco and f.kit.body:
  var accent=f.kit.COLOR[f.kit.body]
  g.box(32,407,101,7,accent)
  for j in range(f.kit.body):g.line(44+j*12,386,38+j*12,402,accent,4)
 if f.damage.state[i]:
  Service.scorch(g,156,361,f.damage.state[i],f.train.t*.05)
 if loco and f.kit.gun and duel==null:
  g.draw_set_transform(origin+Vector2(108,-201)*scale,.055,Vector2(-.36,.36)*scale)
  Guns.Lab.weapon(g,f.kit.gun,f.kit.COLOR[f.kit.gun])
 g.draw_set_transform(Vector2.ZERO)
const Service=preload("res://src/world/service.gd")
func scene(g):
 if g.panel=="works":yard(g)
 else:drive(g)
func yard(g):
 var m=f.map
 var cars=f.cars
 var n=cars.size()
 var k=cars[selected][0]
 var gear=cars[selected][1]
 g.box(0,0,1440,810,g.INK)
 g.draw_texture_rect(g.SCENERY[m],Rect2(0,0,1440,720),false,Color(.68,.77,.86,.58))
 g.box(0,0,1440,120,Color(g.INK,.94))
 g.text(45,38,"北 境 铁 路    /    开 放 铁 路     15" if g.atlas.enabled else "北 境 铁 路    /    自 由 编 组     10",16,g.GOLD)
 g.text(43,87,"货运编组场",34)
 if g.atlas.enabled:
  var navi=g.atlas.n
  var city=navi.target
  g.text(327,97,navi.Tech.label(navi.a.tech)+"    ·    研发点 %d"%navi.a.tech.points,16,g.GOLD)
  g.text(327,64,navi.CITIES[navi.a.city]+"  →  "+navi.CITIES[city]+"     /     "+Fleet.Sim.ROUTES[m][0]+"    ·    "+navi.TASK[navi.offer(city).job],21,g.ICE)
 else:
  for j in range(3):g.pad(370+j*144,33,132,45,Fleet.Sim.ROUTES[j][0],"line"+str(j),m==j)
 g.pad(886,33,144,45,"本线推荐","preset")
 g.pad(1043,33,145,45,"读取编组码","paste")
 g.pad(1201,33,190,45,"返回路网" if g.atlas.enabled else "返回主菜单","home")
 g.box(0,120,1440,45,Color(g.INK,.78))
 var seconds=Fleet.LIMIT[m]+(g.atlas.n.offer(g.atlas.n.target).time if g.atlas.enabled else 0)
 g.text(46,150,"委托    /    至少 %d 吨    ·    %d 秒内停车    ·    轴重上限 %.1f 吨    ·    落石区 %.0f m/s 或装甲防护"%[Fleet.TARGET[m],seconds,Fleet.AXLE[m],Fleet.SAFE[m]],19)
 g.text(1186,150,"尾部   →   机车",18,g.GOLD)
 var width=minf(206,1344.0/(n+1))
 var x0=(1440-width*(n+1))*.5
 g.box(0,356,1440,454,g.INK)
 g.box(0,354,1440,5,g.PALE)
 for i in range(n+1):
  var x=x0+i*width
  var kind=5 if i==n else cars[i][0]
  if i<n:
   var rect=Rect2(x+3,176,width-6,223)
   g.hits.append([rect,"pick"+str(i),g.panel])
   if i==selected or rect.has_point(g.get_local_mouse_position()):
    g.draw_rect(rect,Color(.12,.22,.26,.6))
    g.draw_rect(rect,g.GOLD if i==selected else g.ICE,false,2)
   g.box(x+width-21,356-width*.17,42,7,EDGE)
   var bus=f.bus[i]
   g.mid(x+width*.5,423,"%d / %d kW"%bus,16,g.ICE if bus[0]<=bus[1] else g.RED)
  g.box(x+10,186,width-20,31,Color(g.INK,.9))
  g.mid(x+width*.5,208,Fleet.KIND[kind]+("  "+f.damage.STATE[f.damage.state[i]] if f.damage.state[i] else "   %d t"%f.bodies[i][0]),17,g.RED if f.damage.state[i] else PAINT[kind])
  vehicle(g,i,Vector2(x+width*.05,354),width*.9/317,0,false)
  g.mid(x+width*.5,387,Fleet.FIT[cars[i][1]] if i<n else "%.0f kW"%f.bodies[-1][2],17,g.GOLD if selected==i else g.PALE)
 g.mid(x0+width*(n+.5),423,"←   接头负荷",16,g.PALE)
 g.line(45,440,1395,440,EDGE,2)
 g.text(46,474,"选中  0%d    /    %s     ·     %s"%[selected+1,Fleet.KIND[k],Fleet.INFO[k]],20,g.GOLD)
 g.pad(541,450,89,34,"← 左移","prev")
 g.pad(639,450,89,34,"右移 →","next")
 g.pad(737,450,89,34,"卸下","remove")
 for j in range(4):g.pad(46+j*197,498,184,37,Fleet.FIT[j]+"  +%d t"%Fleet.ADD[j],"fit"+str(j),gear==j)
 g.text(46,562,"右侧接头    /    "+["600 kW    ·    96 kN","1200 kW    ·    96 kN","600 kW    ·    185 kN","额外制力 32 kN，受黏着限制"][gear],16,g.PALE)
 for j in range(5):g.pad(46+j*158,579,146,39,"＋ "+Fleet.KIND[j],"add"+str(j))
 g.text(46,660,"机车功率",17,g.PALE)
 for j in range(3):g.pad(151+j*135,633,124,38,"%d kW"%Fleet.POWER[j],"loco"+str(j),f.motor==j)
 g.pad(571,633,254,38,"复制编组码","copy")
 g.line(856,457,856,674,EDGE,2)
 g.text(885,474,"%d 节    /    %d 吨    ·    载货 %d 吨"%( [n+1,f.mass,f.payload] ),22,g.ICE)
 var extra=1.5 if g.atlas.enabled and g.atlas.n.a.hp[4]>0 else 0.0
 g.text(885,515,"最大轴重 %.2f t    ·    满电 %.1f kWh"%[f.axle,f.capacity+extra],18,g.RED if f.axle>Fleet.AXLE[m] else g.PALE)
 g.text(885,551,"可用 %.0f kW    ·    常用制力 %.1f kN"%[f.available,f.brake_force],18)
 g.text(885,588,"起步车钩峰值   %d 号    /    %.0f%%"%[weak,launch*100],18,g.RED if launch>1 else g.ICE)
 var alert=f.blocked()
 if not alert and launch>1:alert="起步有断钩风险，检查重车钩和动力厢位置"
 if not alert and f.factor<1:alert="接头供电受限，动力厢降至 %.0f%%"%[100*f.factor]
 g.text(885,631,alert if alert else "准予发车    /    进站后在 24 米内停稳",18,g.RED if alert else g.GOLD)
 g.text(885,661,("装甲防护已就绪" if f.shield else "未装甲，落石前需减速")+"    ·    超载 1 秒断钩",16,g.PALE)
 g.line(45,688,1395,688,EDGE,2)
 g.text(46,720,hint if hint else "点击车厢选择，新增车厢插在右侧。存入会覆盖对应蓝图。",17,g.GOLD if hint else g.PALE)
 for j in range(3):
  var x=46+j*274
  g.pad(x,737,124,40,"存入 0%d"%(j+1),"save"+str(j))
  g.pad(x+131,737,109,40,"读取 0%d"%(j+1),"load"+str(j))
 g.text(887,753,"装车后进入驾驶台" if g.mobile or g.pad_active else "回车进入驾驶台",17,g.PALE)
 g.pad(1090,709,300,66,"确认装车    ▶" if g.atlas.enabled else "装车试跑    ▶","test",not f.blocked())
func drive(g):
 var s=g.s
 var m=f.map
 var t=s.t*.05+g.phase
 var n=f.cars.size()+1
 var scale=minf(1.0,1360.0/(350*n))
 var travel=s.x+s.v*g.phase
 var shake=motion.offset if g.motion and duel!=null else Vector2.ZERO
 g.draw_set_transform(shake)
 g.scenery(travel,travel*scale,t)
 if g.atlas.enabled:g.scenery_fx.corridor(g,travel,scale,t+g.scenery_fx.clock if g.motion else 0.0)
 var end=1390.0
 var at=end+(s.route[5]-travel)*24*scale
 var rock=end+(Fleet.ROCK[m]-travel)*24*scale
 for px in ([] if duel!=null else [rock,at,at+24*24*scale]):
  if px<0 or px>1470:continue
  var color=g.RED if px==rock else g.ICE
  g.box(px,219,7,276,g.INK)
  g.box(px-38,177,82,45,g.INK)
  g.mid(px+3,206,"落石" if px==rock else ("进站" if px==at else "停车线"),19,color)
  g.world.glow(g,px+4,232,28,28,color)
 g.box(at,496,24*24*scale,7,g.ICE)
 consist(g,scale,travel)
 if g.atlas.enabled and not s.t and not g.live and g.scenery_fx.dock<g.scenery_fx.LOAD_TIME:g.scenery_fx.hoist(g,scale)
 if not g.atlas.enabled or travel/s.route[5]<.55 or travel/s.route[5]>.66:g.world.weather(g,travel,t)
 if duel!=null and (not f.reason or g.saved_yard!=null):
  g.draw_set_transform(Vector2.ZERO)
  Guns.render(g,self,duel,scale)
  return
 g.draw_set_transform(Vector2.ZERO)
 if g.manifest.view.exit_time>0 and g.panel=="freight":g.manifest.view.layer(g,true)
 for i in range(28):g.box(0,i*6,1440,6,Color(g.INK,1.0-i*.035))
 g.text(46,40,"北 境 货 运   /   0%d    ·    %d 节    %d t"%[m+1,n,f.mass],17,g.GOLD)
 g.text(45,91,s.route[0]+"    /    "+str(f.payload)+" 吨",34)
 g.text(434,50,"站台停车区    %d – %d m    ·    停稳交付"%[s.route[5],s.route[5]+24],21)
 g.text(435,89,"已通过落石区" if f.passed else "前方 %d m 落石    /    "%ceili(Fleet.ROCK[m]-s.x)+("装甲防护" if f.shield else "限速 %.0f m/s"%Fleet.SAFE[m]),20,g.ICE if f.shield or f.passed else g.GOLD)
 g.text(1046,47,"风暴抵达",16,g.PALE)
 g.text(1044,89,"%.1f s"%f.time_left(),32,g.GOLD)
 g.pad(1234,39,162,46,"退出练习" if g.saved_yard!=null else "回编组场","edit")
 if g.atlas.enabled:
  var navi=g.atlas.n
  var job=navi.trip
  if g.panel=="freight" and not f.reason:
   g.manifest.view.switch(g,1234,99,162,44,"抢修    C" if f.damage.damaged() else "车内巡检  C","inside",f.damage.damaged())
   g.manifest.view.switch(g,643,116,162,42,"乘员调度    U","watch")
   if not f.damage.removed:g.manifest.view.switch(g,818,116,168,42,"尾厢脱钩    X","release")
  g.box(1006,119,215,37,Color(g.INK,.89))
  g.mid(1114,144,g.scenery_fx.location(s),18,g.ICE)
  if s.t or g.live or g.scenery_fx.dock>=g.scenery_fx.LOAD_TIME:
   g.box(44,120,588,36,Color(g.INK,.92))
   g.text(58,145,"%s → %s    /    %s    ·    %s    ·    逆风 %d m/s"%[navi.CITIES[navi.a.city],navi.CITIES[job.dest],navi.TASK[job.job],navi.HAZARD[job.event] if navi.choice<0 else "已处置",s.wind],17,g.GOLD)
  if g.panel=="freight" and navi.watch.log_time>s.t:
   g.box(45,164,473,36,Color(g.INK,.91))
   g.text(59,189,navi.watch.message,18,g.ICE)
 g.box(0,544,1440,266,g.INK)
 var coast=f.stopping()
 var risk=f.ratio>1
 var d=f.left()
 var msg=("先选挡位，再发车    /    在青色区域内停稳" if g.mobile or g.pad_active else "空格发车    /    按 1–4 或拖动挡杆换挡") if not g.live else "白点为列车，三角标为常用制动停车点，青色为目标区"
 if g.live and d<=coast+35:msg="准备制动    /    三角标进入青色区后切至常用制动"
 if g.live and d+3<=coast:msg="切至常用制动    /    预计可停入目标区"
 if g.live and f.notch==2:
  msg="常用制动中    /    预计距进站线还有 %.1f 米停稳"%maxf(d-coast,0) if d>coast else "常用制动中    /    预计停在区内 %.1f 米处"%(coast-d)
 if g.live and d+24<coast:msg="预计越过停车线，立即紧急制动"
 if g.live and f.notch==3:msg="紧急制动中    /    留意车速和车钩负荷"
 if g.live and s.v<.05 and d>0:msg="尚未进站，重新牵引"
 if g.live and s.remaining()<=0 and d>0 and coast<d:msg="电量耗尽，保持滑行，注意停车距离"
 if g.live and d<0 and d+24>=coast:msg="停车区剩余 %.1f m    /    速度降至零后交付"%[24+d]
 if g.live and f.notch<2 and not f.shield and not f.passed and s.v>Fleet.SAFE[m]-.8:msg="落石限速 %.0f m/s    /    切至滑行或常用制动"%Fleet.SAFE[m]
 if risk:msg="%d 号车钩超载    /    切至滑行卸力"%[f.joint+1]
 if not saved:msg="保存失败，成绩暂时仅在内存中"
 if g.atlas.enabled and not f.reason and f.damage.damaged() and not risk and d>coast+35:
  if f.damage.alert_ticks:msg=f.damage.alert+"    /    进入抢修"
  else:msg="故障 %d 处    /    明火 %d 处    ·    最高温度 %.0f°C    ·    进入抢修"%[f.damage.state.size()-f.damage.state.count(0),f.damage.state.count(2),f.damage.temp.max()]
 var step_hint=g.Practice.cue(g)
 if step_hint:msg=step_hint[1]
 console.frame(g,msg,g.RED if risk or coast>d+24 else g.GOLD)
 console.controls(g,f)
 if not f.reason:return
 g.hits.clear()
 g.box(0,0,1440,810,Color(g.INK,.75))
 g.box(248,197,944,410,g.INK)
 g.draw_rect(Rect2(252,201,936,402),EDGE,false,2)
 g.mid(720,264,f.reason,29,g.ICE if f.success else g.RED)
 g.mid(720,325,"用时 %.1f 秒    ·    余电 %.1f kWh    ·    车钩峰值 %.0f%%"%[s.t*.05,s.remaining(),100*f.peak],20)
 g.mid(720,375,"停车偏差 %+.1f m    ·    本次 %d 分    ·    本线最佳 %d 分"%[-d-12,f.score,personal] if f.success else "本次未交付    /    重新编组或再试一次",21,g.GOLD)
 g.mid(720,429,hint if hint else (f.code() if saved else "记录未写入磁盘"),19,g.PALE)
 g.pad(308,488,252,59,"复制编组码","copy")
 g.pad(595,488,252,59,"退出练习" if g.saved_yard!=null else "回编组场","edit")
 g.pad(882,488,252,59,"再试一次   R","restart",true)

func consist(g,scale,travel):
 var n=f.cars.size()+1
 var shake=motion.offset if g.motion and duel!=null else Vector2.ZERO
 var damage=f.damage
 if damage.removed and g.motion:
  # Air line separation applies the detached cars' emergency brakes.
  var t=(f.train.t-damage.cut_tick)*.05
  var braking=minf(t,damage.cut_speed/1.4)
  var rolled=damage.cut_speed*braking-.7*braking*braking
  var gap=maxf(0,travel-damage.cut_x-rolled)*24*scale
  for i in range(damage.removed.size()):
   var x=1390-(317+(n+damage.removed.size()-1-i)*350)*scale-gap
   if x< -320:continue
   var k=damage.removed[i][0]
   g.draw_set_transform(Vector2(x,495-495*scale),0,Vector2.ONE*scale)
   g.wheels(0,damage.cut_x+rolled)
   g.draw_texture_rect_region(g.CARS,Rect2(0,296,317,154),g.ATLAS[[0,1,2,0,2][k]],Color("b59886"))
   if damage.loose[i]:Service.scorch(g,156,361,damage.loose[i],f.train.t*.05)
   g.draw_set_transform(Vector2.ZERO)
 for i in range(n):
  var x=1390-317*scale-(n-1-i)*350*scale
  if i<n-1:motion.coupling(g,i,x,scale,f)
  vehicle(g,i,Vector2(x,495)+shake,scale,travel,true)
  g.draw_set_transform(shake)
