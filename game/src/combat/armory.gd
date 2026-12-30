extends RefCounted
const Tech=preload("res://src/combat/research.gd")
const EDGE=Color("38505e")
const PLATE=Color("102631")
const PAINT=Color("e2eced")
const DIM=Color("98afbb")
var row=0
var col=0
var demo=false
var testing_kit=false
var data={}
var note=""
func open(g,sandbox):
 demo=sandbox
 if demo:
  data=Tech.initial()
  data.levels=[3,3,3,3]
  data.body=3
  data.gun=3
 else:data=g.atlas.n.a.tech
 note=""
 row=maxi(0,data.body-1)
 col=1 if demo else 0
 g.live=false
 g.panel="tech"
 g.queue_redraw()
func key(g,k):
 match k:
  KEY_ESCAPE:act(g,"back")
  KEY_H:g.action("bounty")
  KEY_B:act(g,"range")
  KEY_R:act(g,"stock")
  KEY_ENTER,KEY_SPACE:act(g,"install")
  KEY_LEFT:act(g,"node"+str(row*3+posmod(col-1,3)))
  KEY_RIGHT:act(g,"node"+str(row*3+posmod(col+1,3)))
  KEY_UP:act(g,"node"+str(posmod(row-1,4)*3+col))
  KEY_DOWN:act(g,"node"+str(posmod(row+1,4)*3+col))
func act(g,id):
 note=""
 g.queue_redraw()
 if id=="back":
  if demo:g.go_title()
  else:g.atlas.panel(g,"map")
  return
 if id=="range":
  testing_kit=true
  g.practice()
  return
 if id.begins_with("node"):
  var index=int(id.substr(4))
  if index>=0 and index<12:
   row=floori(index/3.0)
   col=index%3
   g.sound(0)
  return
 if id=="stock":
  data.body=0
  data.gun=0
  note="已装回原厂设备，保留研发进度"
 elif id=="install":
  var before=data.levels[row]
  note=Tech.use_node(data,row,col)
  if note:
   g.sound(3)
   return
  note=("研发完成    /    " if before<data.levels[row] else "已装配    /    ")+Tech.label(data)
 else:return
 g.sound(1)
 if not demo and not g.atlas.commit(g):g.atlas.panel(g,"map")
static func mark(g,x,y,i,c):
 var p=Vector2(x,y)
 g.draw_circle(p,27,Color("0a1924"))
 g.draw_arc(p,26,0,TAU,40,Color(c,.46),2)
 match i:
  0:
   g.draw_polyline(PackedVector2Array([p+Vector2(-12,-10),p+Vector2(0,-14),p+Vector2(12,-10),p+Vector2(10,6),p+Vector2(0,15),p+Vector2(-10,6),p+Vector2(-12,-10)]),c,3)
   g.line(x,y-8,x,y+9,c,3)
  1:
   for j in [-1,0,1]:
    var a=x+j*9
    g.line(a-6,y-10,a+1,y,c,3)
    g.line(a+1,y,a-6,y+10,c,3)
  2:
   g.draw_arc(p,13,0,TAU,32,c,3)
   g.line(x-17,y,x+17,y,c,2)
   g.line(x,y-17,x,y+17,c,2)
   g.draw_circle(p,5,c)
  3:
   for j in range(8):
    var v=Vector2.from_angle(j*PI/4)
    g.draw_line(p+v*9,p+v*16,c,5)
   g.draw_arc(p,9,0,TAU,24,c,4)
# Side elevation shared by the blueprint and the in-game turret.
static func weapon(g,i,c):
 var iron=Color("526978")
 var dark=Color("112432")
 var ice=Color("b3c7c8")
 var tube=[149,134,176,188,156][i]
 g.box(-58,41,144,12,dark)
 g.box(-55,43,137,5,iron)
 for j in range(5):g.box(-49+j*27,35,20,9,ice)
 for j in range(2 if i in [2,4] else 1):
  var y=-12-j*17
  g.box(37,y-7,tube,18,dark)
  g.box(44,y-5,tube-9,5,ice)
  g.box(44,y,tube-9,7,iron)
  for k in [0,1,2]:g.box(tube+8+k*7,y-7,3,18,c)
  if i==2:
   g.box(tube+34,y-8,25,19,iron)
   g.box(tube+39,y-5,13,4,ice)
  if i==4:
   g.box(77,y,99,4,c)
   for k in range(6):g.box(80+k*16,y-7,6,18,dark)
 if i in [1,3]:
  var thick=36 if i==1 else 46
  g.box(tube+25,-12-thick*.5,41,thick,dark)
  g.box(tube+26,-10-thick*.5,36,thick-5,iron)
  for k in range(3):g.box(tube+29+k*10,-19,6,19,dark)
  g.box(42,-28,88,32,dark)
  for k in range(8):g.box(47+k*10,-25,7,27,c if k<3 else iron)
 g.box(-88,-39,127,62,dark)
 g.box(-84,-35,118,53,iron)
 g.box(-81,-32,110,5,ice)
 g.box(-102,-28,35,40,dark)
 for j in range(4):g.box(-99,-24+j*9,29,5,c)
 g.box(-58,-43,28,9,ice)
 g.box(-55,-55,20,13,dark)
 g.box(-51,-52,12,6,c)
 g.box(-58,-18,42,28,dark)
 for j in range(5):g.box(-54+j*7,-14,4,19,iron)
 g.draw_circle(Vector2(20,0),37,dark)
 g.draw_circle(Vector2(20,0),31,iron)
 g.draw_circle(Vector2(20,0),23,dark)
 g.draw_arc(Vector2(20,0),18,.4,5.8,28,c,5)
 g.draw_circle(Vector2(20,0),9,ice)
 for j in range(6):
  g.draw_circle(Vector2(20,0)+Vector2.from_angle(j*PI/3)*27,2,ice)
func render(g):
 var c=Tech.COLOR[row+1]
 var level=data.levels[row]
 var known=col<level
 var gun=row+1
 var mouse=g.get_local_mouse_position()
 g.box(0,0,1440,810,g.INK)
 g.text(44,41,"北 境 铁 路    /    "+("独立试验场" if demo else "车站研究所"),17,g.GOLD)
 g.text(42,92,"列车改装",35)
 g.text(270,85,"全部已解锁    ·    演练不写入存档" if demo else "剩余研发点   %d    /    每次成功交付 +2"%data.points,20,g.ICE)
 g.text(1000,42,"当前装备",16,DIM)
 g.text(999,83,Tech.label(data),23,PAINT)
 g.line(43,116,1396,116,EDGE,2)
 for j in range(3):g.mid(338+210*j,163,["Ⅰ   车体改装","Ⅱ   主炮","Ⅲ   车体强化"][j],19,DIM)
 for i in range(4):
  var tint=Tech.COLOR[i+1]
  var y=190+i*117
  g.box(43,y,827,100,Color(tint,.08 if i==row else .026))
  g.box(43,y,4,100,tint)
  mark(g,92,y+50,i,tint)
  g.text(132,y+45,Tech.TYPES[i+1],19,tint)
  g.text(134,y+73,"试制完成" if demo else "进度  %d / 3"%data.levels[i],15,DIM)
  g.line(253,y+50,806,y+50,EDGE,4)
  for j in range(3):
   var x=247+j*210
   var rect=Rect2(x,y+11,182,78)
   var done=j<data.levels[i]
   var sel=i==row and j==col
   var active=done and (data.gun if j==1 else data.body)==i+1
   g.hits.append([rect,"node"+str(i*3+j),"tech"])
   g.draw_rect(rect,Color("243e49") if sel or rect.has_point(mouse) else PLATE)
   g.draw_rect(rect,tint if sel or active else EDGE,false,3 if sel else 1)
   if active:g.box(x+6,y+18,5,63,tint)
   g.mid(x+91,y+44,Tech.NODES[i][j],19,PAINT if done or j==data.levels[i] else DIM)
   var state="已装配" if active else ("已解锁" if done else ("%d 研发点"%Tech.COST[j] if j==data.levels[i] else "未解锁"))
   g.mid(x+91,y+72,state,15,tint if active or not done else DIM)
 g.box(895,142,501,500,PLATE)
 for j in range(19):g.box(907+j*26,150,1,183,Color(EDGE,.47))
 for j in range(8):g.box(905,150+j*26,477,1,Color(EDGE,.47))
 g.text(918,177,"同系主炮  0%d    /    %s"%[gun,Tech.GUNS[gun]],16,c)
 g.draw_set_transform(Vector2(1061,258),0,Vector2.ONE*1.22)
 weapon(g,gun,c)
 g.draw_set_transform(Vector2.ZERO)
 g.line(920,326,1371,326,c,2)
 g.text(920,361,"%.2f kWh / 发     装填 %.2f s     热量 +%d%%"%[Tech.ENERGY[gun],Tech.LOAD[gun]*.05,Tech.HEAT[gun]],17,DIM)
 g.text(918,417,Tech.NODES[row][col],27,c)
 g.text(920,463,Tech.DETAILS[row][col][0],19,PAINT)
 g.text(920,502,Tech.DETAILS[row][col][1],18,DIM)
 var caption="装配主炮" if col==1 else "装配车体"
 if known and (data.gun if col==1 else data.body)==row+1:caption="已装配"
 if not known:caption="研发并装配    ·    %d 点"%Tech.COST[col] if col==level else "需前置技术"
 g.pad(921,548,450,64,caption+"      ↵","install",known or (col==level and data.points>=Tech.COST[col]))
 g.text(45,684,note if note else "方向键或点击浏览，回车确认。车体与主炮可以跨系混搭，强化跟随车体。",18,g.GOLD if note else g.PALE)
 g.pad(45,716,236,56,"恢复原装    R","stock")
 var bits=data.get("relics",0)
 g.text(302,750,["演练不写入存档" if demo else "研发不退点","拦截 +0.25 秒","散热 +20%","拦截 +0.25 秒  ·  散热 +20%"][bits],16,DIM)
 g.pad(584,716,224,56,"首领演练    H","bounty")
 g.pad(831,716,270,56,"试射当前装备    B","range",true)
 g.pad(1125,716,270,56,"返回    Esc","back")
