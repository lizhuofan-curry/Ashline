extends RefCounted
# Landmarks use route metres. The train and nearby sleepers follow actual
# odometer metres even if an incident adds a detour to the route.
const STEEL=Color("273b4c")
const RUST=Color("795043")
const BULB=Color("fff5b6")
const NIGHT=Color("111f32")
const FLASH=4.5
const PERIOD=13.2
const SOUND_DELAY=2. # Storm cell roughly 680 m away at ~340 m/s.
func thunder(tick,dt):
 var time=tick*dt-FLASH-SOUND_DELAY
 return time>=0 and floori(time/PERIOD)>floori((time-dt)/PERIOD)
const PORTAL=[.545,.765]
const CENTER=720.
const SCALE=24.
func cover(s,pos):
 if s.m!=1:return 0.
 var length=s.route[5]
 var inset=minf(pos-length*PORTAL[0],length*PORTAL[1]-pos)
 return smoothstep(-CENTER/SCALE,CENTER/SCALE,inset)
func horizon(g,pos,t):
 var w=g.world
 var s=g.s
 var tint=[Color("334e64"),Color("305461"),Color("75473e")][s.m].lerp(NIGHT,w.dark*.76)
 if not g.motion:t=0.
 if s.m==1 and g.motion:
  # Diffuse distant sheet lightning. No rapid strobe or full-screen flash.
  var pulse=maxf(0.,1.-absf(fposmod(t-FLASH+PERIOD*.5,PERIOD)-PERIOD*.5)/.72)
  if pulse>0.:w.glow(g,993,154,873,380,Color(.68,.87,1.,pulse*pulse*(.19+w.storm*.34)))
 if s.m==2:
  for j in range(3):
   var x=roundf(fposmod(290.+j*743-pos*1.25,2229.)-236.)
   var c=Color(tint,.87)
   for side in [-1,1]:
    g.line(x+side*54,449,x+side*14,161,c,8)
    for k in range(5):
     var y=172+53*k
     g.line(x+side*(14+k*8),y,x-side*(22+k*8),y+53,c,3)
   g.box(x-28,159,56,16,c)
   g.box(x-4,148,8,11,g.RED)
   g.line(x-180,285,x,165,c,3)
   g.line(x,165,x+563,285,c,3)
 else:
  for j in range(28):
   var x=roundf(fposmod(68*j-pos*1.42,1904.)-120)
   var h=42+(j*31)%87
   for k in range(4):
    var b=9+8*k
    var y=359-h+k*h*.19
    g.draw_colored_polygon(PackedVector2Array([Vector2(x,y),Vector2(x-b,y+h*.47),Vector2(x+b,y+h*.47)]),Color(tint,.66))
   g.box(x-4,360,8,150,tint)
 for j in range(6):
  var x=fposmod(437*j-pos*1.82-t*s.wind*.88,2622.)-440
  var dust=Color("f2ae69") if s.m==2 else Color("a8cde6")
  w.glow(g,x,295+sin(j*5)*49,448,61,Color(dust,(.15+w.storm*.25)*(1.-w.dark*.63)))
func near(g,pos,t):
 var length=g.s.route[5]
 var station_x=roundf(CENTER+(length*[.29,.355,.52][g.s.m]-pos)*6.7)
 if station_x>-350 and station_x<1790:station(g,station_x,t)
 for marker in [.13,.425,.87]:
  var x=roundf(CENTER+(marker*length-pos)*SCALE)
  if x>-50 and x<1490:signal_mast(g,x)
 if g.s.m==1:tunnel(g,pos)
func station(g,x,t):
 # A disused elevated platform with one occupied signal box.
 for dx in [-255,-124,56,234]:
  g.box(x+dx,271,16,226,NIGHT)
  g.line(x+dx,347,x+dx+71,271,STEEL,6)
  g.line(x+dx,347,x+dx-71,271,STEEL,6)
 g.box(x-270,263,550,16,NIGHT)
 g.box(x-270,263,550,4,Color("ab8e71"))
 g.box(x-258,178,241,85,STEEL)
 for k in range(6):g.box(x-251,184+13*k,226,3,NIGHT)
 for k in range(6):
  var xx=x-240+k*34
  g.box(xx-3,200,32,42,NIGHT)
  g.box(xx,204,26,31,Color("e8a05b") if k in [1,2,4] else Color("526b77"))
  g.box(xx+10,204,3,31,STEEL)
  g.box(xx,211,26,3,STEEL)
 for dx in [-249,-30,151]:
  g.box(x+dx,162,7,101,NIGHT)
  g.line(x+dx,198,x+dx+32,165,NIGHT,5)
 g.box(x-277,155,491,15,NIGHT)
 g.box(x-266,149,466,7,STEEL)
 g.box(x-271,148,471,3,Color("aebcb8"))
 for dx in [1,108]:
  g.box(x+dx,170,38,5,BULB)
  g.world.glow(g,x+dx+19,182,82,51,Color(1,.55,.18,.6))
 for dx in range(0,264,24):g.box(x+dx,238,3,25,STEEL)
 g.box(x,237,263,4,STEEL)
 for j in range(2):
  var px=x+43+j*45
  var py=221+6*j
  var raise=roundi(4.*sin(t*4.)) if g.motion else 0
  g.box(px-8,py+8,17,249-py,NIGHT)
  g.box(px-6,py,12,12,NIGHT)
  g.box(px-4,py+2,10,5,Color("d99b62"))
  g.box(px-8,py+10,16,4,Color("d85730") if j==0 else Color("58bcb6"))
  for dx in [-7,2]:g.box(px+dx,249,5,14,NIGHT)
  g.line(px+6,py+13,px+16,py+raise,NIGHT,5)
  if j==0:
   g.box(px+13,py-7+raise,8,10,BULB)
   g.world.glow(g,px+17,py-3+raise,42,40,Color(1,.58,.16,.95))
 g.world.glow(g,x-158,220,122,59,Color(1,.57,.2,.34))
func signal_mast(g,x):
 var alarm=g.s.tripped>=0 or g.s.temp>=85
 var c=g.RED if alarm else g.ICE
 g.box(x-6,171,12,324,NIGHT)
 g.box(x-21,167,42,78,NIGHT)
 g.box(x-18,170,36,71,STEEL)
 for k in range(2):
  var y=190+32*k
  g.box(x-13,y-13,26,26,NIGHT)
  if (k==0)==alarm:
   g.box(x-8,y-8,16,16,c)
   g.box(x-4,y-4,8,8,BULB)
   g.world.glow(g,x,y,51,51,Color(c,.8))
 for j in range(3):g.box(x-6,251+15*j,12,7,BULB)
func tunnel(g,pos):
 var entry=roundf(CENTER+(PORTAL[0]*g.s.route[5]-pos)*SCALE)
 var exit_x=roundf(CENTER+(PORTAL[1]*g.s.route[5]-pos)*SCALE)
 if entry>=1440 or exit_x<=0:return
 var left=maxf(0.,entry)
 var right=minf(1440.,exit_x)
 g.box(left,-12,right-left,509,Color("101b2a"))
 for k in range(10):
  g.box(left,42*k,right-left,39,Color("1e2c3c") if k%2 else Color("1a2636"))
 for dy in [105,112,243,250,257]:
  g.box(left,dy,right-left,5,Color("0a1220"))
 for j in range(6):
  var x=entry+360*j if entry>0 else fposmod(entry,360.)+360*j
  if x>right-43:break
  if x+360.<=right:
   for k in range(4):
    var xx=x+55+74*k
    g.box(xx,179,66,48,Color("132132"))
    g.box(xx+2,181,62,43,Color("223245"))
    g.box(xx+5,188,56,2,STEEL)
    for lx in [6,56]:g.box(xx+lx,218,4,4,Color("43566b"))
   g.line(x+32,117,x+182,136,NIGHT,5)
   g.line(x+182,136,x+362,117,NIGHT,5)
   g.box(x+48,119,28,46,NIGHT)
   for dy in range(5):g.line(x+51,122+dy*8,x+73,129+dy*8,RUST,4)
  g.box(x,0,40,495,Color("0a1622"))
  g.box(x+3,0,8,495,Color("364758"))
  g.box(x+29,0,5,495,Color("2b3b49"))
  for y in [81,196,272]:
   g.box(x-3,y,46,21,STEEL)
   for dx in [5,29]:g.box(x+dx,y+6,5,5,Color("79838b"))
  if x>right-255:continue
  g.box(x+135,139,129,32,NIGHT)
  g.box(x+140,148,119,12,Color("d37239"))
  g.box(x+144,150,111,7,BULB)
  g.world.glow(g,x+198,155,172,92,Color(1,.42,.13,.64))
  g.world.glow(g,x+198,210,113,162,Color(1,.55,.2,.28))
  g.box(x+184,250,27,6,Color("77bdb8"))
  g.world.glow(g,x+197,254,52,22,Color(.2,.7,.86,.37))
 for x in [entry,exit_x]:
  if x<-60 or x>1500:continue
  g.box(x-25,0,50,494,STEEL)
  g.box(x-19,0,38,494,NIGHT)
  for j in range(12):g.line(x-19,29*j,x+19,29*j+15,g.GOLD,11)
  g.world.glow(g,x,252,97,344,Color(.54,.77,1,.32))
func atmosphere(g,pos):
 var amount=cover(g.s,pos)
 if amount<=0:return
 g.box(0,0,1440,812,Color(.014,.05,.126,.29*amount))
 # Reflected light moves over the roof at the same speed as the lamps.
 var entry=roundf(CENTER+(PORTAL[0]*g.s.route[5]-pos)*SCALE)
 for j in range(5):
  var x=fposmod(entry,360.)+360*j-162
  g.world.glow(g,x,296,158,78,Color(1,.59,.2,.26*amount))
 g.world.glow(g,1357,390,92,67,Color(1,.69,.25,.58*amount))
