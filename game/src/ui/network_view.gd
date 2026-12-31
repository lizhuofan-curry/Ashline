extends RefCounted
const Service=preload("res://src/world/service.gd")
const EDGE=Color("385460")
const STEEL=Color("122633")
const DIM=Color("a3bac1")
const WHITE=Color("f4f2e7")
static func pane(g,x,y,w,h):
 g.box(x,y,w,h,Color("091721",.96))
 g.draw_rect(Rect2(x,y,w,h),EDGE,false,1.5)
static func frame(g,n):
 var a=n.a
 if g.panel!="net_map":g.box(0,0,1440,810,g.INK)
 g.text(44,39,"北 境 铁 路   /   开 放 路 网     %02d"%a.id,16,g.GOLD)
 g.text(42,87,n.CITIES[a.city],35,WHITE)
 g.text(222,82,"剩余 %d 天   ·   已访 %d / 5 站   ·   援助 %d 次"%[n.DAYS-a.step,a.seen.size(),a.help],18,g.ICE)
 for j in range(5):
  var x=685+j*121
  g.text(x,42,["铁路币","口粮","燃料","零件","乘员"][j],16,DIM)
  g.text(x,81,str([a.cash,a.food,a.fuel,a.parts,n.living()][j]),28,g.GOLD if not j else WHITE)
 g.pad(1290,34,106,46,"主菜单" if g.panel in ["net_end","net_map"] else "返回","back")
 g.line(43,108,1397,108,EDGE,2)
static func icon(g,point,col,city):
 var x=point.x
 var y=point.y
 g.draw_circle(point,25,g.INK)
 g.draw_arc(point,24,0,TAU,36,col,2,true)
 for k in range(3):
  var h=9+(city*4+k*8)%13
  g.box(x-13+9*k,y+9-h,8,h,col)
  for j in range(1,floori(h/5)+1):g.box(x-11+9*k,y+10-j*5,3,2,g.INK)
 g.box(x-15,y+10,30,2,col)
static func railway(g,a,b,c,cut,lit):
 var delta=b-a
 var normal=delta.normalized().orthogonal()
 var count=floori(delta.length()/10)
 g.draw_line(a,b,Color(g.INK,.9),10,true)
 for j in range(count):
  var p=a+delta*j/count
  g.draw_line(p-normal*5,p+normal*5,Color(c,.63),2,true)
 for side in [-1,1]:
  var off=normal*side*2.6
  g.draw_line(a+off,b+off,c,2.5 if lit else 1.6,true)
 if cut:
  var p=(a+b)*.5
  g.draw_circle(p,15,g.INK)
  for v in [-1,1]:
   g.draw_line(p-Vector2(7,v*7),p+Vector2(7,v*7),g.RED,4,true)
 elif lit:
  var p=a.lerp(b,.53)
  g.draw_circle(p,13,g.INK)
  var forward=delta.normalized()
  g.draw_colored_polygon(PackedVector2Array([p+forward*8,p-forward*5+normal*6,p-forward*5-normal*6]),c)
static func chart(g,ui):
 var n=ui.n
 var a=n.a
 var o=n.offer(n.target)
 var list=n.neighbors()
 ui.survey.draw(g,ui,ui.View)
 pane(g,976,128,421,491)
 g.text(998,165,"今日委托",23,g.GOLD)
 g.text(1245,164,"←  选择路线  →",15,DIM)
 for i in range(list.size()):
  var j=list[i]
  var job=n.offer(j)
  var y=182+i*57
  var rect=Rect2(996,y,382,50)
  var active=j==n.target
  g.draw_rect(rect,Color("25404a") if active or rect.has_point(g.get_local_mouse_position()) else STEEL)
  g.box(996,y,5,50,g.GOLD if active else EDGE)
  var fac=n.Frontier.faction(n,j)
  g.draw_circle(Vector2(1017,y+25),5,n.Frontier.COLORS[fac])
  g.text(1032,y+31,n.CITIES[j],19,WHITE)
  g.text(1116,y+31,n.TASK[job.job],17,g.RED if job.job==2 else g.ICE)
  g.text(1283,y+31,"+%d 币"%job.pay,17,g.GOLD)
  g.hits.append([rect,"city"+str(j),g.panel])
 g.line(998,421,1376,421,EDGE)
 var m=o.map
 g.text(998,458,n.Sim.ROUTES[m][0]+"   /   "+n.TASK[o.job],22,WHITE)
 g.text(998,494,"%d 吨    ·    %d 秒    ·    逆风 %d m/s"%[n.Fleet.TARGET[m],n.Fleet.LIMIT[m]+o.time,o.wind],17,DIM)
 g.text(998,531,"预计消耗   燃料 %d    口粮 %d"%[o.fuel,o.food],17,g.ICE)
 g.text(998,567,["常规运输，超额载货可加价","救援预留 2 份口粮，援助 +1","时限缩短 8 秒，全员额外损失 6 健康"][o.job],16,g.GOLD)
 g.text(998,598,"沿途电报    /    "+n.HAZARD[o.event]+("    ·    悬赏 "+n.Tech.BOSSES[n.bounty(m)] if o.event==0 else ""),16,g.RED)
 var warning=n.requirement(o)
 if not warning and a.food<o.food:warning="缺粮将使全员额外损失 35 健康"
 g.text(44,653,ui.note if ui.note else (warning if warning else "九天内走访五座不同城市，最后抵达晨星港。援助三次可解锁北境同盟。"),19,g.GOLD if ui.note or warning else WHITE)
 var today=n.TRACKS[n.closed()]
 var zone=n.Frontier.known(n)
 var names=[]
 for k in [today[0],today[1]]:names.append(n.CITIES[k] if k in zone or k==6 else "未知")
 var closed="封锁    "+" — ".join(names)
 g.text(44,696,closed+("    /    方向键选站" if g.pad_active else "    /    双指缩放    拖动平移" if g.mobile else "    /    滚轮缩放    拖动平移    0 复位"),16,DIM)
 var done=n.Frontier.has(a,"cleared",a.city)
 g.pad(688,666,266,44,"支线记录    E" if done else ("探索支线    E" if n.Frontier.has(a,"scanned",a.city) else "追踪信号    E"),"signal",not done)
 g.pad(45,729,166,49,"集市与乘员 M","market")
 g.pad(225,729,127,49,"车站做工","shift")
 g.pad(366,729,120,49,"行车日志","log")
 g.pad(500,729,129,49,"新开路网","new")
 var faction=n.Frontier.faction(n,n.target)
 g.text(979,648,n.Frontier.FACTIONS[faction]+"    /    "+("含同盟补贴 8 币" if o.grant else "待探索区域" if n.target not in a.seen else "已到访"),16,n.Frontier.COLORS[faction])
 g.text(979,676,"到站优惠    /    "+n.GOODS[[2,0,1][o.job]]+" 降价 2 币，最低 1 币",16,g.ICE)
 var needs=0
 for k in range(6):needs+=n.Fleet.Damage.bill(a.fleet,k)
 g.pad(642,729,170,49,"改装   ·   %d 点"%a.tech.points,"lab",a.tech.points>=2)
 g.pad(825,729,130,49,"检修"+(" !" if needs else ""),"depot",needs>0)
 g.pad(976,704,421,74,"接单编组     →     "+n.CITIES[n.target],"dispatch",true)
static func market(g,ui):
 var n=ui.n
 var a=n.a
 pane(g,44,140,699,539)
 pane(g,765,140,631,539)
 g.text(74,191,"站台集市    /    "+n.CITIES[a.city],26,g.GOLD)
 g.text(75,233,"右列为所选目的地 "+n.CITIES[n.target]+" 的今日收购价，明日会变化。",17,DIM)
 for j in range(3):
  var y=274+j*99
  var p=n.price(a.city,j)
  g.box(73,y,640,81,STEEL)
  g.text(92,y+48,"%s × %d"%[n.GOODS[j],a[n.KEYS[j]]],21,WHITE)
  g.pad(238,y+18,139,45,"买入   %d 币"%p,"buy"+str(j))
  g.pad(392,y+18,139,45,"卖出   %d 币"%maxi(1,p-2),"sell"+str(j))
  g.mid(619,y+47,"异地 %d 币"%maxi(1,n.price(n.target,j)-2),17,g.ICE)
 g.text(76,599,"本次交付使"+n.GOODS[a.supplied]+"降价 2 币，最低 1 币，做工或离站后失效。" if a.supplied>=0 else "每次交易 1 单位，每种物资最多 30。车厢装货与补给分开。",17,DIM)
 g.text(76,634,"每段每人消耗 1 口粮。燃料不足时可卖货或做工。",17,g.PALE)
 g.text(796,191,"随车乘员    /    %d 人 · 3 床"%n.living(),25,g.GOLD)
 for j in range(5):
  var y=220+72*j
  var hp=a.hp[j]
  g.text(795,y+26,n.NAMES[j]+"   "+n.JOBS[j],19,WHITE)
  g.text(795,y+52,n.SKILLS[j],16,DIM)
  if hp<0:g.pad(1184,y+10,181,42,"招募   2 零件","hire"+str(j))
  elif hp==0:g.text(1250,y+36,"已牺牲",18,g.RED)
  else:
   g.box(1184,y+26,124,9,EDGE)
   g.box(1184,y+26,1.24*hp,9,g.ICE if hp>30 else g.RED)
   g.text(1322,y+36,str(hp),18,g.PALE)
   if a.get("smoke",0)&(1<<j):g.text(1321,y+57,"烟伤",15,g.RED)
   g.text(1184,y+57,"疲劳 %d / 100"%a.get("fatigue",[0,0,0,0,0])[j],15,g.GOLD)
 g.pad(795,599,570,47,"站台诊所     /     1 零件 · 全员恢复 25 健康并治烟伤","clinic")
 g.text(45,750,ui.note if ui.note else "站内交易和治疗不消耗天数。已牺牲乘员不能复活。",19,g.ICE)
 g.pad(1067,710,328,63,"返回路网","back",true)
static func event(g,ui):
 var n=ui.n
 var f=g.freight.f
 g.freight.drive(g)
 g.hits.clear()
 g.box(0,0,1440,810,Color(g.INK,.65))
 pane(g,214,130,1012,543)
 g.text(265,183,"途 中 电 报    /    行 车 暂 停    ·    %d m"%f.train.x,17,g.GOLD)
 g.text(264,249,n.HAZARD[n.trip.event],34,WHITE)
 if n.trip.event==0:
  g.draw_texture_rect_region(g.CARS,Rect2(961,165,206,96),g.ATLAS[3],Color("e78068"))
  g.world.glow(g,1136,224,33,26,Color(1,.1,.03,.85))
 elif n.trip.event==1:
  g.draw_texture_rect_region(g.CARS,Rect2(961,165,206,96),g.ATLAS[0])
 else:
  for k in range(2):g.box(985+k*136,181,9,84,EDGE)
  g.box(962,195,194,33,g.INK)
  for k in range(8):g.line(971+k*23,226,986+k*23,197,g.GOLD,10)
  g.world.glow(g,1058,178,35,30,Color(1,.14,.06,.9))
  g.draw_circle(Vector2(1058,178),7,g.RED)
 g.text(265,300,["敌车封住会让线。装甲车可以掩护全列，否则突围将伤及乘员。","废站传来求救信号。货库在坍塌的站棚下，还有人等着补给。","主道岔被冰封。徒手清障只能通过一次，明天这条铁路将封锁。"][n.trip.event],19,g.PALE)
 g.text(265,350,"铁路币 %d    /    口粮 %d    /    零件 %d    /    本次预计消耗 %d 口粮"%[n.a.cash,n.a.food,n.a.parts,n.trip.food],17,g.ICE)
 var choices=n.options(f.shield)
 for i in range(2):
  var c=choices[i]
  var effects=[]
  for j in [1,2,4,5,6]:
   if c[j]:effects.append(["","币","口粮","","零件","全员健康","援助"][j]+" %+d"%c[j])
  var x=265+467*i
  g.pad(x,396,442,67,c[0] if g.mobile or g.pad_active else str(i+1)+"    "+c[0],"decision"+str(i),n.possible(c))
  g.mid(x+221,503,"   ·   ".join(effects) if effects else "无需额外消耗",18,g.PALE)
 g.text(265,566,ui.note if ui.note else "到站统一结算。选好后继续行车，放弃本段将回到编组场。",17,g.GOLD)
 g.pad(265,594,222,43,"放弃本段","back")
 if n.trip.event==0:
  var id=n.bounty(f.map)
  var prize=n.Tech.RELICS[id] if not (n.a.tech.get("relics",0)&id) else "已收集"
  g.pad(509,586,257,58,"迎战   /   18 币  1 件","fight")
  g.pad(781,586,395,58,n.Tech.BOSSES[id]+"    36 币  2 件   ·   "+prize,"hunt",true)
static func render(g,ui):
 var n=ui.n
 var a=n.a
 if g.panel in ["net_spur","net_signal"]:
  ui.siding.render(g)
 elif g.panel=="net_release":
  Service.release_view(g,ui)
  return
 elif g.panel=="net_event":
  event(g,ui)
  return
 elif g.panel=="net_new":
  g.draw_texture_rect(g.SCENERY[0],Rect2(0,0,1620,810),false)
  g.box(0,0,1440,810,Color(g.INK,.52))
  pane(g,263,128,914,560)
  g.text(322,196,"北 境 调 度 局    /    开 放 铁 路",18,g.GOLD)
  g.text(319,272,"九日破冰",50,WHITE)
  g.text(321,328,"从北港出发，九天内走访至少五座城市，最后停靠晨星港。",21,g.PALE)
  g.text(321,372,"接单后可改装列车。每次抵达或车站做工用去一天。",19,g.PALE)
  g.pad(320,419,100,50,"←","minus")
  g.mid(573,452,"路网编号  %02d / 12"%ui.seed_id,21,g.GOLD)
  g.pad(726,419,100,50,"→","plus")
  g.text(321,530,ui.note if ui.note else ("确认后将替换现有开放铁路存档。" if a else "独立自动存档，其他模式不受影响。"),17,g.GOLD)
  g.pad(321,578,230,58,"返回","back")
  g.pad(761,578,353,58,"确认出发    ↵","begin",true)
  return
 if g.panel not in ["net_map","net_spur","net_signal"]:frame(g,n)
 if g.panel in ["net_spur","net_signal"]:pass
 elif g.panel=="net_depot":Service.depot(g,ui)
 elif g.panel=="net_map":chart(g,ui)
 elif g.panel=="net_market":market(g,ui)
 elif g.panel=="net_shift":
  pane(g,261,225,918,364)
  g.text(316,299,"留站做工    /    消耗一天",30,g.GOLD)
  g.text(316,366,"获得 12 币与 2 燃料，全员损失 6 健康。明天线路、委托和市场更新。",19,WHITE)
  g.text(316,418,"今天是最后一天，做工后世界将封冻。" if a.step==8 else "物资最多保留 30 份。健康降至零将永久失去该乘员。",18,g.RED)
  g.pad(316,485,260,56,"返回","back")
  g.pad(841,485,280,56,"确认做工","work",true)
 else:
  pane(g,45,142,1350,539)
  g.text(81,202,a.end if a.end else ("到站简报" if g.panel=="net_report" else "行车日志"),33,g.GOLD)
  g.text(415,197,"路网 %02d    /    已用 %d 天    ·    生还 %d 人    ·    援助 %d 次"%[a.id,a.step,n.living(),a.help],20,g.ICE)
  for i in [1,2]:
   if a.tech.get("relics",0)&i:g.text(990,165+32*(i-1),n.Tech.RELICS[i]+"   /   "+n.Tech.REWARDS[i],16,g.GOLD)
  if a.journal.is_empty():g.text(82,288,a.report,19,g.PALE)
  for i in range(a.journal.size()):
   g.text(84,263+44*i,"第 %d 天     %s"%[i+1,a.journal[i]],18,WHITE if i==a.step-1 else DIM)
  if a.journal.size():
   var crew=[]
   var fatigue=a.get("fatigue",[0,0,0,0,0])
   for j in range(5):
    if a.hp[j]>0:crew.append("%s    健康 %d    疲劳 %d%s"%[n.NAMES[j],a.hp[j],fatigue[j],"    烟伤" if a.get("smoke",0)&(1<<j) else ""])
   g.text(83,660,"随车班组    /    "+"        ·        ".join(crew) if crew else "随车班组    /    无人生还",17,g.GOLD if a.get("smoke",0) else g.ICE)
  if a.end:
   g.text(52,749,{"北境同盟":"沿线城市加入了你的互助铁路。","晨星重燃":"晨星港的灯再次亮起。","无人应答":"车上已无人接听电报。","封冻之夜":"最后的线路已被冰雪封住。"}[a.end],21,g.PALE)
   g.pad(1070,713,325,60,"新开路网","new",true)
  else:
   if g.panel=="net_report":g.text(61,750,"研发点 %d    /    回到路网改装列车"%a.tech.points,20,g.ICE)
   g.pad(1070,713,325,60,"继续选线","back",true)
 if ui.locked:
  g.hits.clear()
  g.box(0,0,1440,810,Color(g.INK,.8))
  pane(g,353,246,734,322)
  g.mid(720,338,ui.note,22,g.RED)
  g.mid(720,393,"当前进度只保留在内存中，关闭游戏将丢失未保存的更改。",17,g.PALE)
  g.pad(569,456,304,58,"重试保存","retry_save",true)
