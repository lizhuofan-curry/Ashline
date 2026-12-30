extends RefCounted
const Rooms=preload("res://art/interiors.png")
const Stock=preload("res://src/train/rolling_stock.gd")
const INK=Color("081018")
const STEEL=Color("435462")
const LIGHT=Color("91a9b1")
const AMBER=Color("ffd38d")
const BLUE=Color("66dddb")
const BEAM=Color("fff5ce")
const ORANGE=Color("ff802b")
const BASE=668.
var zoom=1.
var target=1.
var entrance=1.
var exit_time=0.
var from_watch=false
var last=0.
func enter(g):
 from_watch=g.panel=="net_watch"
 last=g.onboard.at
 exit_time=0.
 entrance=0. if g.motion else 1.
 zoom=target
func leave(g):
 from_watch=false
 last=g.onboard.at
 exit_time=1. if g.motion else 0.
func adjust(g,mult):
 target=clampf(target*mult,.72,1.22)
 if not g.motion:zoom=target
 g.queue_redraw()
func advance(g,dt):
 if g.panel=="net_inside":
  if entrance<1. or zoom!=target:
   entrance=minf(1.,entrance+dt*3.) if g.motion else 1.
   zoom=lerpf(zoom,target,1.-exp(-14.*dt))
   if not g.motion or absf(zoom-target)<.001:zoom=target
   g.queue_redraw()
 elif exit_time>0:
  exit_time=maxf(0.,exit_time-dt*3.4) if g.panel=="freight" and g.motion else 0.
  g.queue_redraw()
func pose(g,i,u,eye):
 var count=g.freight.f.cars.size()+1
 var scale=minf(1.,1360./(350*count))
 var outside=Vector2(1390-(158.5+(count-i-1)*350)*scale,495.-121*scale)
 var pitch=350*scale
 if from_watch:
  pitch=minf(339.,1354./count)
  outside=Vector2(720+(i-(count-1)*.5)*pitch,274)
 var x=720+(i*BASE-eye)*zoom
 var y=350.
 var pt=outside.lerp(Vector2(x,y),u)
 return Vector3(pt.x,pt.y,lerpf(pitch/BASE,zoom,u))
func layer(g,leaving=false):
 var f=g.freight.f
 var u=smoothstep(0.,1.,exit_time if leaving else entrance)
 var eye=last if leaving else g.onboard.at
 var shake=sin(g.s.x*1.28)*minf(1.5,g.s.v*.12) if g.motion else 0.
 for i in range(f.cars.size()+1):
  var pos=pose(g,i,u,eye)
  var x=pos.x
  var y=pos.y+shake
  var z=pos.z
  if x< -340*z or x>1440+340*z:continue
  if not leaving:
   g.box(x-336*z,y+123*z,672*z,29*z,INK)
   for signum in [-1,1]:
    var sx=x+signum*285*z
    g.box(sx-33*z,y+138*z,66*z,17*z,STEEL)
    g.draw_circle(Vector2(sx,y+158*z),19*z,INK)
    g.draw_arc(Vector2(sx,y+158*z),13*z,0,TAU,24,STEEL,4*z)
  room(g,i,Rect2(x-324*z,y-143*z,648*z,286*z),u if leaving else 1.)
  if leaving:continue
  var v=f.damage.state[i]
  var lamp=[BLUE,AMBER,g.RED,LIGHT,LIGHT][v]
  var label="%02d    %s   /   %s   %d°C"%[i+1,f.KIND[f.kind(i)],f.damage.STATE[v],roundi(f.damage.temp[i])]
  var ty=maxf(140,y-143*z-33)
  if x>=126 and x<=1314:
   g.box(x-125,ty,250,32,Color("07131cef"))
   g.box(x-125,ty,3,32,lamp)
   g.mid(x,ty+23,label,17,lamp)
  g.box(x-78*z,y+133*z,156*z,4*z,BLUE if i==g.onboard.used else g.GOLD)
 if leaving:return
 var a=pose(g,0,u,eye)
 var floor_y=a.y+115*a.z+shake
 var w=g.atlas.n.watch
 for j in range(w.team.size()):
  var p=w.team[j]
  var x=a.x+(p.pos*BASE+[-208,-95,235][j])*a.z
  if x< -50 or x>1490:continue
  var task=activity(g,p)
  var face=1 if w.moving(p) and p.dest>p.pos else -1
  if not w.moving(p):face=1 if j<2 else -1
  worker(g,x,floor_y,2.76*a.z,p.id,face,task,g.s.t*.05+g.phase)
  if absf(x-720)<86 or x<51 or x>1389:continue
  var top=floor_y-136*a.z
  g.box(x-50,top,100,24,Color("05101aee"))
  g.mid(x,top+18,g.atlas.n.NAMES[p.id]+" · "+("移动" if w.moving(p) else w.TASK[p.task]),15,AMBER)
 var o=g.onboard
 var action="walk" if o.move or o.destination>=0 else "idle"
 if o.fixing>=0:action="fire" if o.job_state==2 else "fix"
 elif o.activity>0:action="fix"
 worker(g,720,floor_y,3.13*a.z,2,o.facing,action,o.gait if action=="walk" else g.s.t*.05+g.phase,true)
 var head=floor_y-148*a.z
 g.draw_colored_polygon(PackedVector2Array([Vector2(711,head),Vector2(729,head),Vector2(720,head+10)]),g.GOLD)
func room(g,i,r,alpha=1.):
 var f=g.freight.f
 var k=f.kind(i)
 var d=f.damage
 var v=d.state[i]
 var temp=d.temp[i]
 var t=g.s.t*.05+g.phase if g.motion else 0.
 var light=.92+.025*sin(t*7+i)
 if v:light=.61+.09*cos(t*13)
 if v>=3:light=.28
 var crop=Rect2(768*(k%2)+1,[1,341,681][k/2],766,337)
 g.draw_texture_rect_region(Rooms,r,crop,Color(light,light,light+.015,alpha))
 if alpha<.999:return
 var c=r.get_center()
 var sx=r.size.x
 var sy=r.size.y
 var z=sy/286.
 var lamp=AMBER if not v else g.RED
 var flicker=.86+.12*sin(t*11+i)
 for side in [-1,1]:
  var x=c.x+side*sx*.24
  var y=c.y-sy*.37
  if k!=5:
   var p=PackedVector2Array([Vector2(x-16*z,y),Vector2(x+16*z,y),Vector2(x+107*z,y+sy*.74),Vector2(x-107*z,y+sy*.74)])
   g.draw_polygon(p,PackedColorArray([Color(lamp,.14*flicker),Color(lamp,.14*flicker),Color(lamp,0),Color(lamp,0)]))
   g.world.glow(g,x,y,sx*.17,sy*.3,Color(lamp,.33*flicker))
  if k==2 and v<2:
   var charge=clampf(g.s.remaining()/maxf(1,f.capacity),0.,1.)
   g.world.glow(g,x,c.y,sx*.24,sy*.39,Color(BLUE,.33*charge))
   for b in range(8):
    g.box(x+(b-4)*12*z,c.y+sy*.29,9*z,4*z,BLUE if charge*8>b else INK)
 if k==5:
  # Passing lights and pylons move with actual travel, even when speed varies.
  var phase=fposmod(g.s.x*10.,600.)
  var shade=c.x+sx*(phase-300.)/850.
  if g.motion:
   g.box(shade,c.y-sy*.28,sx*.018,sy*.236,Color(INK,.38))
   var reflection=c.x+sx*(.34-phase/900.)
   g.line(reflection,c.y-sy*.268,reflection-23*z,c.y-sy*.07,Color(BEAM,.24),8*z)
   g.line(reflection+7*z,c.y-sy*.268,reflection-16*z,c.y-sy*.07,Color(BEAM,.35),2*z)
  for j in range(5):
   var x=c.x+sx*(.069+.026*j)
   var y=c.y+sy*.209
   g.box(x,y,7*z,3*z,BLUE if (int(t*2)+j)%5==0 else AMBER)
  var knob=Vector2(c.x+sx*.09,c.y+sy*.116)
  g.draw_line(knob,knob+Vector2.from_angle(3.45+.12*g.s.v)*9*z,ORANGE,2*z)
 if v>=3:
  g.line(c.x-58*z,c.y-44*z,c.x+58*z,c.y+44*z,g.RED,8*z)
  g.line(c.x-58*z,c.y+44*z,c.x+58*z,c.y-44*z,g.RED,8*z)
 elif v:
  var focus=Vector2(c.x-sx*.085,c.y+sy*.24)
  var heat=clampf((temp-36)/150.,0.,1.)
  if v==2:
   g.world.glow(g,focus.x,focus.y-36*z,sx*.59,sy*.84,Color(ORANGE,.36+heat*.26))
   var span=sx*(.23+.035*sin(15*t))
   g.draw_colored_polygon(PackedVector2Array([focus,focus+Vector2(span,36*z),focus+Vector2(-span,36*z)]),Color(ORANGE,.24))
  for j in range(36):
   var u=fposmod(j*.127+t*(.51+.012*(j%8)),1.)
   var dx=sin(j*4.7)*(21+33*u)+13*sin(u*5+i+j)-20*u*u
   var dy=-u*(172 if v==2 else 95)
   var point=focus+Vector2(dx,dy)*z
   var rad=(6+19*u)*z
   g.box(point.x-rad,point.y-rad,rad*2,rad*2,Color(.085,.105,.13,(.46 if v==2 else .18)*(1-u)))
  if v==2:
   for j in range(82):
    var u=fposmod(j*.337+t*(1.22+.06*(j%8)),1.)
    var dx=sin(j*17.3)*48*(1.-u*.73)+sin(u*10+j)*7
    var h=(95+47*sin(j*6.7))*(.7+.43*heat)
    var point=focus+Vector2(dx,-u*h)*z
    var rsize=maxf(3,(15-12*u))*z
    var col=Color("fff9c6").lerp(Color("ffac26"),minf(1,u*3.)).lerp(Color("ee380a"),u*u)
    g.box(roundf(point.x-rsize),roundf(point.y-rsize),rsize*2,rsize*2,Color(col,1-u*.67))
   for j in range(21):
    var u=fposmod(.16*j+t*(.8+.07*(j%5)),1.)
    var pt=focus+Vector2(sin(13*j)*68*u,-u*(200-48*u))*z
    g.box(pt.x,pt.y,3*z,6*z,Color(AMBER,1-u))
func activity(g,p):
 var w=g.atlas.n.watch
 if w.moving(p):return "run" if p.task in [w.FIRE,w.FIX] else "walk"
 if w.waiting(g,p):return "idle"
 return ["idle","idle","fire","fix","sort","aid"][p.task]
func worker(g,x,y,z,id,face,action,time,player=false):
 var t=time if g.motion else 0.
 var run=action=="run"
 var walking=run or action=="walk"
 var fixing=action=="fix"
 var tools=action=="fire" or fixing
 var phase=t*(13.8 if run else 9.6)+id
 var stride=sin(phase) if walking else 0.
 var bounce=absf(cos(phase))*(2.4 if run else 1.2) if walking else .36*sin(t*3+id)
 var drop=5.5 if fixing else (2. if tools or run else 0.)
 var lean=5.0 if run or fixing else (2.8 if walking or tools else .3)
 var hip=Vector2(0,-15.+drop-bounce)
 var neck=hip+Vector2(lean,-12.)
 var coat=Stock.JACKETS[id] if not player else Color("eb9d38")
 g.draw_set_transform(Vector2(x,y),0,Vector2(face*z,z))
 var cast=10.*sin(.5+id*2.2)
 if g.motion and tools:cast+=2.8*cos(15*t)
 var shadow=PackedVector2Array([Vector2(-6,0),Vector2(6,0),Vector2(cast+12,3),Vector2(cast-12,3)])
 g.draw_colored_polygon(shadow,Color(0,0,0,.64))
 for side in [-1,1]:
  var toe=Vector2(side*(3+stride*(8. if run else 5.)),-1.)
  if walking:toe.y-=maxf(0,side*cos(phase))*(7. if run else 4.)
  var knee=(hip+toe)*.5+Vector2(2+drop*.81+toe.y*-.3,0)
  var uniform=Color("394b55") if side>0 else Color("202c39")
  for width in [7.,4.]:
   var edge=INK if width>5 else uniform
   g.draw_line(hip,knee,edge,width)
   g.draw_line(knee,toe,edge,width)
  g.box(knee.x-2,knee.y-1,4,2,STEEL)
  g.box(toe.x-2,toe.y-2,7,3,INK)
  g.box(toe.x-1,toe.y-2,4,1,LIGHT)
 var a=neck.x
 var b=neck.y
 g.box(a-9,b+1,6,11,INK)
 g.box(a-8,b+2,4,8,g.RED if tools else STEEL)
 g.box(a-6,b-1,12,15,INK)
 g.box(a-5,b,10,11,coat.darkened(.28))
 g.box(a-4,b+1,8,2,coat)
 g.box(a-5,b+8,10,1.7,AMBER)
 g.box(a-5,b+12,4,2,Color("906342"))
 g.box(a-5,b-10,11,9,INK)
 g.box(a-3,b-8,8,6,Color("c68654"))
 g.box(a+1,b-7,5,4,Color("37424d"))
 g.box(a+1,b-7,4,1.4,BLUE)
 g.box(a-6,b-12,11,6,INK)
 g.box(a-5,b-11,9,4,coat)
 g.box(a-3,b-11,4,1,BEAM)
 g.box(a-6,b-8,14,1.8,coat)
 g.box(a+4,b-10,2,3,BEAM)
 var hand=Vector2(a+2-(8 if run else 5)*stride,b+11)
 if run:hand.y-=4
 if tools:hand=Vector2(a+10,b+6+sin(t*8)*1.7)
 if action=="sort":hand=Vector2(a+7,b+6+sin(5*t)*4)
 if action=="aid":hand=Vector2(a+3,b+3+sin(7*t)*2)
 var elbow=Vector2(a-3-3*stride,b+6)
 for width in [6.,3.5]:
  g.draw_line(Vector2(a-2,b+2),elbow,INK if width>5 else coat,width)
  g.draw_line(elbow,hand,INK if width>5 else coat.darkened(.23),width)
 g.box(hand.x-2,hand.y-1,5,4,INK)
 if action=="sort":g.box(hand.x,hand.y-4,8,7,AMBER)
 if action=="aid":
  g.box(hand.x,hand.y-4,8,7,g.RED)
  g.box(hand.x+3,hand.y-3,2,5,BEAM)
  g.box(hand.x+1,hand.y-1,6,1,BEAM)
 if tools:
  var tip=hand+Vector2(6,-2)
  g.draw_line(hand,tip,LIGHT,2.6)
  if fixing:g.world.glow(g,tip.x,tip.y,14,13,Color(BLUE,.58+.18*sin(23*t)))
  for j in range(21):
   var u=fposmod(.123*j+t*(2.2+.15*(j%4)),1.)
   var pt=tip+Vector2(u*(16 if fixing else 34),sin(j*5.)*u*9+(14 if fixing else 5)*u*u)
   var rad=(.85 if fixing else 1.+u*2.4)
   g.box(pt.x,pt.y,rad,rad,Color(AMBER if fixing else BEAM,1.-u*.85))
 g.draw_set_transform(Vector2.ZERO)
func switch(g,x,y,width,height,label,id,lit=false):
 if g.mobile:
  for key in ["R","H","T","空格","E","F","C","U","X"]:
   label=label.trim_prefix(key+"  ").trim_suffix("  "+key).strip_edges()
 var hit=Rect2(x,y,width,height)
 g.hits.append([hit,id,g.panel])
 var hover=hit.has_point(g.get_local_mouse_position())
 var tint=AMBER if lit else BLUE
 var cap=Color("8e5929") if lit else Color("263943")
 if hover:cap=cap.lightened(.14)
 g.box(x-2,y-2,width+4,height+6,INK)
 g.box(x,y,width,height,STEEL)
 g.box(x+2,y+2,width-4,height-4,INK)
 g.box(x+4,y+4,width-8,height-10,cap)
 g.box(x+4,y+4,width-8,2,cap.lightened(.28))
 g.box(x+4,y+height-9,width-8,3,cap.darkened(.52))
 g.box(x+8,y+8,4,height-19,tint)
 for j in range(3):g.box(x+width-22+4*j,y+height*.33,2,height*.31,INK)
 g.mid(x+width*.5-3,y+height*.5+5,label,17,BEAM if lit else Color.WHITE)
func meters(g,x,y,w,h,level,c):
 g.box(x-2,y-2,w+4,h+4,INK)
 var step=w/25
 for j in range(25):
  g.box(x+j*step,y,step-2,h,c if level>j*4 else STEEL)
