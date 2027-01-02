extends RefCounted
const IRON=Color("0e1720")
const RUST=Color("8e5e3a")
const BRASS=Color("ffce80")
const JACKETS=[Color("ebad49"),Color("689cca"),Color("e2693e"),Color("dbe8e5"),Color("62c3b1")]
# Same scale as the sleepers. The crosshead slides along y=472 and the
# connecting rod retains its length by solving the slider-crank constraint.
static func hardware(g,x,dist):
 var angle=dist*24.0/22.0
 var offset=Vector2.from_angle(angle)*11.0
 var pin=Vector2(x+221,472)+offset
 var slide=Vector2(pin.x-sqrt(74.0*74.0-offset.y*offset.y),472)
 g.box(x+88,464,45,18,IRON)
 g.box(x+92,467,38,10,Color("795135"))
 g.box(x+92,468,38,2,BRASS)
 for i in [94,123]:g.box(x+i,464,5,18,Color("abbaaf"))
 g.line(x+130,472,slide.x,472,Color("ced5cf"),5)
 g.box(slide.x-6,466,12,12,IRON)
 g.draw_line(slide,pin,IRON,9,true)
 g.draw_line(slide,pin,Color("b68052"),6,true)
 g.draw_line(slide-Vector2(0,2),pin-Vector2(0,2),BRASS,1.5,true)
 for joint in [pin,slide]:
  g.draw_circle(joint,5.5,IRON)
  g.draw_circle(joint,3.2,BRASS)
static func furnace(g,x,t):
 if not g.motion:t=0.
 var powered=g.s.heat and g.s.supply(1)
 var level=g.ride.embers
 if not powered and level<.012:return
 var core=maxf(level,.33 if powered else 0.0)
 var flicker=.93+.07*sin(32*t)
 g.world.glow(g,x+158,411,136,118,Color(1,.28,.022,core*.92*flicker))
 g.box(x+127,424,63,6,Color(1,.35,.04,core))
 for k in range(24):
  var px=x+129+k*2.53
  var v=sin(k*.7+t*14)+sin(k*2.2-t*22)*.6+sin(k*.51-t*9)
  var h=(3.0+(29+v*5)*core)*(1 if powered else .18)
  var col=Color(1,.32+.14*core,.02,clampf(core*2.0,0,1))
  g.box(px,428-h,3,h,col)
  g.box(px,428-h*.59,3,h*.59,Color(1,.72,.09,core))
  g.box(px,428-h*.27,3,h*.27,Color(1,1,.78,core))
 if not powered:return
 # Exhaust follows relative airflow. Increasing the headwind elongates the plume.
 var wind=g.s.v+g.s.wind
 for j in range(50 if g.motion else 8):
  var age=fposmod(j*.618+t*(.52+.08*sin(j*2.2)),1.0)
  var drift=wind*8.3*age*age
  var span=4+age*22
  var sx=x+158-drift+sin(j*1.27+age*4)*span
  var sy=270-142*age+cos(j*4.36)*span
  var color=Color("65717c").lerp(Color("19212c"),1.0-age)
  var radius=13+age*53
  g.world.glow(g,sx,sy,radius,radius,Color(color,.48*(1-age)*core))
  if j%2==0:
   var u=fposmod(j*.31+t*.89,1.0)
   var p=Vector2(x+158-u*u*wind*6+sin(j*4)*16*u,269-u*(116+sin(j*2.9)*42))
   g.draw_line(p,p+Vector2(u*6,4),Color(BRASS,1-u*u),2.2)
 g.world.glow(g,x+158,268,43,34,Color(1,.33,.03,.74*core))
static func coolant(g,x,t):
 var active=g.s.pump and g.s.supply(2)
 for j in range(2):
  var tx=x+104+j*108
  var spin=clampf(g.ride.rpm/4.,0.,1.)
  if active or spin>.01:
   g.world.glow(g,tx,394,78,85,Color(.18,.86,1,.12+.32*spin))
   for k in range(14 if g.motion else 0):
    var at=Vector2(tx+sin(k*6.7+t*3)*24,411-fposmod(t*39+k*14.3,43))
    g.draw_circle(at,1.2+(k%3)*.52,Color("c4ffff"))
  var at=Vector2(tx,422)
  g.draw_circle(at,9.2,IRON)
  g.draw_arc(at,9.5,0,TAU,22,RUST,2,true)
  for k in range(5):
   var direction=Vector2.from_angle(k*TAU/5+g.ride.shaft+g.ride.rpm*TAU*g.phase)
   g.draw_line(at+direction*1.5,at+direction*8,BRASS if not active else g.ICE,2,true)
  g.draw_circle(at,2.5,BRASS)

# Side-on articulated figures. The feet alternate support while patrolling,
# then stop at the console. No crew are drawn for absent or deceased members.
static func person(g,x,y,id,t,walking,face,work):
 var beat=t*8.2+id
 var stride=sin(beat)*walking
 var lift=absf(cos(beat))*walking
 var lean=(2.0+sin(beat*.45))*work*face
 var hip=Vector2(x,y-12-lift)
 var neck=hip+Vector2(lean,-12)
 var jacket=JACKETS[id]
 for side in [-1,1]:
  var foot=Vector2(x+side*(3+stride*5)*face,y-1-maxf(0,side*cos(beat))*3*walking)
  var knee=hip.lerp(foot,.52)+Vector2(face*(1+lift*2),0)
  var c=Color("28384a") if side==1 else IRON
  g.draw_line(hip,knee,c,5)
  g.draw_line(knee,foot,c,4)
  g.box(foot.x-3+face,foot.y-2,7,3,IRON)
 var ox=neck.x
 var oy=neck.y
 g.box(ox-6,oy-1,12,14,IRON)
 g.box(ox-5,oy,10,11,jacket.darkened(.22))
 g.box(ox-5,oy+8,10,2,Color("ffda99"))
 g.box(ox-4,oy-8,9,8,IRON)
 g.box(ox+face*2-2,oy-6,5,4,Color("eaa374"))
 g.box(ox-5,oy-11,10,5,jacket)
 g.box(ox-6+face*2,oy-8,12,2,BRASS)
 g.box(ox+face*4-1,oy-9,3,3,Color.WHITE)
 g.box(ox+face*3-1,oy-5,2,1.5,IRON)
 g.box(ox-face*4-2,oy+2,4,8,Color("65483e"))
 g.box(ox-face*4-2,oy+3,4,2,RUST)
 if id==3:
  g.box(ox-2,oy+4,5,1.5,Color("bd4535"))
  g.box(ox,oy+2,1.5,6,Color("bd4535"))
 var elbow=neck+Vector2(-face*(stride*3+1),7)
 var hand=elbow+Vector2(face*(4-stride*3+work*4),3-work*(7+4*sin(beat*.55)))
 g.draw_line(neck,elbow,jacket,4)
 g.draw_line(elbow,hand,jacket,3)
 g.draw_circle(hand,2,IRON)
 if work and id==2:
  g.draw_line(hand,hand+Vector2(4*face,-5),Color("c2cac7"),2)
static func crew(g,x,car,t):
 if g.story.active:
  if car==0:
   person(g,x+85,433,3,t,0.,1,1.)
   if g.story.a.pick==0 and g.story.step()<2:
    person(g,x+187,433,1,t,0.,-1,0.)
    person(g,x+224,433,4,t,0.,-1,0.)
  elif car==1:person(g,x+65,433,2,t,0.,1,1. if g.s.heat else 0.)
  return
 if not g.on_run:return
 var hp=g.camp.a.hp
 for id in range(5):
  if hp[id]<=0 or [0,3,1,0,2][id]!=car:continue
  if car==3:
   # Driver visible through the side window.
   g.box(x+193,341,8,8,IRON)
   g.box(x+198,344,4,4,Color("d38e54"))
   g.box(x+192,340,9,3,JACKETS[id].darkened(.27))
   g.box(x+193,342,11,2,IRON)
   g.box(x+192,348,10,9,IRON)
   g.line(x+197,350,x+205,353+sin(t*2)*2,JACKETS[id].darkened(.42),3)
   continue
  var phase=fposmod(t+id*1.27,10.0)
  var walk=1.0 if phase<3 or (phase>=5 and phase<8) else 0.0
  var u=clampf((phase if phase<5 else 8-phase)/3,0,1)
  var start=[44,0,43,177,118][id]
  var span=[88,0,59,87,73][id]
  var y=393 if car==0 and g.camp.a.rooms.size()>(1 if id==3 else 0) else 432
  person(g,x+start+span*u,y,id,t,walk,1 if phase<5 else -1,1-walk)
