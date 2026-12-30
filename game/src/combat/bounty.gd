extends RefCounted
const Tech=preload("res://src/combat/research.gd")
const IRON=Color("ff7842")
const ARC=Color("67eaff")
const INK=Color("09131e")
const RIM=Color("8295a2")
const FACE=Color("354454")
static func armor(g,x,y,id,part,t,online,phase):
 var c=IRON if id==1 else ARC
 if not online:c=RIM
 var plate=Color("4d3836") if id==1 else Color("203d51")
 g.box(x-86,y-42,171,8,INK)
 g.box(x-82,y-42,163,2,RIM)
 for i in range(5):
  var a=x-85+i*34
  g.box(a,y+16,32,14,INK)
  g.box(a+1,y+17,30,10,plate)
  g.line(a+5,y+24,a+11,y+18,c,3)
  g.box(a+25,y+19,3,3,RIM)
 for sign_x in [-1,1]:
  var a=x+sign_x*60
  g.box(a-23,y-31,46,46,INK)
  g.box(a-21,y-29,42,42,plate)
  g.box(a-21,y-29,42,3,RIM)
  for k in range(4):
   g.box(a-16,y-21+k*8,32,5,INK)
   g.box(a-15,y-20+k*8,26,2,c if k==0 or phase==3 else FACE)
 if part==1:
  g.box(x-40,y-48,80,63,INK)
  if id==1:
   for dy in [-9,9]:
    var p=Vector2(x,y-28+dy)
    var q=p+Vector2(81,20)
    g.draw_line(p,q,INK,15)
    g.draw_line(p,q,RIM,9)
    g.draw_line(p,q,FACE,5)
    g.draw_line(q-Vector2(15,4),q,c,8)
   for r in [26,21,15,8]:g.draw_circle(Vector2(x,y-25),r,{26:INK,21:FACE,15:INK,8:c}[r])
  else:
   for k in range(3):
    var a=x-26+26*k
    g.box(a-7,y-56+abs(k-1)*12,14,63-abs(k-1)*12,INK)
    for j in range(5):g.box(a-10,y-44+abs(k-1)*12+j*8,20,4,c if j%2==0 else RIM)
    g.draw_circle(Vector2(a,y-48+abs(k-1)*12),5,c)
   if online:
    g.draw_polyline(PackedVector2Array([Vector2(x-26,y-36),Vector2(x-11,y-56+6*sin(t*16)),Vector2(x,y-48),Vector2(x+16,y-28),Vector2(x+26,y-36)]),c,2)
 elif part==2:
  for k in [-1,0,1]:
   g.box(x+k*24-12,y-35,23,51,INK)
   for h in range(6):g.box(x+k*24-8,y-30+h*7,15,5,c if h>0 else FACE)
  g.box(x-39,y-37,78,5,RIM)
 else:
  var center=Vector2(x,y-10)
  for r in [34,30,26,15,8]:
   g.draw_circle(center,r,{34:INK,30:RIM,26:INK,15:c,8:Color.WHITE}[r])
  for k in range(8):
   var start=k*PI/4+t
   g.draw_arc(center,21,start,start+.48,6,c,4)
  if phase==1:
   for j in range(3):g.draw_arc(center,48+4*j,-PI*.92,PI*.92,44,Color(c,.48-j*.11),2)
  if phase==3:g.world.glow(g,x,y-10,152,105,IRON)
 if online:g.world.glow(g,x,y-9,97,66,Color(c,.39))
static func render(g):
 g.box(0,0,1440,810,INK)
 g.text(54,52,"北 境 铁 路     /     黑 旗 档 案      16",17,g.GOLD)
 g.text(51,112,"首领演练",39)
 g.text(316,106,"先摧毁护盾机，再击破核心。核心半血后进入过载，双方火力提升。",20,g.PALE)
 g.pad(1193,56,194,54,"返回    Esc","back")
 for id in [1,2]:
  var x=52+(id-1)*682
  var c=IRON if id==1 else ARC
  g.box(x,153,652,537,Color("122431"))
  g.draw_texture_rect(g.SCENERY[id-1],Rect2(x,153,652,256),false)
  g.box(x,153,652,256,Color(INK,.43))
  g.box(x,153,652,4,c)
  g.box(x+19,174,326,48,INK)
  g.text(x+37,206,"0%d    /    "%id+Tech.BOSSES[id]+("    ·    装甲列车" if id==1 else "    ·    移动要塞"),20,c)
  g.box(x,380,652,29,INK)
  for j in range(27):g.box(x+j*24,386,16,6,FACE)
  g.box(x,380,652,3,RIM)
  for j in range(3):
   var a=x+555-j*211
   g.draw_set_transform(Vector2(a-97,78),0,Vector2(.61,.61))
   g.wheels(0,0)
   g.draw_set_transform(Vector2.ZERO)
   g.draw_texture_rect_region(g.CARS,Rect2(a-97,259,194,94),g.ATLAS[3 if j==0 else 0],Color("efa990") if id==1 else Color("98cee8"))
   armor(g,a,312,id,j,0,true,1)
  g.text(x+31,451,"双发齐射    /    灰烬桥" if id==1 else "电弧脉冲    /    断脊岭",23,c)
  g.text(x+31,491,"两炮相隔 0.65 秒。首发前 0.4 秒内按 K 连挡两发。" if id==1 else "电弧穿透拦截。按 2 滑行满 0.6 秒，放电后按 1 恢复牵引。",18,g.PALE)
  g.text(x+31,524,"击毁双联炮，阻止后续追射。" if id==1 else "未隔离会损失最多 1.5 kWh，炮温上升 38 个百分点。",18,g.PALE)
  g.line(x+30,548,x+621,548,FACE)
  g.text(x+31,585,"首胜交付    /    "+Tech.RELICS[id]+"    ·    "+Tech.REWARDS[id],18,g.GOLD)
  g.pad(x+30,610,592,56,str(id)+"      挑战"+Tech.BOSSES[id],"boss"+str(id),false,c)
 g.text(54,748,("当前装备    /    "+Tech.label(g.lab.data)) if g.from_lab else "原装演练    /    可在改装台按 H 试用其他装备",19,g.ICE)
 g.text(762,748,"演练不存档    ·    开放铁路遇黑旗按 4，击破并交付才有奖励",18,g.PALE)
