extends "res://src/ui/signals.gd"

# Guided runs use the standard order, simulation and clock. Only the input
# surface and teaching pauses differ. Never submit a guided score.
enum { OFF, READY, ACCEL, IGNITE, FORGE, SHUT, COAST }
var stage=OFF
var more=false
var sign=preload("res://src/ui/nameplate.gd").new()
func reset():
 stage=OFF
 more=false
func tools(g):
 cut(g,317,147,806,522,g.INK,20,SLATE)
 g.text(365,212,"驾驶工具",30,g.GOLD)
 link(g,930,167,144,"返回","back","back")
 var items=[["驾驶手册","manual"],["收起仪表" if g.info else "详细仪表","meter"],["开启声音" if g.mute else "关闭声音","sound"]]
 if g.touring or g.on_run:
  items.append(["回站","leave_ask"])
 else:
  items.append_array([["离线挑战码","share"],["线路选择","maps"],["车库整备","yard"],["三站联运","tour"],["灾难调度","risk"]])
 for i in range(items.size()):
  button(g,365+365*(i%2),259+96*floori(i/2.),340,77,items[i][0],items[i][1])
func act(g,id):
 if g.panel=="title" and id=="more":
  more=not more
  g.mouse_focus=false
  g.focus_item=0
  g.sound(0)
  return true
 if g.panel=="title":
  more=false
  g.focus_item=0
 if g.panel=="" and id=="tools" and stage==OFF:
  g.show_panel("phone_tools")
  return true
 if g.panel=="phone_tools":
  g.dismiss()
  if id!="back":g.action(id)
  return true
 if g.panel=="result" and id=="radio":
  g.show_panel("radio")
  g.sound(5)
  return true
 if g.panel=="radio":
  if id in ["repair_call","battle_call"]:
   g.go_title()
   if g.panel=="title":g.practice(id=="repair_call")
  else:g.show_panel("result")
  return true
 if id=="learn" and g.panel in ["title","result"]:
  g.restart(0)
  g.s.setup(g.Sim.STOCK)
  g.ride.reset(g.s)
  stage=READY
  g.sound(0)
  return true
 if stage==OFF:return false
 if id=="home":
  g.go_title()
 elif id=="cab_start":
  g.restart(0)
  g.clean=false
 elif g.panel=="":
  if id=="go" and stage not in [IGNITE,SHUT]:
   if stage==READY:stage=ACCEL
   g.live=not g.live
   g.sound(0)
  elif id=="heat_lesson" and stage in [IGNITE,SHUT]:
   g.s.command(1)
   g.machinery.fx(1,g.gain())
   stage=FORGE if stage==IGNITE else COAST
   g.sound(1)
   g.live=true
 return true
func tick(g):
 if stage==ACCEL and g.s.t>=160:
  stage=IGNITE
 elif stage==FORGE and g.s.plates()>=g.s.route[7]:
  stage=SHUT
 else:return
 g.phase=0.
 g.live=false
 g.sound(0)
 g.queue_redraw()

const PRIMARY=[["新手试驾","learn","book"],["开始驾驶","cab_start","train"],["更多玩法","more","junction"],["系统设置","settings","settings"],["退出游戏","quit_ask","exit"]]
const GROUPS=[["行程",["生存远征","survival"],["开放铁路","network"],["三站联运","tour"],["灾难调度","risk"]],
 ["工坊",["自由编组","free_build"],["车库整备","yard"],["列车改装","lab"]],
 ["演练",["车厢救援","rescue"],["黑旗追击","drill"],["首领演练","bounty"]]]
func tabs(g):
 if not more:return PRIMARY.slice(0,4) if g.mobile else PRIMARY
 var list=[]
 for group in GROUPS:list.append_array(group.slice(1))
 list.append(["返回","more"])
 return list
func nav(g,keycode):
 var list=tabs(g)
 var i=posmod(g.focus_item,list.size())
 match keycode:
  KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT:
   g.mouse_focus=false
   var step=1 if keycode in [KEY_DOWN,KEY_RIGHT] else -1
   if more and keycode in [KEY_LEFT,KEY_RIGHT] and i<10:
    var col=0 if i<4 else (1 if i<7 else 2)
    var row=i-[0,4,7][col]
    col=posmod(col+step,3)
    g.focus_item=[0,4,7][col]+mini(row,GROUPS[col].size()-2)
   else:g.focus_item=posmod(i+step,list.size())
   g.queue_redraw()
   g.sound(0)
  KEY_ENTER,KEY_SPACE:g.action(list[i][1])
  KEY_ESCAPE:g.action("more" if more else "quit_ask")
  _:return false
 return true
func home(g):
 if g.mobile:
  mobile_more(g) if more else mobile_home(g)
  return
 if more:
  cut(g,67,270,824,490,Color("091724f7"),20,SLATE)
  var n=0
  for i in range(GROUPS.size()):
   var x=99+i*260
   g.text(x,322,GROUPS[i][0],23,GOLD)
   g.line(x+64,314,x+226,314,SLATE,2)
   for j in range(1,GROUPS[i].size()):
    var item=GROUPS[i][j]
    button(g,x,344+(j-1)*81,232,66,item[0],item[1],n==g.focus_item and not g.mouse_focus)
    n+=1
  button(g,99,675,232,62,"返回","more",g.focus_item==n,"back")
  return
 var list=tabs(g)
 var focus=clampi(g.focus_item,0,list.size()-1)
 var base=361
 var pitch=87
 for i in range(list.size()):
  var y=base+i*pitch
  if i==4:y=747
  if hit(g,67,y-40,392 if i<4 else 160,80,list[i][1]) and g.mouse_focus:focus=i
 if not g.mobile:g.focus_item=focus
 for x in [103,422]:
  g.box(x-7,base-22,14,pitch*3+44,Color("0a1119"))
  g.box(x-5,base-22,10,pitch*3+44,Color("354656"))
  g.box(x-4,base-22,2,pitch*3+44,Color("708392"))
 for i in range(4):sign.plate(g,base+pitch*i,list[i],i==focus)
 if not g.mobile:
  icon(g,93,747,"exit",GOLD if focus==4 else DIM)
  g.text(120,754,"退出游戏",19,GOLD if focus==4 else DIM)
 g.text(1203,754,"ASHLINE   /   0.21",17,DIM)

# Android uses a task-first entrance instead of exposing the desktop feature
# tree. Every card answers what the player is doing before showing a control.
func mobile_home(g):
 g.box(54,54,1332,702,Color("08151fe8"))
 g.draw_rect(Rect2(58,58,1324,694),Color("526b76"),false,2)
 link(g,1218,78,132,"设置","settings","settings")
 g.text(98,166,"你是末日列车工程师",34,PAPER)
 g.text(98,204,"在风暴抵达前，把钢板送过桥。点击按钮就能完成全部操作。",20,DIM)
 g.text(98,244,"第一次游玩建议从“新手试驾”开始，系统会一步一步教你。",18,GOLD)
 cut(g,84,282,566,350,Color("0d202c"),16,SLATE)
 g.text(116,321,"推荐路线",21,GOLD)
 button(g,116,344,500,76,"新手试驾   ·   逐步教学","learn",true)
 button(g,116,438,500,76,"开始驾驶   ·   自由操作","cab_start")
 g.text(116,548,"驾驶时只需要点击车厢和底部操作条。",17,DIM)
 g.text(116,579,"不要记键盘按键，手机界面会给出下一步提示。",17,DIM)
 g.text(116,630,"推荐顺序   试驾  →  驾驶  →  开放铁路",16,MINT)
 cut(g,682,282,624,350,Color("0d202c"),16,SLATE)
 g.text(714,321,"选择玩法",21,GOLD)
 g.text(714,370,"开放铁路   规划路线并探索地图",20,PAPER)
 g.text(714,420,"三站联运   连续完成三段运输",20,PAPER)
 g.text(714,470,"自由编组   调整车厢和设备",20,PAPER)
 g.text(714,520,"灾难挑战   应对实时事故和追击",20,PAPER)
 g.text(714,584,"这些玩法会在下一页按类别展示。",17,DIM)
 button(g,714,624,550,62,"更多玩法   ·   按类别选择","more")
 g.text(1200,725,"横屏触控   ·   右上角设置",16,DIM)

func mobile_more(g):
 g.box(54,54,1332,702,Color("08151fe8"))
 g.draw_rect(Rect2(58,58,1324,694),Color("526b76"),false,2)
 g.text(98,132,"更多玩法",34,PAPER)
 g.text(98,170,"按目标选择玩法，不需要记忆键盘按键。",19,DIM)
 var groups=[
  ["探索与运输", [["开放铁路","network"],["三站联运","tour"]]],
  ["编组与挑战", [["自由编组","free_build"],["灾难挑战","risk"]]],
  ["演练与追击 · 独立练习", [["车厢救援","rescue"],["黑旗追击","drill"],["首领演练","bounty"]]]
 ]
 var xs=[98,500,902]
 for i in range(groups.size()):
  var x=xs[i]
  cut(g,x,230,340,380,Color("0d202c"),14,SLATE)
  g.text(x+24,270,groups[i][0],21,GOLD)
  if i==2:g.text(x+24,292,"练习抢修与战斗，不消耗主线物资",14,DIM)
  var items=groups[i][1]
  for j in range(items.size()):
   button(g,x+24,312+j*82,292,62,items[j][0],items[j][1])
 g.text(98,690,"返回首页",17,DIM)
 button(g,1160,674,174,52,"返回","more",true)

func mobile_controls(g):
 # A stable action rail keeps the main three decisions visible on a phone.
 # The larger targets also make the tutorial and free driving use one language.
 var actions=[
  ["牵引", "开始牵引" if not g.s.drive else "停止牵引", "0", "train", g.s.drive and g.s.supply(3)],
  ["制板", "开炉制板" if not g.s.heat else "关炉停火", "1", "fire", g.s.heat and g.s.supply(1)],
  ["冷却", "开泵降温" if not g.s.pump else "关泵省电", "2", "snow", g.s.pump and g.s.supply(2)]
 ]
 g.text(74,566,"点击调度设备",16,DIM)
 for i in range(actions.size()):
  var x=326+i*300
  var item=actions[i]
  var active=item[4]
  button(g,x,524,268,68,item[1],item[2],active,item[3],18,MINT if active else SLATE)

var pulse=0.
func advance(g,delta):
 if stage and g.motion and g.panel=="" and not g.live:
  pulse=fposmod(pulse+delta*4.,TAU)
  g.queue_redraw()
func guide_input(g,e):
 if not stage:return false
 if e.keycode==KEY_ESCAPE:
  if g.live:g.action("go")
  else:g.action("home")
 elif g.panel=="result":
  if e.keycode in [KEY_ENTER,KEY_SPACE]:g.action("cab_start")
  elif e.keycode==KEY_R:g.action("learn")
 elif stage in [IGNITE,SHUT]:
  if e.keycode in [KEY_2,KEY_ENTER]:g.action("heat_lesson")
 elif e.keycode in [KEY_SPACE,KEY_ENTER]:g.action("go")
 return true
func coach(g):
 if g.panel=="result":return
 var s=g.s
 var waiting=stage in [IGNITE,SHUT]
 var hint=""
 match stage:
  READY:hint="风暴前，带 %d 块钢板过桥"%s.route[7]
  ACCEL:hint="先让机车提速，准备开炉"
  IGNITE:hint="点燃熔炉，开始制板"
  FORGE:hint="熔炉在分走牵引电力，够 %d 块就关炉"%s.route[7]
  SHUT:hint="钢板已备齐，关炉为机车供电"
  COAST:hint="保持牵引，送货过桥" if s.on_grid() else "电量耗尽，靠惯性滑过终点"
 var step=0 if stage in [READY,ACCEL] else (1 if stage in [IGNITE,FORGE] else 2)
 g.text(51,60,"灰烬桥",28,PAPER)
 g.text(158,59,"试驾",21,GOLD)
 for i in range(3):
  var x=52+55*i
  g.line(x,83,x+46,83,GOLD if i<=step else Color("6a7e86"),4)
 link(g,1253,24,151,"退出试驾","home","back")
 g.mid(720,47,"调 度 台    /    0%d   —   03"%(step+1),17,GOLD)
 g.mid(722,96,hint,33,Color(DARK,.85))
 g.mid(720,93,hint,33,PAPER)
 var control_hint=""
 match stage:
  READY: control_hint="点下方发车" if g.mobile else "空格键 / 点击发车"
  ACCEL: control_hint="点下方暂停" if g.mobile else "空格键 / 点击暂停"
  IGNITE: control_hint="点熔炉开始制板" if g.mobile else "按 2 或点击熔炉开炉"
  FORGE: control_hint="观察钢板数量，准备关炉"
  SHUT: control_hint="点熔炉停火，恢复牵引" if g.mobile else "按 2 或点击熔炉关炉"
  COAST: control_hint="点下方继续前进" if g.mobile else "空格键 / 点击继续前进"
 if control_hint:
  g.mid(720,126,control_hint,18,GOLD)
 if waiting:
  var x=36+350*s.order.find(1)
  var rect=Rect2(x,284,320,219)
  g.hits.append([rect,"heat_lesson",g.panel])
  var a=sin(pulse) if g.motion else 0.
  for dx in [-1,1]:
   for dy in [-1,1]:
    var p=x+160+dx*(158+a*3)
    var q=393+dy*(106+a*3)
    for n in [7,3]:
     path(g,p,q,[-dx*25,0,0,0,0,-dy*24],Color(DARK,.8) if n==7 else GOLD,n)
  for j in range(2):
   for n in range(-3,4):
    g.box(x+158+n*5,roundi(245+14*j+a*4)-abs(n)*4,5,6,GOLD)
  var open=stage==IGNITE
  var over=hit(g,x+41,512,238,82,"heat_lesson")
  var left=x+48
  var cy=550
  cut(g,left,cy-30,224,65,DARK,13,COPPER)
  cut(g,left+4,cy-26,216,54,Color("293846") if over else Color("132332"),10)
  g.box(left+11,cy-25,200,2,Color("567080"))
  cut(g,left+6,cy-23,55,51,Color("965524") if open else Color("377678"),9)
  cut(g,left+6,cy-24,55,47,Color("ffb952") if open else MINT,9)
  g.box(left+12,cy-23,42,3,Color("ffe8aa") if open else PAPER)
  icon(g,left+33,cy,"fire" if open else "stop",DARK,1.55)
  g.text(left+77,cy+10,"开炉" if open else "关炉",28,PAPER)
  if g.mobile:
   for j in range(2):icon(g,left+173+j*13,cy,"arrow",Color(GOLD,.65+j*.3),1.12)
  else:key(g,left+181,cy,"2")
 if stage in [FORGE,COAST] and s.on_grid():
  # The tutorial has no pump load. Read actual draw after adhesion and
  # energy limits, so this also reflects power lost on the final tick.
  var power=s.forces()
  var heat=power[5]
  var drive=maxf(0,power[1]-heat)
  cut(g,453,519,534,68,Color("081420ed"),11)
  icon(g,485,543,"fire",GOLD,.93)
  g.text(510,550,"熔炉  %.0f kW"%heat,20,GOLD)
  icon(g,776,543,"train",MINT,.93)
  g.text(801,550,"牵引  %.0f kW"%drive,20,MINT)
  g.box(479,564,482,6,SLATE)
  g.box(479,564,.482*heat,6,GOLD)
  g.box(961-.482*drive,564,.482*drive,6,MINT)
 dashboard(g,waiting)

func dashboard(g,waiting):
 var s=g.s
 var speed=s.v*3.6
 var seconds=s.route[6]-s.t/20.
 var target=s.route[7]
 var left=maxi(0,ceili(s.incident.distance_left(s) if s.incident else s.route[5]-s.x))
 var limit=-1.
 if s.incident and s.m==0 and s.incident.warning(s) and not s.incident.bypass:
  limit=s.incident.speed_limit(s.mass())*3.6
 var speed_ink=g.RED if limit>0 and speed>limit else MINT
 var amber=MINT if s.plates()>=target else GOLD
 # A silhouetted console follows the outline of its speed dial.
 g.box(0,637,1440,173,Color("091520"))
 g.box(0,637,1440,5,Color("4b626c"))
 g.box(0,642,1440,3,Color("233542"))
 for j in range(5):
  var bay=247+224*j
  cut(g,bay,650,202 if j<4 else 272,104,Color("0d1e2a"),8)
  g.box(bay+7,651,184 if j<4 else 258,2,Color("253844"))
 for x in [25,1150,1409]:
  for y in [658,784]:stud(g,x,y)
 for i in range(5):
  for j in range(3):g.box(1391+i*6,686+j*9,4,6,SLATE)
 for i in range(6):
  g.box(45+i*6,637-i*6,186-i*12,158+i*6,Color("486170"))
  g.box(49+i*6,641-i*6,178-i*12,150+i*6,Color("182c38"))
 g.box(49,641,178,150,Color("182c38"))
 ring(g,138,700,82,Color("496170"),5)
 ring(g,138,700,76,Color("06111b"),6)
 for i in range(29):
  var v=Vector2.from_angle(2.42+i*4.6/28.)
  var mark=i%4==0
  var tint=g.RED if limit>0 and i*80./28.>=limit else speed_ink
  for j in range(5 if mark else 3):
   var p=v*(66-j*3)
   g.box(136+roundi(p.x/3)*3,698+roundi(p.y/3)*3,4,4,tint if i*80./28.<=speed or tint==g.RED else Color("506573"))
 Pix.digits(g,138,707,"%.1f"%speed,speed_ink,3,true)
 g.mid(138,735,"km/h",17,DIM)
 if g.ride.braking>0:g.mid(138,766,"制动",16,g.RED)
 else:icon(g,138,761,"train",MINT,.8)
 var values=[["plates","钢板",str(s.plates()),"/ %d"%target,amber],["flag","距终点",str(left),"m",PAPER],["clock","风暴抵达","%.1f"%seconds,"s",g.RED if seconds<12 else PAPER],["bolt","剩余电量","%.1f"%s.remaining(),"kWh",MINT]]
 if not stage:
  values[2]=["thermo","冷却液","%.1f"%s.temp,"°C",g.RED if s.temp>=90 else PAPER]
  values[1][1]="距终点  %+.0f‰"%s.forces()[0]
 for j in range(4):
  var x=267+j*224
  var item=values[j]
  icon(g,x+12,671,item[0],item[4],1.03)
  g.text(x+38,679,item[1],21,DIM)
  var stop=Pix.digits(g,x,730,item[2],item[4],4 if item[2].length()<5 else 3)
  g.text(stop+6,729,item[3],21,DIM)
  if j in [0,3]:
   var count=target if j==0 else 10
   for b in range(count):
    var lit=(b<s.plates()) if j==0 else (b<s.remaining()/s.capacity()*10.)
    g.box(x+roundi(160.*b/count),741,floori(160./count)-2,6,item[4] if lit else SLATE)
 if not stage:
  g.profile()
  run_switch(g,1161,676)
  return
 var end=267+824*clampf(s.x/s.route[5],0,1)
 g.line(267,777,1091,777,SLATE,3)
 g.line(267,777,end,777,MINT,3)
 for m in range(6):
  var x=267+824*m/5.
  g.box(x-4,773,8,8,MINT if x<=end else DIM)
 g.box(end-5,772,10,10,MINT)
 ring(g,end,777,11,Color(MINT,.7))
 icon(g,1116,776,"flag",DIM,.8)
 if waiting:
  cut(g,1238,655,56,57,Color("312a20"),10,Color("ac743b"))
  icon(g,1266,688,"pause",GOLD,1.3)
  g.mid(1266,744,"计时暂停",23,GOLD)
 else:run_switch(g,1161,676)
func run_switch(g,x,y):
 var label="重新发车" if g.s.reason else ("暂停" if g.live else ("继续" if g.s.t else "发车"))
 button(g,x,y,214,78,label,"go",not g.live,"pause" if g.live else "play",27)
func finish(g):
 var s=g.s
 cut(g,316,193,808,424,DARK,26,Color("987549"))
 g.mid(720,259,"北 境 铁 路     /     试 驾  01",18,GOLD)
 icon(g,720,304,"tick",MINT,1.5)
 ring(g,720,304,23,MINT,2)
 g.mid(720,384,"首趟交付完成" if s.medal() else "未能交付",40,PAPER)
 g.mid(720,432,"用时 %.2f 秒    ·    交付 %d 块钢板"%[s.t/20.,s.plates()],24,GOLD)
 g.mid(720,478,"下一趟，自己控制开炉时机，试试多交 4 块拿金章。",21,DIM)
 button(g,361,512,209,68,"返回主页","home")
 button(g,590,512,209,68,"再练一次","learn")
 button(g,819,512,257,68,"独立驾驶","cab_start",true,"play")
func report(g):
 var s=g.s
 var rank=s.medal()
 var tint=[g.RED,Color("e49d69"),Color("c9e4ea"),GOLD][rank]
 cut(g,268,114,904,582,DARK,26,Color(tint,.62))
 g.text(321,173,s.route[0]+"    /    行车记录",22,DIM)
 link(g,995,130,133,"返回","back","back")
 var why=s.reason
 var n=s.route[7]-s.plates()
 var title=["未送达","铜章","银章","金章"][rank]
 if rank:title+="   ·   交付完成"
 else:title+="   ·   "+why
 g.mid(720,266,title,40,tint)
 if rank:
  for i in range(3):
   var x=682+i*38
   path(g,x,214,[-11,0,0,-9,11,0,0,9],tint if i<rank else SLATE,1,1,true)
 var tip={"钢板不足":"还差 %d 块。下次早点开炉，接近桥头时可关闭牵引。"%maxi(0,n),"冷却回路过热":"温度已达上限。下次在 90°C 前开泵，必要时停炉。","风暴追上列车":"距终点还有 %d 米。上坡前先提速，够数就关炉。"%maxi(0,ceili(s.route[5]-s.x)),"失电停车":"没能滑到终点。下次按需开泵，减少额外耗电。","坡口验货未通过":"在 344 米处要有 6 块钢板。试试发车前开炉。"}.get(why,g.Incident.HINTS[s.m])
 if rank==1:tip="下次保住尾厢可获得银章。"
 if rank==2:tip="保住尾厢，再多交 %d 块就能拿到金章。"%(4+n)
 if rank==3:tip="金章到手！分享挑战码，让朋友和你的行车轨迹竞速。"
 g.text(321,315,"下一次调整",17,GOLD)
 g.mid(720,346,tip,21,PAPER)
 g.text(321,370,g.failure_guidance(why),17,GOLD)
 g.text(824,370,g.retry_preservation(),16,MINT)
 g.line(324,389,1116,389,SLATE,2)
 var data=[["用时","%.2f s"%(s.t/20.)],["钢板","%d / %d"%[s.plates(),s.route[7]]],["峰温","%.1f °C"%s.peak],["用电","%.2f kWh"%(s.used+s.extra_used)]]
 for j in range(4):
  g.mid(417+202*j,423,data[j][0],18,DIM)
  g.mid(417+202*j,458,data[j][1],26,PAPER)
 var notes=[]
 if g.ghost.size():notes.append("对手   "+g.rival)
 if s.incident:notes.append(s.incident.report() if s.incident.safe else "调度 %02d    ·    %d m 处中止"%[s.incident.bulletin,s.x])
 if s.trips:notes.append("跳闸 %d 次   ·   首次在 %.1f 秒，接头 %d 达到 %d / %d kW"%[s.trips,s.power_log[0][0]/20.,s.power_log[0][1]+1,s.power_log[0][2],s.power_log[0][3]])
 for j in range(notes.size()):g.mid(720,490+20*j,notes[j],16,DIM)
 button(g,324,539,190,65,"再跑一次","retry",not rank,"play")
 button(g,522,539,190,65,"分享挑战码","share")
 button(g,720,539,190,65,"复制行车记录","copy_result")
 button(g,918,539,190,65,"下一条线","next",rank>0,"junction")
 link(g,340,615,211,"回库改装","yard","settings")
 if s.incident:link(g,634,615,211,"换调度令","risk","junction")
 elif rank:link(g,620,615,224,"接听电台","radio","signal")
 else:link(g,620,615,224,"新手试驾","learn","book")
 link(g,942,615,176,"返回主页","home","back")
 var achievement_note=g.achievement_notice()
 if achievement_note:g.mid(720,682,achievement_note+"    /    "+g.achievements.summary(),16,g.GOLD)
 elif g.note:g.mid(720,682,g.note+"    /    "+g.achievements.summary(),16,g.GOLD)
func radio(g):
 cut(g,295,162,850,486,DARK,24,SLATE)
 icon(g,363,225,"signal",MINT,1.35)
 g.text(402,234,"沿线电台   /   两封急电",26,GOLD)
 link(g,972,192,145,"返回","back","back")
 g.line(344,269,1087,269,SLATE,2)
 g.text(351,323,"尾厢起火，机械师请求调度。",25,PAPER)
 g.text(351,363,"先选乘员，再派往着火车厢灭火。",20,DIM)
 button(g,853,300,235,76,"前往抢修","repair_call",true,"fire")
 g.line(344,416,1087,416,SLATE,2)
 g.text(351,472,"黑旗列车正在追击货运队。",25,PAPER)
 g.text(351,512,"选定目标，恢复行车后开火。",20,DIM)
 button(g,853,449,235,76,"加入战斗","battle_call",false,"train")
 g.mid(720,597,"两项均为独立演练，不消耗存档物资。",19,DIM)
