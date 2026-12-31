extends RefCounted
const STEEL=Color("1d3341")
const LINE=Color("415663")
static func scorch(g,x,y,state,t):
 var a=t if g.motion else 0.0
 g.box(x-53,y-26,108,65,Color("11191dcc"))
 for i in range(6):
  var q=x-49+17*i
  g.line(q,y+29,q+15,y-18,Color("633e31"),6)
 if state>=3:
  g.line(x-31,y-19,x+31,y+28,g.RED,6)
  g.line(x-31,y+28,x+31,y-19,g.RED,6)
  return
 var drift=clampf(g.s.v+g.s.wind,6,36)
 for i in range(28):
  var u=fposmod(a*.67+i*.171,1.0)
  var p=Vector2(x-2.7*drift*u*u+28*sin(i*7+a*2),y-15-114*u)
  g.draw_circle(p,8+u*20,Color(.11,.12,.15,.43*(1-u)))
 if state==2:
  g.world.glow(g,x,y-16,151,130,Color(1,.28,.03,.89))
  for j in range(3):
   var color=[Color("fa3a0e"),Color("ff8b13"),Color("ffe897")][j]
   for i in range(62):
    var u=fposmod(i*.618+a*(1.36+.22*sin(i*17)),1.0)
    var dx=(38-j*7)*sin(i*42.3+j*2.5)+sin(10*u+i)*6-u*u*drift
    var dy=22-u*(101-29*j)*(1+.27*cos(i*3.6))
    g.draw_circle(Vector2(x+dx,y+dy),2+11*(1-u),Color(color,.81*(1-u*u)))
 for i in range(18):
  var u=fposmod(a*1.5+i*.327,1.0)
  var p=Vector2(x+sin(i*2.35)*u*70-u*u*drift,y+u*u*64-u*(180 if state==2 else 113))
  g.draw_line(p,p+Vector2(3,5),g.GOLD if i%2 or state==2 else g.ICE,1.8)
static func release_view(g,ui):
 var f=g.freight.f
 var n=ui.cut_count
 var next=f.preview(n) if n<f.cars.size() else null
 var occupied=ui.n.watch.occupied(n)
 var ok=not occupied and next!=null and next.payload>=f.TARGET[f.map]
 g.draw_texture_rect(g.SCENERY[f.map],Rect2(0,0,1440,810),false,Color(.34,.38,.43))
 g.box(0,0,1440,125,g.INK)
 g.text(45,44,"紧 急 解 挂    /    行 车 暂 停",18,g.RED)
 g.text(44,93,"放弃尾部 %d 节"%n,32)
 g.pad(859,42,239,56,"1    尾厢一节","tail1",n==1)
 g.pad(1116,42,273,56,"2    尾厢两节","tail2",n==2)
 var width=minf(252,1330.0/(f.cars.size()+1))
 var start=(1440-width*(f.cars.size()+1))/2
 var lost=[]
 for i in range(f.cars.size()+1):
  var x=start+i*width
  var cut=i<n and i<f.cars.size()
  if cut:lost.append(f.KIND[f.kind(i)])
  g.freight.vehicle(g,i,Vector2(x+8,347),width*.9/317,0,false)
  if cut:g.box(x,154,width,216,Color(.96,.21,.08,.21))
  g.mid(x+width*.5,191,("舍弃    " if cut else "")+f.KIND[f.kind(i)],18,g.RED if cut else g.PALE)
  if i==n:g.line(x,146,x,372,g.RED,4)
 g.box(0,373,1440,437,g.INK)
 g.text(48,426,"将失去    /    "+"、".join(lost),23,g.RED)
 if next:
  var stats=[["质量","%.0f t",f.mass,next.mass],["可交货物","%d t",f.payload,next.payload],["剩余电量","%.2f kWh",g.s.remaining(),next.train.remaining()],["停车距离","%.1f m",f.stopping(),next.stopping()],["可用功率","%.0f kW",f.available,next.available]]
  for i in range(5):
   var x=48+i*269
   var v=stats[i]
   g.text(x,487,v[0],17,g.PALE)
   g.text(x,523,v[1]%v[2],20,g.PALE)
   g.text(x,570,"→  "+v[1]%v[3],23,g.ICE)
  g.text(48,620,"解挂瞬间车速 %.1f m/s 不变    ·    %s    ·    补购共需 %d 零件"%[g.s.v,"保留装甲防护" if next.shield else "无装甲防护",n*3],18,g.PALE)
 g.line(47,650,1393,650,LINE,2)
 g.text(48,698,"尾部仍有乘员或派工，从乘员调度召回并等待撤离" if occupied else "到站后将失去这些车厢。后续使用须在车站补购。" if ok else "禁止解挂    /    须保留挂车和至少 %d 吨货物"%f.TARGET[f.map],20,g.GOLD if ok else g.RED)
 g.text(48,745,"每段限一次    ·    重试本段可恢复出发编组",17,g.PALE)
 g.pad(806,694,244,61,"取消    Esc","back")
 if ok:g.pad(1071,694,320,61,"确认脱钩    回车","detach",true)
 else:g.mid(1225,731,"无法脱钩",21,g.RED)
static func depot(g,ui):
 var n=ui.n
 var a=n.a
 g.text(47,166,"车站检修库    /    按车型整备",27,g.GOLD)
 g.text(953,166,"携带零件   %d    ·    不消耗天数"%a.parts,20,g.ICE)
 for k in range(6):
  var y=200+75*k
  var row=a.fleet[k]
  var price=n.Fleet.Damage.bill(a.fleet,k)
  g.box(45,y,1350,65,STEEL)
  g.text(67,y+41,"0%d    %s"%[k+1,n.Fleet.KIND[k]],21)
  g.text(315,y+41,"受损 %d      /      已拆件 %d      /      缺失 %d"%[row.count(1),row.count(3),row.count(4)],18,g.RED if price else g.PALE)
  if price:g.pad(1035,y+10,335,45,"%d    整备全部    ·    %d 零件"%[k+1,price],"restore"+str(k),price<=a.parts)
  else:g.mid(1203,y+41,"无需整备",18,g.ICE)
 g.text(47,693,ui.note if ui.note else "维修 1 零件    /    恢复拆件 2 零件    /    补购 3 零件。整备后立即存档。",18,g.GOLD)
 g.text(47,749,"同类车厢从机车向后编号。换图或读取蓝图仍会保留损伤和缺车记录。",17,g.PALE)
 g.pad(1087,717,307,54,"返回路网    Esc","back")
