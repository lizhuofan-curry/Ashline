extends RefCounted
# Distances are metres. The city buildings and near platform have different
# parallax factors. The loading bay stays pinned to the rail plane.
const INK=Color("101b26")
const RIM=Color("647882")
const LIGHT=Color("ffd98a")
const TINT=[Color("eab45a"),Color("87dbea"),Color("f29454"),Color("a6c6de"),Color("8dd7b8"),Color("ed997b"),Color("ffe3ac")]
const LANDMARK=["北港起重机","冰湖木屋","灰井精炼厂","石脊钟楼","雾岭风场","残桥桁架","晨星灯塔"]
const DISTRICTS=["针叶林","废弃钢厂","深切峡谷","隧道"]
const LOAD_TIME=2.8
var origin=0
var destination=0
var event=-1
var dock=0.0
var unloading=false
var exit_screen=""
var clock=0.0
var retreat_tick=-1
var retreat_origin=0.0
func setup(g):
 var n=g.atlas.n
 retreat_tick=-1
 origin=n.a.city
 destination=n.trip.dest
 event=n.trip.event
 dock=0.0 if g.motion else LOAD_TIME
 unloading=false
 clock=0
 exit_screen=""
func tick(g,delta):
 if g.panel=="net_dock" or (g.panel=="freight" and not g.s.t and not g.live and not g.freight.f.reason):
  var dt=minf(delta,.1)
  if dock<LOAD_TIME:
   dock=minf(LOAD_TIME,dock+dt)
   clock+=dt
   g.queue_redraw()
  if unloading and dock>=LOAD_TIME:finish(g)
func finish(g):
 unloading=false
 g.panel=exit_screen
 g.queue_redraw()
func location(s):
 var p=s.x/s.route[5]
 if p<.13:return LANDMARK[origin]
 if p<.36 and event==0 and retreat_tick<0:return "黑旗列车追击"
 if p<.39:return DISTRICTS[0]
 if p<.54:return DISTRICTS[1]
 if p<.69:return DISTRICTS[3]
 if p<.85:return DISTRICTS[2]
 return LANDMARK[destination]
static func poly(g,pts,col):
 g.draw_colored_polygon(PackedVector2Array(pts),col)
static func bulb(g,x,y,c,r=22):
 g.world.glow(g,x,y,r*1.3,r,Color(c,.68))
 g.box(x-3,y-2,6,4,c)
static func truss(g,x,y,w,h,c):
 g.box(x,y,w,5,c)
 g.box(x,y+h,w,5,c)
 var count=maxi(1,roundi(w/35))
 for i in range(count):
  var a=x+w*i/count
  var b=x+w*(i+1)/count
  g.line(a,y+2,b,y+h+2,c,4)
  g.line(a,y+h+2,b,y+2,c,4)
static func tree(g,x,y,h,c):
 g.box(x-h*.027,y-h*.54,h*.055,h*.54,c)
 for j in range(4):
  var w=h*(.105+j*.034)
  var top=y-h+h*.146*j
  poly(g,[Vector2(x,top),Vector2(x+w,top+h*.37),Vector2(x,top+h*.33),Vector2(x-w,top+h*.37)],c)
static func works(g,x,y,h,c,accent):
 g.box(x,y-h,145,h,c)
 g.box(x-4,y-h,153,6,accent)
 for j in range(4):
  g.box(x+8+j*35,y-h+8,4,h-8,c.lightened(.14))
  for k in range(3):
   g.box(x+16+j*35,y-h+17+20*k,18,10,INK)
   if (j*3+k)%4!=1:g.box(x+17+j*35,y-h+18+20*k,14,7,Color(LIGHT,.6))
 for j in range(3):g.box(x+20+j*41,y-h-15,17,15,c)
func skyline(g,city,offset,t):
 if absf(offset)>1720:return
 var color=TINT[city]
 var metal=INK.lerp(color,.16)
 for j in range(11):
  var x=offset-90+j*158
  var h=104+posmod(59*j+city*47,97)
  if city in [1,4]:
   for k in range(3):tree(g,x+49*k,404,h*(1+k*.13),metal)
  else:works(g,x,427,h,metal,metal.lightened(.21))
 for i in range(3):
  var x=offset+176+i*523
  if x< -350 or x>1740:continue
  match city:
   0:
    g.line(x-72,380,x,196,INK,15)
    g.line(x+66,380,x,196,INK,15)
    g.box(x-9,119,18,223,INK)
    truss(g,x-118,177,330,21,INK)
    g.line(x-108,175,x,120,INK,3)
    g.line(x,120,x+204,175,INK,3)
    g.box(x+11,196,45,27,metal)
    g.box(x+17,202,32,11,color)
    g.box(x+139,199,2,57,INK)
    g.box(x+120,255,41,25,color)
    bulb(g,x,119,g.RED)
   1:
    g.box(x-77,242,182,143,Color("453b37"))
    for k in range(14):g.box(x-77,248+k*10,182,3,Color("67554c"))
    g.box(x+56,168,19,75,INK)
    poly(g,[Vector2(x-100,249),Vector2(x+12,158),Vector2(x+127,249)],Color("182b3b"))
    for k in [-1,1]:g.line(x+12,158,x+12+k*115,248,Color("d1e5ef"),10)
    for k in range(4):
     g.box(x-63+42*k,265,30,36,INK)
     g.box(x-59+42*k,269,22,27,LIGHT)
     g.box(x-49+42*k,269,2,27,INK)
     bulb(g,x-48+42*k,281,LIGHT,38)
   2:
    for k in range(3):
     var y=132+k*32
     var px=x+k*63
     g.box(px,y,35,225,INK)
     for q in range(4):g.box(px,y+q*26,35,12,Color("9d4932"))
     g.box(px-4,y,43,6,color)
     for q in range(13):
      var age=fposmod(q*.077+t*.13,1)
      g.world.glow(g,px+17-age*113,y-14-age*85,37+age*52,30+age*42,Color(.08,.12,.16,.48*(1-age)))
     bulb(g,px+16,y,color,32)
   3:
    g.box(x-45,163,90,204,INK)
    g.box(x-36,164,72,196,metal)
    poly(g,[Vector2(x-55,168),Vector2(x,95),Vector2(x+55,168)],INK)
    g.draw_circle(Vector2(x,215),31,LIGHT)
    for j in range(12):
     var v=Vector2.from_angle(j*TAU/12)
     g.draw_line(Vector2(x,215)+v*24,Vector2(x,215)+v*29,INK,2)
    g.line(x,215,x+16,207,INK,4)
    g.line(x,215,x-7,193,INK,3)
    truss(g,x-86,257,172,13,INK)
   4:
    var center=Vector2(x,195+i*12)
    g.line(x,395,x,center.y,INK,11)
    for j in range(3):
     var dir=Vector2.from_angle(t*.61+j*TAU/3+i*.45)
     poly(g,[center,center+dir*35+dir.orthogonal()*11,center+dir*106,center-dir.orthogonal()*5],Color("bed3cb"))
    g.draw_circle(center,11,INK)
    bulb(g,x,center.y,g.RED)
   5:
    for k in range(6):
     var px=x-135+k*51
     g.line(px,311,px+51,186+24*absf(k-2),INK,8)
     g.line(px+51,186+24*absf(k-2),px+51,311,INK,8)
     g.line(px,186+24*absf(k-3),px+51,186+24*absf(k-2),INK,8)
    truss(g,x-135,311,306,18,INK)
    g.line(x-135,243,x-156,273,INK,6)
    bulb(g,x-134,257,g.RED)
   6:
    poly(g,[Vector2(x-56,385),Vector2(x-26,174),Vector2(x+26,174),Vector2(x+56,385)],Color("d9d9bd"))
    for k in range(3):g.box(x-34-5*k,204+k*52,68+10*k,22,Color("ae443b"))
    g.box(x-37,134,74,45,INK)
    g.box(x-28,141,56,27,LIGHT)
    poly(g,[Vector2(x-47,134),Vector2(x,105),Vector2(x+47,134)],INK)
    g.box(x-46,177,92,8,INK)
    var dx=460*cos(t*.55+i)
    if absf(dx)>5:
     g.draw_polygon(PackedVector2Array([Vector2(x,153),Vector2(x+dx,98),Vector2(x+dx,197)]),PackedColorArray([Color(1,.85,.55,.52),Color(1,.85,.55,0),Color(1,.85,.55,0)]))
    bulb(g,x,154,LIGHT,98)
func platform(g,city,x):
 if absf(x)>1670:return
 var c=TINT[city]
 g.box(x-81,420,1602,75,Color("1b2a36"))
 g.box(x-81,423,1602,8,c)
 for j in range(9):
  var px=x+j*191
  g.box(px,262,13,158,INK)
  g.line(px+7,302,px-42,259,INK,7)
  g.line(px+7,302,px+56,259,INK,7)
  g.box(px+37,264,91,5,LIGHT)
  g.world.glow(g,px+83,267,77,33,Color(LIGHT,.46))
  for k in range(6):g.box(px+k*31,448,22,6,RIM)
 truss(g,x-82,239,1636,19,INK)
 g.box(x-82,237,1636,5,c)
 var sx=x+424
 g.box(sx,179,262,65,INK)
 g.draw_rect(Rect2(sx+4,183,254,57),c,false,2)
 g.text(sx+18,220,"0"+str(city+1),19,c)
 g.mid(sx+157,221,g.atlas.n.CITIES[city]+"  站",27,Color.WHITE)
 for k in range(4):
  var dx=x+795+k*138
  g.box(dx,328,115,88,Color("6d4e32"))
  for j in range(6):g.box(dx+5+j*18,331,5,81,Color("91734d"))
  g.box(dx,354,115,6,INK)
func hoist(g,scale):
 var f=g.freight.f
 var slot=0
 for i in range(f.cars.size()):
  if f.cars[i][0]==0:
   slot=i
   break
 var bay=1390-(158+350*(f.cars.size()-slot))*scale
 var deck=495-190*scale
 var u=clampf(dock/LOAD_TIME,0,1)
 if not unloading:u=1-u
 var dx=175 if bay<800 else -175
 var x=bay+dx*smoothstep(.38,.85,u)
 var y=lerpf(deck,201,smoothstep(.06,.49,u))+39*smoothstep(.86,1,u)
 var width=90*scale
 var h=51*scale
 var y0=123
 truss(g,bay-215,y0,430,17,INK)
 g.box(x-32,y0+15,64,14,Color("ca933f"))
 for side in [-1,1]:
  g.line(x+side*19,151,x+side*width*.39,y-h,INK,2)
 g.box(x-width*.5-3,y-h-3,width+6,h+6,INK)
 g.box(x-width*.5,y-h,width,h,Color("ce8640"))
 for j in range(7):g.box(x-width*.47+j*width*.14,y-h+3,scale*5,h-6,Color("865029"))
 g.box(x-width*.5,y-h+5,width,3,LIGHT)
 g.box(x-12,y-h*.68,24,13,INK)
 g.box(x-8,y-h*.68+5,15,3,LIGHT)

func chase_x(s,p):
 # The pursuer closes the gap before the rail junction, then peels away.
 var u=(p-.28)*s.route[5]
 if u<0:return 960+u*9.5
 return 960-u*7.8
func pursuit(g,travel,p,t):
 var shake=g.freight.motion.offset if g.motion and g.freight.duel!=null else Vector2.ZERO
 var nose=g.freight.duel.nose() if g.freight.duel!=null else chase_x(g.s,p)
 if retreat_tick>=0:nose=retreat_origin-(g.s.t-retreat_tick)*17.0
 var y=307
 var scale=.61
 if nose< -140:return
 for k in range(10):
  var x=k*176-fposmod(travel*13,176)-176
  g.box(x,y,177,12,INK)
  g.box(x,y,177,3,RIM)
  g.line(x,y+8,x+95,y+121,INK,9)
  g.line(x+175,y+8,x+95,y+121,INK,9)
 var distance=travel+(nose-960)/(24*scale)
 for j in range(3):
  var x=nose-(317+j*348)*scale
  if x< -210:continue
  g.draw_set_transform(shake+Vector2(x,y-495*scale),0,Vector2.ONE*scale)
  g.wheels(0,distance)
  g.draw_texture_rect_region(g.CARS,Rect2(0,296,317,154),g.ATLAS[3 if j==0 else 0],Color("c8817d"))
  g.box(15,371,156,51,Color("15141a"))
  for i in range(5):g.line(23+i*30,411,44+i*30,382,Color("ad3b2a"),9)
  g.box(300,431,51,11,INK)
  if j==0:
   g.box(53,250,5,57,INK)
   poly(g,[Vector2(54,250),Vector2(-53,253+sin(t*6)*8),Vector2(-34,269),Vector2(-51,296),Vector2(54,293)],Color("110f1a"))
   g.line(-17,261,32,284,g.RED,6)
   g.line(29,261,-13,284,g.RED,6)
   bulb(g,269,390,g.RED,91)
   bulb(g,236,304,g.RED,56)
  g.draw_set_transform(shake)
  var d=g.freight.duel
  if g.atlas.n.trip.get("boss",0):
   var id=g.atlas.n.trip.boss
   preload("res://src/combat/bounty.gd").armor(g,x+96,238,id,j,t,d!=null and d.hp[j]>0,d.stage if d!=null else 2)
func corridor(g,travel,scale,t):
 var p=travel/g.s.route[5]
 var city=origin if p<.5 else destination
 var step=travel if p<.5 else travel-g.s.route[5]-12
 var drift=-step*24*scale
 if p<.72:
  for j in range(32):
   var x=j*59-fposmod(travel*4,59)-120
   var id=floori(travel*4/59)+j
   if absf(travel+(x-715)/4-.238*g.s.route[5])>.167*g.s.route[5]:continue
   tree(g,x,478,150+sin(id*71.3)*76,Color("224047"))
  for j in range(19):
   var x=j*108-fposmod(travel*9,108)-120
   var id=floori(travel*9/108)+j
   if absf(travel+(x-715)/9-.238*g.s.route[5])>.167*g.s.route[5]:continue
   tree(g,x,496,215+cos(id*9.1)*98,Color("122b32"))
 if p>.18 and p<.77:
  for j in range(9):
   var x=j*232-fposmod(travel*7,232)-220
   var k=floori(travel*7/232)+j
   if absf(travel+(x-715)/7-.47*g.s.route[5])>.108*g.s.route[5]:continue
   var h=152+66*sin(k*2.1)
   works(g,x,490,h,Color("423336"),Color("886154"))
   g.box(x+30,454-h,27,36,INK)
   g.line(x+45,454-h,x+10,399-h,INK,18)
   truss(g,x+144,521-h,84,14,INK)
   g.line(x+185,524-h,x+185,490,INK,6)
   g.line(x+60,429-h,x+68,449-h,g.RED,4)
 if p>.35:
  for layer in range(2):
   var speed=3+4*layer
   for j in range(10):
    var x=j*202-fposmod(travel*speed,202)-224
    var k=floori(travel*speed/202)+j
    if absf(travel+(x-715)/speed-.785*g.s.route[5])>g.s.route[5]*.117:continue
    # Largest detail offset is 144 px. Keep every ledge above the rail at y=495.
    var y=245+layer*34+sin(k*3.81)*60
    var c=[Color("754f51"),Color("403848")][layer]
    var ridge=Vector2(x+58+29*cos(k*6.71),y)
    var shelf=Vector2(x+134,y+31+23*sin(k*2.49))
    var foot=Vector2(x+19,495)
    var bend=Vector2(x+89,y+107)
    var edge=Vector2(x+182,y+95)
    poly(g,[Vector2(x-42,495),Vector2(x,y+72),ridge,shelf,edge,Vector2(x+242,495)],c)
    poly(g,[Vector2(x-42,495),Vector2(x,y+72),ridge,bend,foot],c.lightened(.12))
    poly(g,[ridge,shelf,bend],c.lightened(.055))
    poly(g,[shelf,edge,Vector2(x+242,495),Vector2(x+133,495)],c.darkened(.24))
    for r in range(8):
     var start=Vector2(x+7,y+74+r*9+sin(k*9+r*7)*7)
     var end=start+Vector2(57+43*cos(k*5+r*11),-18)
     g.line(start.x,start.y,end.x,end.y,c.darkened(.29),2+r%3)
    var peak=ridge.lerp(shelf,.63)
    poly(g,[ridge.lerp(Vector2(x,y+72),.4),ridge,peak,ridge+Vector2(4,9)],Color("e2bbab"))
 if absf(step)<188:
  skyline(g,city,-step*9.5,t)
  platform(g,city,drift)
 if event==0 and p<.45 and g.freight.duel==null and g.atlas.n.choice!=2:pursuit(g,travel,p,t)
 # Side cutaway inside a tunnel, with independent portals at both ends.
 var enter=1390+(.52*g.s.route[5]-travel)*24*scale
 var leave=1390+(.65*g.s.route[5]-travel)*24*scale
 if enter<1440 and leave>0:
  g.box(enter,0,leave-enter,495,Color("0a111b"))
  for i in range(ceili((leave-enter)/174.0)):
   var x=enter+i*174
   if x< -180 or x>1440:continue
   g.box(x+6,65,160,429,Color("16232e"))
   for j in range(15):g.box(x+6,78+j*29,161,2,Color("0c1922"))
   g.box(x+9,105,6,389,RIM)
   g.line(x+9,172,x+90,81,INK,17)
   for k in range(3):g.box(x+1,219+k*11,174,5,Color("704637"))
   g.box(x+39,174,91,7,LIGHT)
   g.world.glow(g,x+84,177,110,108,Color(1,.58,.17,.6))
   bulb(g,x+84,248,g.ICE,40)
  for x in [enter,leave]:
   g.box(x-13,0,26,495,INK)
   for j in range(18):g.line(x-11,15+j*27,x+11,2+j*27,LIGHT,6)
 if g.freight.duel!=null or (retreat_tick>=0 and g.s.t-retreat_tick<90):pursuit(g,travel,p,t)
func render_stop(g):
 var f=g.freight.f
 var scale=minf(1.0,1360.0/(350*(f.cars.size()+1)))
 var travel=g.s.x
 g.scenery(travel,travel*scale,g.s.t*.05)
 corridor(g,travel,scale,clock)
 g.freight.consist(g,scale,travel)
 hoist(g,scale)
 g.box(0,0,1440,93,Color(g.INK,.96))
 g.text(46,57,"到站    /    "+g.atlas.n.CITIES[destination]+"    ·    "+LANDMARK[destination],27,g.GOLD)
 g.text(1100,56,"列车停稳    ·    0.0 m/s",20,g.ICE)
 g.box(0,557,1440,253,g.INK)
 g.text(56,623,"卸货    /    %d 吨"%f.payload,27,Color.WHITE)
 g.text(56,677,g.atlas.n.a.report,20,g.PALE)
 g.box(56,725,991,7,Color("364c59"))
 g.box(56,725,991*dock/LOAD_TIME,7,g.ICE)
 g.pad(1119,683,260,61,"查看结算    ↵","skip",true)
