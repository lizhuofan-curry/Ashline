extends RefCounted
const Stock=preload("res://src/train/rolling_stock.gd")
const SIZE=668.0
const DARK=Color("111e27")
const RAIL=Color("586872")
const TASKS=["回收捆扎件","动力巡检","接通备用电芯","装甲巡检","制动巡检","校准行车钟"]
const NOTES=["到站额外获得 1 零件","分布动力由车头自动控制","本段电量上限增加 1 kWh","装甲自动拦截落石","制动力已计入停车预测","本段交付时限增加 3 秒"]
const Service=preload("res://src/world/service.gd")
var emergency=false
var slow=true
var fixing=-1
var work_left=0
var job_state=0
var disassemble=false
var at=0.0
var move=0
var destination=-1.0
var gait=0.0
var facing=-1
var used=-1
var task=-1
var activity=0.0
var label=""
func reset(f):
 at=f.cars.size()*SIZE+140
 stop()
 gait=0
 facing=-1
 used=-1
 task=-1
 activity=0
 label=""
func stop():
 fixing=-1
 work_left=0
 disassemble=false
 move=0
 destination=-1
func room(f):
 return clampi(roundi(at/SIZE),0,f.cars.size())
func kind(f):
 var i=room(f)
 return f.cars[i][0] if i<f.cars.size() else 5
func relocate(f,n):
 stop()
 at=f.cars.size()*SIZE
 if used>=0:
  used-=n
  if used<0:used=99
 label=""
func spares(g):
 var n=g.atlas.n
 var reserved=1 if n.trip.event==2 and n.choice in [-1,0] and n.a.parts>0 else 0
 return n.a.parts+g.freight.f.damage.spare_delta-reserved
func progress(g):
 if fixing<0:return
 var f=g.freight.f
 var d=f.damage
 if d.state[fixing]!=job_state:
  label="温度失控，抢修中断。请先灭火"
  stop()
  g.sound(4)
  return
 work_left-=1
 if work_left>0:return
 if d.repair(f,fixing,spares(g)):
  label=d.alert
  g.sound(1)
 else:label="零件不足"
 stop()
func service(g):
 var f=g.freight.f
 var d=f.damage
 var i=room(f)
 if absf(at-i*SIZE)>86:label="靠近检修点再操作"
 elif d.state[i]==0:label="这节车厢无需修理"
 elif d.state[i]>=3:label="拆件后只能到站恢复"
 elif d.state[i]==1 and spares(g)<1:label="零件不足，可拆解其他完好设备"
 elif not g.live:label="先恢复行车，再开始检修"
 else:
  stop()
  fixing=i
  job_state=d.state[i]
  work_left=30 if d.state[i]==2 else 40
  label="正在灭火" if d.state[i]==2 else "正在抢修"
  g.machinery.fx(1,g.gain())
func open(g):
 g.manifest.view.enter(g)
 stop()
 emergency=g.freight.f.damage.damaged()
 slow=true
 label=""
 if not emergency:g.live=false
 g.panel="net_inside"
 g.queue_redraw()
func travel(g,delta):
 var f=g.freight.f
 var goal=destination if destination>=0 else at+move*SIZE
 var prev=at
 at=clampf(move_toward(at,goal,delta*412),-208,f.cars.size()*SIZE+208)
 if at==destination:destination=-1
 if prev!=at:
  fixing=-1
  disassemble=false
  facing=signi(roundi((at-prev)*1000))
  gait+=absf(at-prev)*.0043
  label=""
  g.queue_redraw()
 if activity>0:
  activity=maxf(0,activity-delta)
  g.queue_redraw()
func operate(g):
 var f=g.freight.f
 var k=kind(f)
 if used>=0:label="本段工具已用完"
 elif absf(at-room(f)*SIZE)>86:label="靠近黄色检修点后再操作"
 elif k not in [0,2,5]:label="这里无需手动检修"
 else:
  used=room(f)
  task=k
  if k==2:
   f.damage.reserve+=1.0
   f.capacity+=1.0
   f.train.route[8]=f.capacity
  elif k==5:f.bonus_seconds+=3
  else:g.atlas.n.trip.salvage=1
  stop()
  activity=.68
  label=NOTES[k]
  g.sound(1)
 g.queue_redraw()
func act(g,id):
 if id=="watch":g.manifest.open(g)
 elif id=="leave":
  g.manifest.view.leave(g)
  stop()
  g.panel="freight"
  g.live=false
 elif emergency and id=="slow":slow=not slow
 elif emergency and id=="resume":g.live=not g.live
 elif emergency and id=="scrap":
  var f=g.freight.f
  var i=room(f)
  if absf(at-i*SIZE)>86 or f.kind(i) in [0,5] or f.damage.state[i]!=0:label="请靠近完好的辅助设备"
  elif not disassemble:
   stop()
   disassemble=true
   label="再次选择停用以确认。到站需 2 零件恢复"
  elif f.damage.strip(f,i):
   stop()
   label=f.damage.alert
   g.sound(4)
 elif id=="operate":
  if emergency:service(g)
  else:operate(g)
 elif id.begins_with("walk"):
  stop()
  destination=int(id.right(1))*SIZE
 g.queue_redraw()
func input(g,e):
 if not (e is InputEventKey) or e.echo:return
 if e.keycode in [KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT]:
  var dir=-1 if e.keycode in [KEY_A,KEY_LEFT] else 1
  if e.pressed:
   destination=-1
   move=dir
  elif dir==move:move=0
 elif e.pressed:
  if e.keycode in [KEY_PLUS,KEY_EQUAL,KEY_MINUS,KEY_0]:
   if e.keycode==KEY_0:g.manifest.view.target=1.
   g.manifest.view.adjust(g,1. if e.keycode==KEY_0 else (.9 if e.keycode==KEY_MINUS else 1.11))
  elif e.keycode==KEY_U:act(g,"watch")
  elif e.keycode in [KEY_C,KEY_ESCAPE]:act(g,"leave")
  elif e.keycode==KEY_SPACE:act(g,"resume")
  elif e.keycode==KEY_T:act(g,"slow")
  elif e.keycode==KEY_F:act(g,"scrap")
  elif e.keycode in [KEY_E,KEY_ENTER]:act(g,"operate")
func render(g):
 var f=g.freight.f
 var s=f.train
 var slot=room(f)
 var k=kind(f)
 g.draw_texture_rect(g.SCENERY[f.map],Rect2(-s.x*.13,-75,1640,820),false,Color(.68,.74,.82))
 g.box(0,0,1440,810,Color(.05,.12,.18,.24))
 g.box(0,0,1440,131,g.INK)
 var d=f.damage
 var mode="暂停" if not g.live else ("¼ 速" if slow else "常速")
 g.text(46,44,"战 地 抢 修    /    "+mode if emergency else "车 内 巡 检    /    行 车 暂 停",17,g.GOLD)
 g.text(45,98,"工程师    ·    "+f.KIND[k],29,Color.WHITE)
 if emergency:
  g.text(402,46,"车速 %.1f m/s   ·   距站 %.0f m   ·   余时 %.1f s   ·   零件 %d"%[s.v,f.left(),f.time_left(),spares(g)],18,g.ICE)
  g.manifest.view.switch(g,432,68,230,42,"空格    "+("暂停" if g.live else "恢复行车"),"resume")
  g.manifest.view.switch(g,681,68,254,42,"T    "+("切换常速" if slow else "战术慢速"),"slow",slow)
 else:
  g.text(432,52,"从左至右为实际编组。点击下方车厢即可走到检修点。",18,g.PALE)
  g.text(432,93,"剩余 %.1f 秒    /    %.1f kWh    /    工具 %d 次"%[f.time_left(),s.remaining(),int(used<0)],20,g.ICE)
 g.manifest.view.switch(g,966,38,169,54,"乘员调度    U","watch")
 g.manifest.view.switch(g,1154,38,239,54,"返回驾驶台    C","leave")
 g.manifest.view.layer(g)
 g.box(0,529,1440,27,Color("071018f0"))
 g.text(48,549,("视野    /    %d%%" if g.pad_active else "双指缩放    /    %d%%" if g.mobile else "滚轮 或 + / −    缩放    ·    0 复位    /    %d%%")%roundi(100*g.manifest.view.target),16,g.PALE)
 g.text(1030,549,"选择下方车厢前往" if g.mobile or g.pad_active else "A / D 移动    ·    点击下方车厢前往",16,g.PALE)
 g.box(0,556,1440,254,g.INK)
 if emergency:
  var v=d.state[slot]
  var action=["完好",d.TASK[k],"扑灭明火","到站恢复","缺失"][v]
  g.text(46,606,action+"    /    %.0f°C"%d.temp[slot],23,g.RED if v else g.ICE)
  var info=d.EFFECT[k] if v in [1,2] else "点击下方车厢前往检修点"
  if v==2:info="火势会沿车厢蔓延    /    先灭火再修理"
  if not g.live:info="点上方恢复行车，开始抢修" if g.mobile or g.pad_active else "按空格恢复行车后可开始抢修"
  if v==3:info="该设备已停用，需到站整备"
  g.text(46,648,label if label else info,18,g.PALE)
  g.text(650,610,"剩余 %.1f kWh   ·   漏电 %.0f kW"%[s.remaining(),d.leak],18,g.GOLD)
  g.text(650,647,"移动或返回驾驶台会中断抢修",17,g.PALE)
  if fixing>=0:
   g.box(48,668,1344,6,Service.STEEL)
   g.box(48,668,1344*(1-work_left/(30.0 if v==2 else 40.0)),6,g.GOLD)
   g.mid(1210,622,"操作中    %.2f s"%(work_left*.05),21,g.GOLD)
  elif v in [1,2]:g.manifest.view.switch(g,1040,581,353,65,"E    灭火    /    免费" if v==2 else "E    修理    /    1 零件","operate",absf(at-slot*SIZE)<=86)
  elif not v and k not in [0,5]:g.manifest.view.switch(g,1040,581,353,65,"F    确认拆件" if disassemble else "F    拆件    /    +1 零件","scrap",disassemble)
 else:
  g.text(47,611,TASKS[k],25,g.GOLD)
  g.text(47,651,label if label else NOTES[k],19,g.ICE)
  g.text(605,624,"选择车厢前往    ·    每段限选一项" if g.mobile or g.pad_active else "A / D 或 ← → 行走    ·    每段限选一项",18,g.PALE)
  g.manifest.view.switch(g,1120,584,273,62,"使用工具     E","operate",used<0 and absf(at-slot*SIZE)<=86 and k in [0,2,5])
 var w=1346.0/(f.cars.size()+1)
 for j in range(f.cars.size()+1):
  var type=f.cars[j][0] if j<f.cars.size() else 5
  if emergency:
   g.manifest.view.switch(g,47+j*w,704,w-9,56,"%02d %s %s"%[j+1,f.KIND[type],d.STATE[d.state[j]] if d.state[j] else ""],"walk"+str(j),j==slot)
   continue
  g.manifest.view.switch(g,47+j*w,704,w-9,56,"%02d   %s"%[j+1,f.KIND[type]]+("  ✓" if j==used else ("  ◆" if type in [0,2,5] else "")),"walk"+str(j),j==slot)
