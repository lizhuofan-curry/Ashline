extends "res://src/ui/signals.gd"

# Read the same sampled loads as the simulator, including the final partial
# tick when the batteries run out. Never command a device from the HUD.
static func loads(f):
 return [maxf(0,f[1]-f[5]-f[11]),f[5],f[11]]

static func guidance(g,f,seconds):
 var s=g.s
 var needed=s.route[7]-s.plates()
 if s.reason:return [s.reason+"    /    "+g.Sim.MEDALS[s.medal()],PAPER]
 if s.tripped>=0:return ["接头 %d 跳闸，先检查电路"%(s.tripped+1),g.RED]
 var fault=s.hazard()
 if fault>=0:
  return ["接头 %d 超载，%.1f 秒内关闭耗电设备"%[fault+1,(g.Sim.TRIP_STEPS-s.overload[fault])/20.],g.RED]
 if s.incident:
  var d=s.incident
  if d.isolation:return ["牵引隔离中    /    %.1f 秒后恢复"%(d.isolation/20.),MINT]
  if d.burning:return ["机舱着火，隔离牵引并保持 4 秒",g.RED]
  if s.m==0 and d.warning(s) and not d.bypass and s.v>d.speed_limit(s.mass())*.85:
   return ["桥面限速 %.1f km/h，开启限速器"%(d.speed_limit(s.mass())*3.6) if not d.governor else "限速器已接通，留意入桥速度",GOLD]
 if not s.on_grid():return ["电量耗尽，列车靠惯性滑行",GOLD]
 if s.temp>=85:
  if not s.present(2):return ["水泵已脱离，关炉滑行降温",g.RED]
  if f[2]<0:return ["降温中    %+.1f °C/s"%f[2],MINT]
  return ["温度过高，先关炉减载" if s.pump else "温度 %.1f °C，开启水泵降温"%s.temp,g.RED]
 if needed>0 and not s.present(1):return ["熔炉已脱离，请从菜单重试本段",g.RED]
 if s.m==1 and s.x<344 and s.plates()<6:
  return ["距验货 %d m，%s"%[ceili(344-s.x),"保持制板至 6 块" if s.heat else "尽早开炉，备齐 6 块"],GOLD]
 if s.remaining()<2. and s.x<s.route[5]:return ["仅剩 %.1f kWh，关停多余设备"%s.remaining(),GOLD]
 if not g.live:
  if s.t:return ["已暂停，可调整设备后继续",PAPER]
  if not s.drive:return ["牵引已关，发车后将滑行",GOLD]
  return ["交付 %d 块钢板    /    %s"%[s.route[7],"发车后留意温度" if s.heat else ("先开泵，再发车" if s.m==2 and not s.pump else "发车后先提速")],GOLD]
 if not s.drive and s.v<3:return ["车速过低，重新开启牵引",GOLD]
 if needed>0:
  var work_left=s.route[7]*600.-s.work
  var duration=work_left/(s.furnace_kw()*.68)
  if seconds<duration:return ["制板时间不足，重试时提早开炉",g.RED]
  if s.heat:return ["还差 %d 块    /    约 %.1f 秒制完"%[needed,duration],MINT]
  if s.m==0 and s.t<160 and not s.work:return ["牵引提速中，准备开炉",PAPER]
  return ["开启熔炉    /    还差 %d 块钢板"%needed,GOLD]
 if s.heat and g.story.active and g.story.step()<2:
  if needed<=-2:return ["沈桐的备用钢板已备齐，可以关炉",MINT]
  return ["已达标，可关炉    /    再制 %d 块获沈桐信任"%(2+needed),MINT]
 if s.heat:return ["钢板已备齐，关炉可为牵引腾出电力",MINT]
 if not s.drive:return ["钢板已备齐，开启牵引驶向终点",MINT]
 return ["钢板已备齐，保持牵引驶向终点",MINT]

static func render(g,f,seconds):
 var s=g.s
 var notice=guidance(g,f,seconds)
 if not g.clean or notice[1]==g.RED:
  cut(g,421,134,580,62,Color(DARK,.91),11)
  g.mid(711,174,notice[0],23,notice[1])
 if g.photo.available(g) and maxf(g.photo.cab,g.photo.target)>1.001:
  button(g,1206,127,193,72,"回到全景","wide",false,"",23)
 var power=loads(f)
 for i in range(4):
  var car=s.order[i]
  var cx=196+350*i
  var rect=g.photo.project(Rect2(cx-160+g.car_shift(i),287,320,209))
  if i==0 and s.lost:
   if not g.clean:caption(g,cx,g.Sim.CAR[car]+"已脱离")
   continue
  var id=[3,1,2,0][car]
  var hover=not g.mobile and g.mouse_focus and g.panel=="" and rect.has_point(g.get_local_mouse_position())
  if rect.has_area() and (car!=0 or (i==0 and not g.on_run and not g.story.active)):
   g.hits.append([rect,str(id),g.panel])
  if hover or (g.mobile and g.phone.detail==str(id) and g.panel==""):
   if rect.has_area():g.draw_rect(rect,Color(GOLD,.75),false,3)
   var desc=[g.Sim.GEAR[s.gear[0]],"每块用时 %.2f 秒"%(600.0/(s.furnace_kw()*.68)),"冷却液 105°C 停机","关闭牵引，靠惯性滑行"][car]
   if g.story.active and car==0:desc=g.story.current()[0]+"    /    不可脱钩"
   if g.on_run and car==0:desc="生活舱   /   已改建 %d 处"%g.camp.a.rooms.size()
   if car==3:desc="牵引  %.0f kW    /    %+.2f m/s²"%[power[0],f[3]]
   if car==2:desc="冷却液  %.1f°C    /    105°C 停机"%s.temp
   if car==1:desc="制板  %.2f 秒/块    /    %.0f kW"%[600./(s.furnace_kw()*.68),power[1]]
   var tip=clampf(rect.get_center().x if rect.has_area() else cx,201.,1239.)
   cut(g,tip-182,241,364,44,DARK,8,SLATE)
   g.mid(tip,270,desc,20,GOLD)
  if g.clean and not hover:continue
  if car==0:
   if g.story.active:caption(g,cx,"任务载荷  %.2f t"%(s.habitat_kg/1000.))
   elif g.on_run:caption(g,cx,"生活舱    %d 人"%g.camp.living())
   elif not s.lost:
    var name_="尾厢脱钩" if i==0 else "脱钩 · "+g.Sim.CAR[s.order[0]]
    button(g,cx-114,523,228,72,name_,"3",false,"",22)
   else:caption(g,cx,"补给厢")
   continue
  var switched=[s.drive,s.heat,s.pump][id]
  var active=switched and s.supply(car)
  var status="%.0f kW"%power[id] if active else ["滑行","待机","待机"][id]
  if not s.on_grid():status="无电"
  elif i<=s.tripped:status="待送电" if switched else "断开"
  elif car==3 and s.incident and s.incident.traction_cut(s,s.mass()):
   status="隔离中" if s.incident.isolation else "自动限速"
   active=false
  switch(g,cx,id,switched,active,status)

static func caption(g,cx,label):
 cut(g,cx-112,535,224,49,Color(DARK,.82))
 g.mid(cx,568,label,22,DIM)

static func switch(g,cx,id,switched,active,status):
 var x=cx-139
 var y=516
 var over=hit(g,x,y,278,88,str(id))
 var tint=[MINT,GOLD,Color("81d6ff")][id]
 var color=tint if active else DIM
 var label=["停牵引","关炉","关泵"][id] if switched else ["开牵引","开炉","开泵"][id]
 cut(g,x-3,y-2,284,94,DARK,12)
 cut(g,x,y,278,88,Color("233847") if over else Color("112330"),10,GOLD if over else (color if active else SLATE))
 cut(g,x+9,y+10,64,68,color if active else SLATE,8)
 g.box(x+14,y+13,54,3,PAPER if active else Color("557080"))
 icon(g,x+41,y+43,["train","fire","snow"][id],DARK if active else PAPER,1.36)
 g.text(x+91,y+39,label,26,PAPER)
 g.text(x+91,y+70,status,20,color)
 if g.pad_active:key(g,x+237,y+28,["X","Y","RB"][id])
 elif not g.mobile:key(g,x+237,y+28,str(id+1))
 g.box(x+218,y+55,40,14,DARK)
 var sliding=g.mobile and g.phone.slide!=0 and g.phone.pending and g.phone.pending[1]==str(id)
 var right=g.phone.slide>0 if sliding else switched
 g.box(x+(238 if right else 220),y+52,18,20,GOLD if sliding else (color if switched else Color("617784")))
