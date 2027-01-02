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
 cut(g,154,116,1132,578,g.INK,20,SLATE)
 g.text(212,193,"驾驶工具",32,g.GOLD)
 button(g,1043,145,188,72,"返回","back",false,"back",23)
 var groups=[
  ["驾驶辅助",["驾驶手册","manual"],["收起仪表" if g.info else "详细仪表","meter"],["开启声音" if g.mute else "关闭声音","sound"]],
  ["行车记录",["行车摄影","photo"]]]
 if g.story.active:groups.append(["剧情战役",["同行手记","story_book"],["返回整备","leave_ask"]])
 elif g.touring or g.on_run:
  groups.append(["行程",["回营" if g.on_run else "回站","leave_ask"]])
 else:
  groups[1].append(["离线挑战码","share"])
  groups[1].append(["车库整备","yard"])
  groups[1][0]="记录与整备"
  groups.append(["更换行程",["线路选择","maps"],["三站联运","tour"],["灾难调度","risk"]])
 for i in range(groups.size()):
  var x=209+350*i
  var group=groups[i]
  g.text(x,278,group[0],23,MINT)
  g.box(x,297,320,3,SLATE)
  for j in range(1,group.size()):
   button(g,x,322+105*(j-1),320,84,group[j][0],group[j][1],false,"",24)
 g.mid(720,661,"列车已暂停    /    "+("返回后继续行车" if g.held else "返回后可调整设备"),20,DIM)
func act(g,id):
 if g.panel=="photo" and id!="screen":
  g.photo.act(g,id)
  return true
 if g.panel=="medals" and id=="back":
  g.panel="title"
  return true
 if g.panel=="title" and id=="medals":
  g.panel="medals"
  return true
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
   g.pulse()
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
const GROUPS=[
 ["探索与运输",["剧情战役","story","白塔来电 · 三章，三种结局"],["生存远征","survival","带着乘员和口粮走完六站"],["开放铁路","network","选路线，沿途接单补给"],["三站联运","tour","连续送货，进站修车"]],
 ["整备与记录",["自由编组","free_build","自己编排货车，练习进站"],["车库整备","yard","调整交付列车的车厢与设备"],["列车改装","lab","研究装备，搭配改装方案"],["成就手册","medals","查看已解锁的勋章与目标"]],
 ["险情与练习",["灾难调度","risk","应对限速、积雪和事故"],["车厢救援","rescue","练习灭火和抢修，不消耗存档物资"],["黑旗追击","drill","练习瞄准和拦截，保护货车"],["首领挑战","bounty","选择对手，练习击破弱点"]]]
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
   if more and keycode in [KEY_LEFT,KEY_RIGHT] and i<list.size()-1:
    var starts=[0]
    for group in GROUPS:starts.append(starts.back()+group.size()-1)
    var col=0
    while i>=starts[col+1]:col+=1
    var row=i-starts[col]
    col=posmod(col+step,GROUPS.size())
    g.focus_item=starts[col]+mini(row,GROUPS[col].size()-2)
   else:g.focus_item=posmod(i+step,list.size())
   g.queue_redraw()
   g.sound(0)
  KEY_ENTER,KEY_SPACE:g.action(list[i][1])
  KEY_ESCAPE:g.action("more" if more else "quit_ask")
  _:return false
 return true
func home(g):
 if more:
  timetable(g)
  return
 var list=tabs(g)
 var focus=clampi(g.focus_item,0,list.size()-1)
 var base=382
 var pitch=92
 for i in range(list.size()):
  var y=base+i*pitch if i<4 else 750
  if hit(g,67,y-45,398 if i<4 else 176,90,list[i][1]) and g.mouse_focus:focus=i
 g.focus_item=focus
 g.text(75,316,"风暴前炼出 %d 块钢板，开车过桥"%g.s.route[7],24,PAPER)
 for x in [103,422]:
  g.box(x-7,base-22,14,pitch*3+44,Color("0a1119"))
  g.box(x-5,base-22,10,pitch*3+44,Color("354656"))
  g.box(x-4,base-22,2,pitch*3+44,Color("708392"))
 for i in range(4):sign.plate(g,base+pitch*i,list[i],i==focus)
 if not g.mobile:
  icon(g,93,750,"exit",GOLD if focus==4 else DIM)
  g.text(120,757,"退出游戏",20,GOLD if focus==4 else DIM)
 var hints=["跟随提示，练习发车、开炉和交付","独立调配电力，挑战金章","收听白塔来电，探索铁路或练习战斗","调整音量、画面与动态效果","保留成绩并退出游戏"]
 g.text(522 if not g.mobile else 77,756,hints[focus],21,MINT)
 g.text(1165,756,"ASHLINE   /   "+str(ProjectSettings.get_setting("application/config/version")),18,DIM)

func timetable(g):
 cut(g,63,54,1314,702,Color("091724f9"),19,SLATE)
 icon(g,116,112,"junction",GOLD,1.4)
 g.text(154,123,"更多玩法",32,PAPER)
 var n=0
 for col in range(GROUPS.size()):
  var x=103+col*420
  var group=GROUPS[col]
  g.text(x+4,197,group[0],25,GOLD)
  g.box(x,217,385,3,SLATE)
  for row in range(1,group.size()):
   var y=239+(row-1)*120
   var item=group[row]
   var over=hit(g,x,y,386,108,item[1])
   var active=over if g.mouse_focus else g.focus_item==n
   if over and g.mouse_focus:g.focus_item=n
   cut(g,x,y,386,106,Color("2c4251") if active else Color("122633"),11,GOLD if active else SLATE)
   g.box(x+10,y+18,5,70,GOLD if active else Color("426071"))
   g.text(x+34,y+43,item[0],26,GOLD if active else PAPER)
   g.text(x+34,y+80,item[2],20,DIM)
   icon(g,x+351,y+38,"arrow",GOLD if active else DIM)
   n+=1
 button(g,1127,78,202,80,"返回","more",n==g.focus_item and not g.mouse_focus,"back",24)

var medal_art={}
func gallery(g):
 var a=g.achievements
 cut(g,63,54,1314,702,Color("091724fa"),19,SLATE)
 g.text(114,131,"成就手册",34,PAPER)
 g.text(334,128,a.summary(),25,GOLD)
 button(g,1127,78,202,80,"返回","back",false,"back",24)
 var n=0
 for id in a.DEFINITIONS:
  var x=103+(n%3)*420
  var y=190+floori(n/3.)*259
  var got=a.unlocked.has(id)
  var info=a.DEFINITIONS[id]
  var file=a.icon_path(id,got)
  if not medal_art.has(file):medal_art[file]=a.gallery_icon(id,got)
  cut(g,x,y,385,238,Color("1c2d35") if got else Color("10212e"),12,COPPER if got else SLATE)
  g.draw_texture_rect(medal_art[file],Rect2(x+34,y+12,86,129),false)
  g.text(x+153,y+70,info[0],26,GOLD if got else PAPER)
  g.text(x+153,y+113,"已解锁" if got else "未解锁",20,MINT if got else DIM)
  g.box(x+24,y+151,337,2,SLATE)
  g.mid(x+193,y+201,info[1],20,PAPER)
  n+=1
 g.mid(720,728,"独立驾驶完成目标即可解锁，试驾不计入成绩。",20,DIM)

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
 var start="按 A" if g.pad_active else ("点右下角" if g.mobile else "按空格或点击右下角")
 var operate="按 A" if g.pad_active else ("点亮起的熔炉" if g.mobile else "按 2 或点击熔炉")
 if waiting:control_hint=operate+("开炉" if stage==IGNITE else "关炉")
 elif not g.live:control_hint=start+("发车" if stage==READY else "继续")
 elif stage==ACCEL:control_hint="%.1f 秒后自动暂停，练习开炉"%maxf(0,(160-s.t)/20.)
 elif stage==FORGE:control_hint="还差 %d 块，备齐后自动暂停"%(s.route[7]-s.plates())
 else:control_hint="钢板已备齐，等待列车过桥"
 g.mid(720,130,control_hint,23,GOLD)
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
  if g.pad_active:key(g,left+181,cy,"A")
  elif g.mobile:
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
 button(g,x,y-10,214,94,label,"go",not g.live,"pause" if g.live else "play",27)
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
 cut(g,201,59,1038,692,DARK,22,Color(tint,.62))
 icon(g,265,120,"train",tint,1.3)
 g.text(303,128,s.route[0]+"    /    行车记录",24,DIM)
 if g.record_delta:g.mid(744,128,g.record_delta,22,GOLD)
 link(g,1051,86,146,"返回","back","back")
 g.box(252,159,935,2,SLATE)
 var title=["未送达","铜章","银章","金章"][rank]
 g.mid(720,229,title+"   ·   "+("交付完成" if rank else s.reason),40,tint)
 g.mid(720,281,g.next_tip(),24,PAPER)
 var data=[["clock","用时","%.2f s"%(s.t/20.)],["plates","钢板","%d / %d"%[s.plates(),s.route[7]]],["thermo","峰温","%.1f °C"%s.peak],["bolt","用电","%.2f kWh"%(s.used+s.extra_used)]]
 for j in range(4):
  var cx=363+238*j
  cut(g,cx-111,313,220,109,Color("112431"))
  icon(g,cx-41,344,data[j][0],DIM)
  g.mid(cx+13,351,data[j][1],20,DIM)
  g.mid(cx,400,data[j][2],29,tint if j==1 else PAPER)
 var notes=[]
 if s.trips:notes.append("跳闸 %d 次，首次在 %.1f 秒，接头 %d 达到 %d / %d kW"%[s.trips,s.power_log[0][0]/20.,s.power_log[0][1]+1,s.power_log[0][2],s.power_log[0][3]])
 if s.incident:notes.append(s.incident.report() if s.incident.safe else "调度 %02d    ·    %d m 处中止"%[s.incident.bulletin,s.x])
 elif g.ghost.size():notes.append("对手   "+g.rival)
 if notes.is_empty():notes.append("全程未跳闸    ·    "+("尾厢已脱离" if s.lost else "尾厢完好"))
 g.mid(720,457,notes[0],20,DIM)
 g.mid(720,491,notes[1] if notes.size()>1 else g.retry_preservation(),19,MINT)
 button(g,251,519,222,83,"再跑一次","retry",not rank,"play",23)
 button(g,489,519,222,83,"分享挑战码","share",false,"",22)
 button(g,727,519,222,83,"复制行车记录","copy_result",false,"",22)
 button(g,965,519,222,83,"下一条线","next",rank>0,"junction",23)
 link(g,257,611,214,"回库改装","yard","settings")
 if s.incident:link(g,626,611,205,"换调度令","risk","junction")
 elif rank:link(g,626,611,205,"接听电台","radio","signal")
 else:link(g,626,611,205,"新手试驾","learn","book")
 link(g,1005,611,181,"返回主页","home","back")
 g.box(252,682,935,2,SLATE)
 var message=g.note if g.note else g.result_notice
 g.mid(720,725,(message if message else g.retry_preservation() if notes.size()>1 else "分享挑战码，邀请朋友离线竞速")+"    /    "+g.achievements.summary(),20,GOLD if message else DIM)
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
 g.mid(720,597,"两项均可单独练习，不消耗存档物资。",19,DIM)
