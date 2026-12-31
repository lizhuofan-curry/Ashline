extends RefCounted
const METAL=Color("273b49")
const DARK=Color("08151f")
const BRASS=Color("ffc470")
const WHITE=Color("e7edf1")
const FADED=Color("a9bfca")
static func title(g):
 var t=g.clock_time if g.motion else 0.0
 var drift=sin(t*.14)*18 if g.motion else 0.0
 g.draw_texture_rect(g.SCENERY[0],Rect2(-84+drift,-62,1640,840),false)
 g.box(0,0,1440,810,Color(.025,.07,.12,.16))
 # Overhead power lines recede above the bridge.
 for j in range(3):
  var x=526+j*403+drift*.5
  var y=182+j*35
  g.line(x,610,x,y-41,DARK,6)
  g.line(x-54,y,x+52,y,DARK,5)
  g.line(x,y+39,x+48,y,DARK,4)
  for height in [0,22]:
   var last=Vector2(x,y-height)
   for q in range(1,31):
    var f=q/30.0
    var point=Vector2(x+403*f,y-height+35*f+88*f*(1-f))
    g.draw_line(last,point,Color(DARK,.85),2,true)
    last=point
 g.box(0,633,1440,177,DARK)
 g.box(0,624,1440,10,Color("506472"))
 g.box(0,622,1440,3,FADED)
 for i in range(32):
  g.box(i*48,635,40,23,METAL)
  g.box(i*48+17,639,5,6,FADED)
 for i in range(7):
  g.line(i*225,664,225+i*225,803,METAL,18)
  g.line(i*225,803,225+i*225,664,METAL,18)
 for i in range(3):
  var x=235+389*i
  var idx=i+1
  var h=[0,224,187,187][idx]
  g.box(x-69,523,94,18,DARK)
  g.draw_set_transform(Vector2(x,18),0,Vector2(1.22,1.22))
  g.wheels(0,0)
  g.draw_set_transform(Vector2.ZERO)
  g.draw_texture_rect_region(g.CARS,Rect2(x,567-h,387,h),g.ATLAS[idx])
 # Narrow beam, chimney exhaust, hot ash and blowing snow.
 for j in range(12):
  var a=10+j*1.4
  g.draw_colored_polygon(PackedVector2Array([Vector2(1335,479),Vector2(1440,479-a),Vector2(1440,479+a)]),Color(1,.79,.36,.048))
 g.halo(1336,479,44,BRASS)
 g.box(1330,474,14,8,Color("fff4bf"))
 for i in range(38):
  var u=fposmod(i*.428+t*.125,1.0)
  var x=1123-470*u*u+sin(i*5.21+t*.24)*35*u
  var y=374-267*u+sin(i*1.73)*29*u
  g.draw_circle(Vector2(x,y),8+u*65,Color(.10,.13,.16,(1-u)*.17))
 for i in range(70):
  var u=fposmod(i*.157+t*.28,1.0)
  var x=441-315*u+cos(i*5.1)*72
  g.line(x,359-185*u,x+3,362-185*u,Color(BRASS,1-u),2)
 for i in range(200):
  var x=fposmod(437*i-t*(29+11*(i%5)),1440.0)
  var y=fposmod(213.7*i+t*(18+16*(i%4)),810.0)
  g.line(x,y,x-3,y+3,Color(WHITE,.25+.12*(i%5)),.6+.5*(i%3))
 for i in range(16):
  var x=i*60
  var a=Color(DARK,.99*(1-smoothstep(265,785,x)))
  var b=Color(DARK,.99*(1-smoothstep(265,785,x+60)))
  g.draw_polygon(PackedVector2Array([Vector2(x,0),Vector2(x+60,0),Vector2(x+60,810),Vector2(x,810)]),PackedColorArray([a,b,b,a]))
 for span in [[805,548,.97],[0,139,.68]]:
  var a=Color(DARK,span[2])
  var b=Color(DARK,0)
  g.draw_polygon(PackedVector2Array([Vector2(0,span[0]),Vector2(1440,span[0]),Vector2(1440,span[1]),Vector2(0,span[1])]),PackedColorArray([a,a,b,b]))
 g.box(0,805,1440,5,DARK)
 g.deck.sign.logo(g)
 g.deck.home(g)
static func dialog(g):
 g.box(0,0,1440,810,Color(DARK,.78))
 var h=504 if g.panel=="settings" else 342
 var top=(810-h)*.5
 g.box(386,top,668,h,DARK)
 g.draw_rect(Rect2(390,top+4,660,h-8),Color("69808c"),false,1)
 g.box(428,top+42,5,34,BRASS)
 var titles={"settings":"系统设置","pause":"行车暂停","quit_ask":"退出游戏？","home_ask":"返回主菜单？"}
 g.text(451,top+70,titles[g.panel],28,WHITE)
 g.line(430,top+102,1008,top+102,METAL,2)
 if g.panel=="settings":
  for i in range(2):
   var name_=["volume","ambience"][i]
   var level=g.get(name_)
   var y=top+130+i*62
   g.text(432,y+28,["总音量","风声"][i],20)
   g.pad(604,y,55,40,"−",name_+"-")
   for k in range(10):g.box(679+k*19,y+9,15,23,BRASS if k<level else METAL)
   g.pad(881,y,55,40,"+",name_+"+")
   g.text(949,y+27,"%d%%"%(level*10),17,FADED)
  g.pad(432,top+268,267,46,"声音    /    "+("静音" if g.mute else "开启"),"sound")
  g.pad(729,top+268,277,46,"减少动态效果    /    "+("关闭" if g.motion else "开启"),"motion")
  if g.mobile:g.text(432,top+364,"横屏触控    /    系统返回键",17,FADED)
  else:g.pad(432,top+334,267,46,"窗口与全屏    F11","screen")
  g.pad(729,top+334,277,46,"引擎与许可","licenses")
  g.text(432,top+449,g.prefs_error if g.prefs_error else "精简模式关闭震屏、飞溅与悬挂晃动",16,FADED)
  g.pad(853,top+415,154,48,"返回","cab_back",true)
 elif g.panel=="pause":
  g.text(431,top+151,g.s.route[0]+"     /     空格或 Esc 返回驾驶台",20,FADED)
  g.pad(431,top+189,274,46,"返回驾驶台","cab_back",true)
  g.pad(728,top+189,278,46,"系统设置","settings")
  g.pad(431,top+254,274,46,"重试本段","retry")
  g.pad(728,top+254,278,46,"主菜单","home_ask")
 else:
  var home=g.panel=="home_ask"
  var hint=("本段行驶进度会丢失，已保存的车站进度保留。" if g.touring or g.on_run else "将结束当前行程，已获得的成绩保留。") if home else "单局成绩和最近的车站存档会保留。"
  g.text(431,top+168,hint,19,FADED)
  g.pad(431,top+232,271,49,"取消","cab_back",true)
  g.pad(731,top+232,275,49,"返回主菜单" if home else "退出游戏","home" if home else "quit_game")
static func lever(g,x,y,label,id,car,lit):
 var col=[DARK,BRASS,g.ICE,Color("b0ebbc")][car]
 var hot=g.deck.hit(g,x-3,y-8,204,62,str(id))
 g.deck.cut(g,x-2,y-5,202,53,DARK,10,col if hot or lit else Color("506873"))
 g.deck.cut(g,x+4,y,54,42,METAL,7)
 g.box(x+10,y+15,43,10,DARK)
 var a=g.ride.toggles[car-1] if g.motion else float([g.s.heat,g.s.pump,g.s.drive][car-1])
 if g.drag_id==str(id):a=clampf((g.get_local_mouse_position().x-x-18)/26.0,0.0,1.0)
 var px=x+11+26*a
 g.box(px,y+6,15,27,Color("0b0f16"))
 g.box(px,y+5,15,24,col if lit else FADED)
 for i in range(3):g.line(px+3,y+12+4*i,px+12,y+12+4*i,METAL,1)
 var long_label=label.length()>8
 if not long_label:g.deck.icon(g,x+82,y+20,["","fire","snow","train"][car],col if lit else FADED,.96)
 g.mid(x+(130 if long_label else 142),y+27,label,16 if long_label else 19,col if lit else WHITE)
static func sparks(g,t):
 for j in range(40):
  var u=fposmod(j*.713+t*2.7,1.0)
  var x=1340-(j%2)*180-u*(60+j%5*9)
  var y=492-(j%6+1)*11*u*(1-u)
  g.line(x,y,x+5,y+1,Color(BRASS,1-u),1.6)
static func bridge(g):
 var t=g.ride.crash
 # The broken span splits into four hinged segments; ballast flies independently.
 g.box(865,495,575,315,Color("0c1925"))
 for i in range(4):
  var x=865+150*i
  var u=maxf(0.0,t-.16*(3-i))
  var drop=minf(420,520*u*u)
  var angle=minf(.95,u*u*1.3)*(1 if i%2 else -.8)
  g.draw_set_transform(Vector2(x,495+drop),angle)
  g.box(0,0,154,30,METAL)
  g.box(0,0,154,6,FADED)
  g.line(0,31,144,117,METAL,16)
  g.line(0,117,144,31,METAL,16)
  g.draw_set_transform(Vector2.ZERO)
static func wreck(g):
 var t=g.ride.crash
 for part in g.ride.debris:
  var u=t-part[2]
  if u<0:continue
  var point=part[0]+part[1]*u+Vector2(0,466*u*u)
  var dir=Vector2.from_angle(part[3]*u)*part[4]
  g.draw_line(point-dir,point+dir,BRASS if part[4]<4 else FADED,part[4]*.7,true)
 for i in range(40):
  var age=clampf(t-.021*i,0,1)
  if age>0:g.draw_circle(Vector2(933+cos(8.4*i)*198+200*age,514-90*age+sin(i*4.7)*36),age*84,Color(.42,.47,.49,.23*(1-age)))
 g.box(0,0,1440,65,DARK)
 g.box(0,745,1440,65,DARK)
 g.text(53,43,"北境铁路    /    紧急停运",21,g.RED)
 g.text(53,786,"桥跨坍塌     ·     入桥车速 %.1f km/h     /     限速 %.1f km/h"%[g.s.v*3.6,g.s.incident.speed_limit(g.s.mass())*3.6],19,BRASS)
 g.text(1179,786,"空格跳过演出",17,FADED)
