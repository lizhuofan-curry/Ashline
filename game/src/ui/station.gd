extends RefCounted
const C=preload("res://src/world/survival.gd")
const DARK=Color("091722")
const BLUE=Color("132735")
const EDGE=Color("334958")
const SOFT=Color("a3bdc9")
const ENDINGS={
 "北境灯塔":"港口亮起三盏信号灯。被你们救下的人，已在码头等着接班。",
 "归港之夜":"列车驶入港区，值班员收下运单。今夜，所有人都能睡个好觉。",
 "空着的座位":"鸣笛声越过堤岸。你们抵达了晨星港，有人的名字却只留在手记里。",
 "无人应答":"无线电里只剩风声。再也没人拉响下一班车的汽笛。",
 "最后的炉火":"没有燃料，也没有零件可换。你们把最后一盏灯留在了站台。"}
static func render(g):
 var c=g.camp
 var a=c.a
 var start=g.panel=="camp_new"
 var m=0 if start else C.ROUTE[mini(5,a.step)]
 g.draw_texture_rect(g.SCENERY[m],Rect2(0,0,1440,810),false)
 g.box(0,0,1440,810,Color(DARK,.79))
 g.box(37,26,1366,758,DARK)
 g.draw_rect(Rect2(41,30,1358,750),EDGE,false,1)
 g.box(75,60,6,35,g.GOLD)
 g.text(98,90,"北境远征",31)
 var winter=g.winter if start else a.winter
 g.text(272,87,("严冬" if winter else "标准")+"    /    第 %02d 号"%(g.camp_id if start else a.id),17,g.GOLD)
 if start:
  briefing(g)
 elif g.panel=="camp":
  ledger(g)
 elif g.panel=="camp_event":
  event(g)
 elif g.panel=="camp_end":
  summary(g)
 else:confirm(g)
 if g.camp_dirty:
  g.hits.clear()
  g.box(0,0,1440,810,Color(DARK,.92))
  g.mid(720,369,g.camp_error,23,g.RED)
  g.pad(412,433,280,46,"放弃本段，恢复上次存档","camp_revert")
  g.pad(730,433,280,46,"重试保存","camp_save",true)
 elif g.camp_error:g.text(90,769,g.camp_error,16,g.RED)
static func head(g):
 var c=g.camp
 var a=c.a
 var values=["在车 %d / %d"%( [c.living(),c.beds()] ),"口粮 %d"%a.food,"燃料 %d"%a.fuel,"零件 %d"%a.parts,"援助 %d"%a.help]
 for i in range(5):
  var x=573+i*132
  g.box(x,54,118,44,BLUE)
  g.mid(x+59,83,values[i],18,g.ICE if i!=2 or a.fuel>=2+int(a.winter) else g.RED)
 g.pad(1247,54,116,44,"主菜单","camp_home")
static func road(g,step):
 g.line(121,150,1315,150,EDGE,3)
 for i in range(7):
  var x=121+i*199
  var col=g.GOLD if i==step else (g.ICE if i<step else SOFT)
  if i<6:
   if i<step:g.line(x,150,x+199,150,g.ICE,3)
   g.mid(x+100,139,C.Sim.ROUTES[C.ROUTE[i]][0]+("  !" if i>=3 else ""),15,SOFT if i<3 else g.RED)
  g.draw_circle(Vector2(x,150),9,col)
  g.draw_circle(Vector2(x,150),4,DARK)
  g.mid(x,186,C.STOPS[i],17,col)
static func briefing(g):
 g.pad(926,57,283,43,"切换难度   /   "+("严冬" if g.winter else "标准"),"camp_mode",g.winter)
 g.pad(1239,57,119,43,"返回","camp_back")
 road(g,0)
 for i in range(3):
  var x=79+i*432
  g.draw_texture_rect_region(g.SCENERY[i],Rect2(x,222,413,180),Rect2(0,105,1774,772))
  g.box(x,351,413,51,Color(DARK,.87))
  g.text(x+18,384,["招募    /    五个席位","改建    /    两个舱位","抉择    /    五次遭遇"][i],21,g.GOLD)
  g.text(x+3,439,["每人每段吃 1 份，缺粮全员受伤。","改建会增加车重，重车过桥要更慢。","最后三段有险情。救援会改变结局。"][i],18)
 g.line(80,477,1356,477,EDGE)
 g.text(83,530,"严冬  /  每段 3 燃料、16 点损耗，无保底零件。" if g.winter else "标准  /  每段 2 燃料、10 点损耗，保底 1 零件。",24,g.GOLD)
 g.text(83,579,"每多交 2 块钢板可再得 1 零件，最多 2 件。停站自动保存，驾驶失败可重试。",19,SOFT)
 g.text(83,619,"健康降至 0 的成员在本趟永久离队。至少 3 人生还、援助 3 次可点亮灯塔。",19,SOFT)
 g.pad(82,679,58,49,"◀","camp_prev")
 g.mid(228,711,"路线  %02d / 12"%g.camp_id,18,g.GOLD)
 g.pad(318,679,58,49,"▶","camp_next")
 var have=not g.camp.a.is_empty()
 g.text(422,710,"确认后覆盖原远征，单局和联运保留。" if have else "编号决定遭遇顺序和灾难参数。",18,g.RED if have else SOFT)
 g.pad(1040,675,318,56,"覆盖并新建远征" if have else "前往北港营地","camp_begin",true)
 if not have and g.camp.message and not g.camp_error:g.text(82,758,g.camp.message,16,g.RED)
static func button(g,x,y,w,title,op,active=false):
 if g.camp.available(op):g.pad(x,y,w,38,title,"camp_buy_"+op,active)
 else:
  g.box(x,y,w,38,Color("10202c"))
  g.mid(x+w*.5,y+25,title,16,Color("728c9b"))
static func ledger(g):
 var c=g.camp
 var a=c.a
 var s=c.train()
 head(g)
 road(g,a.step)
 g.box(75,208,627,412,BLUE)
 g.box(718,208,647,412,BLUE)
 g.text(94,245,"随车人员",23,g.GOLD)
 g.text(328,242,"招募 2 零件    /    健康归零永久离队",17,SOFT)
 for i in range(5):
  var y=267+i*68
  var hp=a.hp[i]
  var color=g.ICE if hp>35 else g.RED
  g.line(94,y-6,681,y-6,EDGE)
  g.box(95,y+5,45,44,DARK)
  g.mid(117,y+36,C.NAMES[i][0],25,color if hp>=0 else SOFT)
  g.text(157,y+24,C.NAMES[i]+"  ·  "+C.JOBS[i],19)
  g.text(157,y+49,C.SKILLS[i],16,SOFT)
  if hp==-1:button(g,497,y+9,179,"招募","hire"+str(i))
  elif hp==0:g.mid(586,y+36,"已离世",18,g.RED)
  else:
   g.text(501,y+25,"健康    %d / 100"%hp,16,color)
   g.box(502,y+37,168,6,DARK)
   g.box(502,y+37,168*hp*.01,6,color)
 g.text(739,245,"生活舱  %d / 2"%a.rooms.size(),23,g.GOLD)
 g.text(964,242,"改建 3 零件    /    拆除回收 1 件",17,SOFT)
 for i in range(4):
  var x=738+(i%2)*309
  var y=265+(i>>1)*94
  var installed=i in a.rooms
  g.box(x,y,297,83,DARK)
  if installed:g.draw_rect(Rect2(x,y,297,83),g.ICE,false,1)
  g.text(x+12,y+31,C.ROOMS[i]+"   +%d t"%C.TONS[i],18,g.ICE if installed else Color.WHITE)
  g.text(x+12,y+66,C.INFO[i],16,SOFT)
  button(g,x+184,y+8,101,"拆除" if installed else "改建","room"+str(i))
 g.text(740,486,"补给站",20,g.GOLD)
 g.text(839,485,"兑换与治疗每次消耗 1 零件",16,SOFT)
 button(g,740,503,186,"口粮 +3","food")
 button(g,941,503,186,"燃料 +2","fuel")
 button(g,1142,503,200,"全员治疗 +30","heal")
 button(g,740,559,312,"取消增供" if a.boost else "增供 2 kWh    /    燃料 −1","boost",a.boost)
 g.pad(1070,559,272,38,"重新选择远征","camp_reset")
 var risk="   ·   "+C.Sim.Incident.NAMES[s.m] if s.incident else ""
 g.text(79,654,"下一段  %s   /   %d 秒   ·   %d 块   ·   %.0f 吨   ·   %.1f kWh"%[s.route[0],s.route[6],s.route[7],s.mass()/1000,s.capacity()]+risk,19,g.ICE)
 g.text(79,689,"预计全员健康 %+d    ·    口粮 %+d    ·    燃料 −%d    ·    峰温达到 95°C 再扣 8 健康"%[-c.damage(),(3 if 1 in a.rooms else 0)-c.living(),c.fuel_cost()],17,g.RED if c.shortage() else SOFT)
 g.text(79,735,c.message if c.message else a.report,17,g.GOLD)
 if s.m==0 and s.incident:g.text(1065,647,"入桥限速 %.1f km/h"%(floorf(s.incident.speed_limit(s.mass())*36)/10.0),17,g.RED)
 if c.can_leave():g.pad(1052,663,305,62,"进入驾驶台     /    第 %d 段"%(a.step+1),"camp_depart",true)
 else:g.mid(1205,701,"先拆舱回收零件，再换燃料" if a.parts<c.reserve() else "燃料不足，请先兑换",18,g.RED)
static func event(g):
 var c=g.camp
 var a=c.a
 var idx=a.events[a.step-1]
 head(g)
 var m=C.ROUTE[a.step-1]
 g.draw_texture_rect_region(g.SCENERY[m],Rect2(77,135,1284,212),Rect2(0,255,1774,293))
 g.box(77,254,1284,93,Color(DARK,.84))
 g.text(103,291,"%s   /   第 %d 次停靠"%[C.STOPS[a.step],a.step],18,g.GOLD)
 g.text(103,329,C.EVENTS[idx],28)
 g.text(82,392,a.report,19,g.ICE)
 g.text(82,442,C.FLAVOR[idx],21)
 g.text(82,485,"选择后立即存档。资源和伤亡会带入下一段。",17,SOFT)
 var choices=c.choices()
 for i in range(choices.size()):
  var opt=choices[i]
  var y=521+i*74
  var changes=[]
  for k in range(1,6):
   if opt[k]:changes.append(["","口粮","燃料","零件","全员健康","援助"][k]+" %+d"%opt[k])
  if c.allowed(opt):g.pad(82,y,343,49,opt[0],"camp_choice_"+str(i))
  else:g.mid(253,y+33,opt[0]+"  /  物资不足",18,SOFT)
  g.text(465,y+32,"      ".join(changes) if changes else "保留当前物资",19,g.RED if opt[4]<0 else g.ICE)
  if c.allowed(opt):g.text(921,y+32,c.warning(opt),17,g.RED)
static func confirm(g):
 var warn=g.panel=="camp_warn"
 var fail=g.panel=="camp_fail"
 var c=g.camp
 g.text(102,240,("本段未完成   /   "+g.s.reason) if fail else ("出发前预警" if warn else "返回营地？"),34,g.GOLD)
 var hint="放弃本段行驶进度，返回上一次停靠的营地。"
 if warn:hint="预计全员健康 %+d。峰温达到 95°C 时额外扣 8，归零成员将永久离队。"%(-c.damage())
 if fail:hint="本段物资和健康尚未结算。可直接重试，或回营地调整改建与补给。"
 g.text(103,321,hint,21)
 if warn:g.text(103,385,"口粮缺口 %d 份    /    可补给、治疗或调整生活舱。"%c.shortage(),18,g.RED)
 if fail:
  var hint2={"钢板不足":"提前开炉，冲线前备齐订单。","坡口验货未通过":"驶到 344 米前先备齐 6 块钢板。","风暴追上列车":"试试减重，或招募司机增加 4 秒时限。","失电停车":"回营地增供电量，或提早关闭设备。","冷却回路过热":"预先开泵，必要时暂停制板。"}
  g.text(103,385,hint2.get(g.s.reason,C.Sim.Incident.HINTS[g.s.m]),18,SOFT)
 g.pad(101,514,269,54,"重试本段" if fail else ("确认出发" if warn else "继续行驶"),"retry" if fail else ("camp_confirm" if warn else "camp_resume"),true)
 g.pad(404,514,270,54,"返回营地","camp_stop")
 g.pad(707,514,270,54,"主菜单","camp_home")
static func summary(g):
 var c=g.camp
 var a=c.a
 head(g)
 g.text(85,182,a.end,37,g.GOLD)
 g.text(86,235,ENDINGS.get(a.end,"远征结束。"),20)
 g.line(84,268,1354,268,EDGE)
 for i in range(a.journal.size()):
  g.text(85,318+48*i,"%02d    %s"%[i+1,a.journal[i]],17,SOFT)
 g.text(86,627,"交付 %d / 6 段   ·   生还 %d 人   ·   援助 %d 次"%[a.step,c.living(),a.help],22,g.ICE)
 g.text(87,719,c.message if c.message=="远征手记已复制" else "手记已存档",16,g.GOLD)
 g.pad(739,681,271,55,"复制远征手记","camp_copy")
 g.pad(1043,681,306,55,"新的远征","camp_reset",true)

# Lit equipment bays inside the living car. Each bay gets a dedicated silhouette.
static func modules(g,x):
 for i in range(g.camp.a.rooms.size()):
  var r=g.camp.a.rooms[i]
  var left=x+25+i*135
  var color=[Color("8fe6eb"),Color("b0e594"),Color("ffd190"),Color("ffa377")][r]
  g.box(left,326,126,99,Color("0a151c",.96))
  g.draw_rect(Rect2(left+2,328,122,95),EDGE,false,2)
  g.box(left+9,333,108,3,color)
  g.halo(left+63,363,43,color)
  for j in range(3):
   var cx=left+21+29*j
   match r:
    0:
     g.box(cx,381,25,5,SOFT)
     g.box(cx+3,374,17,6,color)
    1:
     g.box(cx,379,25,8,METAL_BAY)
     g.line(cx+12,379,cx+12,350+4*j,color,2)
     g.line(cx+12,368,cx+3,358,color,5)
     g.line(cx+12,362,cx+21,353,color,5)
    2:
     g.box(left+21,347+j*16,82,7,color)
     g.box(left+21,343+j*16,16,4,SOFT)
    3:
     g.box(cx,350,23,35,METAL_BAY)
     g.draw_rect(Rect2(cx,350,23,35),color,false,1)
     g.line(cx+4,378,cx+19,357,color,3)
  if r==0:
   g.box(left+59,343,8,27,color)
   g.box(left+50,352,26,8,color)
  if r==2:
   for end in [18,103]:g.box(left+end,343,4,46,SOFT)
  g.mid(left+63,414,C.ROOMS[r],15,color)
const METAL_BAY=Color("41505c")
