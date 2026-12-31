extends RefCounted
# Lighting follows route progress. All times are virtual hours, never wall time.
const HOURS=[5.0,8.0,15.0,19.0,22.0,28.0,31.0]
const SOLO=[[5.0,8.0],[16.5,21.0],[18.0,19.7]]
const FILTERS=[-1.0,6.25,13.0,18.6,23.0]
const LABELS=["沿线","黎明","正午","日落","深夜"]
var hour=0.0
var dark=0.0
var sunset=0.0
var storm=0.0
var haze=GradientTexture2D.new()
func _init():
 var grad=Gradient.new()
 grad.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.28),Color(1,1,1,0)])
 grad.offsets=PackedFloat32Array([0,.43,1])
 haze.gradient=grad
 haze.width=256
 haze.height=256
 haze.fill=GradientTexture2D.FILL_RADIAL
 haze.fill_from=Vector2(.5,.5)
 haze.fill_to=Vector2(1,.5)
func glow(g,x,y,w,h,c):
 g.draw_texture_rect(haze,Rect2(x-w,y-h,w*2,h*2),false,c)
func sample(s,pos,leg,filter_id):
 var u=clampf(pos/s.route[5],0,1)
 var a=SOLO[s.m][0] if leg<0 else HOURS[leg]
 var b=SOLO[s.m][1] if leg<0 else HOURS[leg+1]
 hour=fposmod(lerpf(a,b,u),24.0) if filter_id==0 else FILTERS[filter_id]
 var altitude=sin((hour-6.0)*PI/12.0)
 dark=1.0-smoothstep(-.44,.19,altitude)
 sunset=1.0-smoothstep(.03,.44,absf(altitude))
 storm=.16+.64*smoothstep(.52,1.0,u)
 if s.incident and s.m==1 and not s.incident.safe and not s.incident.bypass:
  storm=maxf(storm,smoothstep(s.incident.entry-70,s.incident.entry,pos))
func sky(g,pos,t):
 var tint=Color.WHITE.lerp(Color("415478"),dark).lerp(Color("ffc69e"),sunset*.36)
 g.draw_texture_rect(g.SCENERY[g.s.m],Rect2(-pos*.14,-58,1720,870),false,tint)
 # Ambient scattering on the skyline. Keep the upper sky visible behind the HUD.
 glow(g,650,166,1220,298,Color(.99,.4,.14,.38*sunset))
 if dark>.08:
  for j in range(126):
   var px=fposmod(j*j*7.123+j*143.53-pos*.015,1440)
   var py=fposmod(j*87.212,159)
   var alpha=dark*(1.0-smoothstep(85,159,py))*(.68+.23*sin(t*.65+j*13.8))
   g.draw_circle(Vector2(px,py),.55+(j%5)*.24,Color(.79,.94,1,alpha))
  if g.s.m==0:
   # An auroral curtain drifts in the distance. Each ribbon fades up from its edge.
   for layer in range(2):
    var previous=Vector2.ZERO
    var prev_color=Color.TRANSPARENT
    for j in range(-6,146):
     var px=10.0*j-5
     var w=px*.007+layer*1.6+t*.07+pos*.00045
     var py=107+32*sin(w)+18*sin(2.3*w)+layer*23
     var at=Vector2(px,py)
     var c=Color(Color("5efac7") if layer==0 else Color("65aaff"),dark*dark*(.14+.11*sin(w*1.9)+.04*sin(w*18)))
     if j>-6:
      var rise=Vector2(45,-118)
      g.draw_polygon(PackedVector2Array([previous,at,at+rise,previous+rise]),PackedColorArray([prev_color,c,Color(c,0),Color(prev_color,0)]))
      var fall=Vector2(-7,19)
      g.draw_polygon(PackedVector2Array([previous,at,at+fall,previous+fall]),PackedColorArray([prev_color,c,Color(c,0),Color(prev_color,0)]))
     previous=at
     prev_color=c
 if g.s.m!=1:
  var moon=hour>=19.5 or hour<4.5
  var x=265+fposmod(hour+ (7.5 if moon else -4.5),24.0)*60
  var y=151.0-88.0*absf(sin((hour-6.0)*PI/12.0))
  var opacity=(1.0-storm*.44)*(dark if moon else 1.0-dark)
  opacity*=smoothstep(0,.85,minf(absf(hour-4.5),absf(hour-19.5)))
  var c=Color("bceaff") if moon else Color("ffbe67")
  glow(g,x,y,183,152,Color(c,opacity*.56))
  glow(g,x,y,71,70,Color(c,opacity*.74))
  g.draw_circle(Vector2(x,y),21 if moon else 29,Color(Color("d9f6ff") if moon else Color("fff7cf"),opacity),true,-1,true)
  if moon:
   for i in range(7):
    g.draw_circle(Vector2(x+sin(i*2.4)*11,y+cos(i*4.31)*11),2+i%3,Color(.32,.56,.79,.23*opacity))
 # Layers of mist at different depths drift in the headwind.
 for i in range(13):
  var x=fposmod(317*i-pos*.46-t*g.s.wind*.32,2090)-325
  var y=139+fposmod(i*73,270)
  var c=[Color("b6cff1"),Color("a3d7dc"),Color("ec9a58")][g.s.m]
  glow(g,x,y,306,24+i%4*11,Color(c,(.07+storm*.16)*(1.0-dark*.58)))
func weather(g,travel,t,shelter=0.):
 if shelter>=1.:return
 if not g.motion:t=0.0
 var m=g.s.m
 var vel=[92.0,498.0,-49.0][m]
 var count=int((110+storm*144) if g.motion else 32)
 for i in range(count):
  var depth=.38+.1*(i%8)
  var flow=depth*8.0
  var wave=sin(i*134.3+t*1.9)
  var x=fposmod(37.69*i*i+111*i-(travel+t*g.s.wind)*flow+(0 if m==1 else wave*17),1490)-25
  var y=fposmod(i*179.12+t*vel*depth,840)-10
  var alpha=(.24+.33*depth)*(.7+.32*storm)*(1.-shelter)
  if m==1:
   var dx=flow*(g.s.v+g.s.wind)*.041
   g.line(x,y,x+dx,y-vel*depth*.041,Color(.77,.9,1,alpha*.76),.92*depth)
   if i%7==0:
    var age=fposmod(i*.481+t*3.3,1)
    var sy=494-23*age*(1-age)
    g.line(x,sy,x+3,sy+2,Color(.72,.92,1,alpha*(1-age)),1.5)
  elif m==0:
   g.draw_circle(Vector2(x,y),1.66*depth,Color(.94,.98,1,alpha))
   if i%4==0:g.line(x,y,x+depth*(3+g.s.v*.25),y-depth*2,Color(.94,.98,1,alpha*.8),1.4)
  else:
   g.line(x,y,x+depth*6,y+depth*2,Color(1,.68,.28,alpha),1.9)
   if i%6==0:glow(g,x,y,13,7,Color(1,.36,.05,alpha))
func headlight(g,x):
 var lamp=Vector2(x+269,390)
 var c=Color("ffcf7a")
 for i in range(9):
  var size=17+i*6
  g.draw_polygon(PackedVector2Array([lamp,lamp+Vector2(180,-size),lamp+Vector2(180,size)]),PackedColorArray([Color(c,.04+.087*dark),Color(c,0),Color(c,0)]))
 glow(g,lamp.x,lamp.y,76,50,Color(c,.46+.50*dark))
 g.box(lamp.x-7,lamp.y-4,15,8,Color("fffbd5"))
 g.box(x+231,307,10,5,Color("ffe7ad"))
 glow(g,x+236,310,37,25,Color(c,.48+.3*dark))
func viaduct(g,travel):
 # Reinforced lower girders, seen in full when the viewfinder hides the dash.
 for k in range(6):
  var x=k*380-fposmod(travel*24,380)-380
  g.box(x,676,42,154,g.INK)
  g.box(x+6,681,9,141,Color("374953"))
  g.line(x+38,802,x+166,679,g.INK,14)
  g.line(x+2,802,x-126,679,g.INK,14)
  g.box(x,674,380,30,Color("101c27"))
  g.box(x,677,380,5,Color("43535e"))
  for j in range(10):g.box(x+j*38,690,4,4,Color("647986"))
