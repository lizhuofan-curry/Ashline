extends RefCounted
# Fixed-step two-bogie response. Displacements are local art pixels.
var z=PackedFloat64Array()
var velocity=PackedFloat64Array()
var offset=Vector2.ZERO
var age=0.0
var strength=0.0
var recoil=0.0
var bursts=[]
func _init():
 z.resize(14)
 velocity.resize(14)
func reset():
 z.fill(0)
 velocity.fill(0)
 clear()
func clear():
 offset=Vector2.ZERO
 strength=0.0
 recoil=0.0
 bursts.clear()
func detach(n):
 for i in range(z.size()):
  z[i]=z[i+2*n] if i+2*n<z.size() else 0.0
  velocity[i]=velocity[i+2*n] if i+2*n<velocity.size() else 0.0
func step(f):
 var s=f.train
 for j in range(f.bodies.size()):
  var omega=sqrt(5300.0/f.bodies[j][0])
  for side in range(2):
   var i=j*2+side
   var pos=s.x-((f.cars.size()-j)*350+252-183*side)/24.0
   var amp=clampf(s.v/11,0,1.5)
   var track=amp*(.58*sin(pos*.83)+.34*sin(pos*1.91))
   if floori(pos/6)!=floori((pos-s.v*.05)/6):velocity[i]-=amp*10
   var pitch=clampf(-f.acceleration*1.65,-2.3,2.3)
   var target=track+pitch*(1 if side else -1)
   for sub in range(4):
    velocity[i]+=(omega*omega*(target-z[i])-.78*omega*velocity[i])*.0125
    z[i]=clampf(z[i]+velocity[i]*.0125,-4,4)
func kick(power):
 strength=maxf(strength,power)
 age=0
func fire(g,gun):
 if not g.motion:return
 recoil=[11,14,8,19,12][gun]
 kick(recoil*.2)
func burst(g,enemy,index,kind):
 if not g.motion:return
 bursts.append([enemy,index,kind,0.0])
 kick([2.5,5.5,6,1.5][kind])
func update(dt):
 if strength==0 and recoil==0 and not bursts:return false
 recoil=move_toward(recoil,0,dt*78)
 age+=dt
 strength*=exp(-12*dt)
 if strength<.04:strength=0
 offset=Vector2(cos(age*89),sin(age*65)*.7)*strength
 for b in bursts:b[3]+=dt
 while bursts and bursts[0][3]>=.86:bursts.pop_front()
 return true
func render(g,d,f,scale):
 for b in bursts:
  var t=b[3]
  var p=Vector2(d.nose()-100-212*b[1],238) if b[0] else Vector2(1390-(155+350*(f.cars.size()-b[1]))*scale,495-115*scale)
  var large=b[2] in [1,2]
  var shield=b[2]==3
  var k=1.0 if large else .62
  var c=g.ICE if shield else Color("ff9d3d")
  if t<.33:
   g.draw_arc(p,(19+255*t)*k,0,TAU,48,Color(c,.84*(1-t/.33)),maxf(1,4-10*t),true)
  if large:
   for j in range(12):
    var drift=Vector2.from_angle(j*2.4)*(10+69*t)*(.7+.62*sin(j*3.86))
    var center=p+drift-Vector2((f.train.v+f.train.wind)*t*5,71*t)
    g.draw_circle(center,(14+t*26)*(1-.04*(j%5)),Color("24242a",.62*maxf(0,1-t/.86)))
    if t<.38:
     var flame=p+drift*1.36-Vector2(4,80*t*absf(cos(j)))
     g.draw_circle(flame,(23+6*sin(j*15))*(1-t/.38),Color("fe5516",.9-t))
     g.draw_circle(flame,(14+6*sin(j*5))*(1-t/.38),Color("ffd37e",.86-t))
  if t<.5:
   g.world.glow(g,p.x,p.y,220*k,143*k,Color(c,.89*(1-2*t)))
   if t<.12:g.draw_circle(p,k*(35-t*195),Color("fff2be"))
   for i in range(32 if large else 15):
    var v=Vector2.from_angle(i*2.4)*(125+270*absf(sin(i*8.3)))*k
    var u=t+.034
    var q=p+v*u+Vector2(0,4.905*24*scale*u*u)
    var tail=q-(v+Vector2(0,9.81*24*scale*u))*.045
    g.draw_line(tail,q,Color(c if i%3 else Color.WHITE,1-t*2),2)
static func brakes(g,f,t):
 if not g.motion or f.notch<2 or f.train.v<.4:return
 var power=clampf(-f.force/maxf(f.mass,1.0),0,1)*minf(1,f.train.v/8)
 for x in [38,221]:
  g.world.glow(g,x,486,62,24,Color(1,.32,.06,.7*power))
  for i in range(13):
   var u=fposmod(i*.618+t*3.4+x*.01,1.0)
   var px=x-u*f.train.v*(4+i%4)
   var py=491-u*(1-u)*(24+i%6*13)*power
   g.line(px,py,px+4+i%6,py+1,Color(1,.71,.22,power*(1-u)),2)
func coupling(g,i,x,scale,f):
 var y=427.0
 var end=y
 if g.motion:
  y+=z[2*i+1]
  end+=z[2*i+2]
 var a=Vector2(x+308*scale,495+(y-495)*scale)
 var b=Vector2(x+359*scale,495+(end-495)*scale)
 var steel=Color("9ba2a7")
 var loaded=i==f.joint and f.ratio>.9
 var c=g.RED if loaded else Color("d69752")
 g.draw_line(a,b,g.INK,16*scale)
 g.draw_line(a,b,Color("56616c"),9*scale)
 g.draw_line(a-Vector2(0,3)*scale,b-Vector2(0,3)*scale,steel,2*scale)
 for j in [0.31,.5,.69]:
  var p=a.lerp(b,j)
  g.box(p.x-3*scale,p.y-8*scale,6*scale,16*scale,c)
 var prev=a-Vector2(0,24)*scale
 for j in range(1,11):
  var u=j*.1
  var q=a.lerp(b,u)+Vector2(0,-24+40*u*(1-u))*scale
  g.draw_line(prev,q,g.INK,5*scale,true)
  g.draw_line(prev,q,c,1.6*scale,true)
  prev=q
 if loaded:g.world.glow(g,(a.x+b.x)*.5,a.y,44*scale,24*scale,Color(c,.5))
static func slipstream(g,f,t):
 if not g.motion or f.train.v<3:return
 var intensity=clampf((f.train.v-3)*.09,0,1)
 var tone=Color("d9efff") if f.map!=2 else Color("fcbf86")
 for j in range(17):
  var u=fposmod(j*.731+t*1.9,1)
  var x=245-u*(70+j%6*29)
  var y=491-(4+j%5*7)*u
  var a=intensity*(1-u)*.28
  g.draw_circle(Vector2(x,y),3+u*9,Color(tone,a))
  g.line(x,y+6,x+8,y+6,Color(tone,2*a),1.5)
