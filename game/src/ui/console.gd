extends RefCounted
# Freight & gunnery share one gated controller. Only integer detents drive the train.
const DARK=Color("060e15")
const PANEL=Color("142431")
const RIM=Color("455c6b")
const STEEL=Color("8ca5b1")
const TYPE=Color("e4e9df")
const HOT=Color("ff7252")
const BRASS=Color("ffca76")
const JADE=Color("85e7dc")
const GATE=Rect2(248,699,780,98)
const STEP=195.0
var dragging=false
var handle=0.0
func reset():
 dragging=false
 handle=0
func follow(f,dt,motion):
 var before=handle
 if not dragging:handle=move_toward(handle,float(f.notch),dt*15) if motion else float(f.notch)
 return before!=handle
func drag(g,pos):
 handle=clampf((pos.x-GATE.position.x)/STEP-.5,0,3)
 if roundi(handle)!=g.freight.f.notch:g.action("gear"+str(roundi(handle)))
 g.queue_redraw()
static func bolt(g,x,y):
 g.draw_circle(Vector2(x,y+1),5,DARK)
 g.draw_circle(Vector2(x,y),3.2,RIM)
 g.line(x-2,y+1,x+2,y-1,DARK,1.3)
static func frame(g,msg,c):
 g.box(0,515,1440,295,DARK)
 g.box(0,519,1440,38,PANEL)
 g.box(0,515,1440,2,STEEL)
 for i in range(2):
  var x=35+1222*i
  for j in range(9):
   g.line(x+j*16,545,x+8+j*16,530,c if j in [0,1,7,8] else RIM,5)
 g.mid(720,545,msg,19,c)
 g.box(0,561,1440,249,PANEL)
 for i in range(16):g.box(0,561+i*15,1440,1,Color(DARK,.13))
 for x in [18,1422]:
  for y in [577,793]:bolt(g,x,y)
static func gauge(g,f):
 var p=Vector2(132,684)
 var speed=f.train.v
 var cap=f.SAFE[f.map] if not f.shield and not f.passed else 30
 var ink=HOT if speed>cap else JADE
 for pair in [[104,DARK],[100,RIM],[96,Color("263b46")],[92,DARK]]:
  g.draw_circle(p,pair[0],pair[1])
 var start=PI*.77
 var span=PI*1.46
 var a=start+span*clampf(speed/30,0,1)
 g.draw_arc(p,84,start,start+span,70,RIM,5,true)
 if cap<30:g.draw_arc(p,84,start+span*cap/30,start+span,48,HOT,5,true)
 if speed>0:g.draw_arc(p,84,start,a,48,ink,4,true)
 for i in range(31):
  var n=Vector2.from_angle(start+span*i/30)
  g.draw_line(p+80*n,p+(69 if i%5==0 else 75)*n,TYPE,2 if i%5==0 else 1,true)
  if i%5==0:g.mid(p.x+57*n.x,p.y+57*n.y+5,str(i),13,STEEL)
 var needle=Vector2.from_angle(a)
 g.draw_line(p-needle*9,p+needle*75,BRASS,3.5,true)
 g.draw_circle(p,9,RIM)
 g.draw_circle(p,5,BRASS)
 g.box(98,704,68,36,DARK)
 g.mid(132,731,"%.1f"%speed,27,ink)
 g.mid(132,753,"m/s",14,STEEL)
static func bar(g,x,y,w,ratio,c,segments=20):
 var step=w/segments
 for i in range(segments):g.box(x+step*i,y,step-2,6,c if i<roundi(segments*ratio) else RIM)
static func rail(g,f):
 var s=f.train
 var d=f.left()
 var stop=f.stopping()
 var excess=stop-d
 var c=HOT if excess>24 else (JADE if excess>=0 else BRASS)
 var total=s.route[5]+24.0
 var zoom=d<170
 var length=194.0 if zoom else total
 var x=272
 var w=732
 var offset=total-length
 var y=657
 g.box(248,574,780,116,DARK)
 g.text(270,608,"距站台",17,STEEL)
 g.text(344,609,"%.1f m"%d,23,TYPE)
 g.text(510,608,"常用制停",17,STEEL)
 g.text(602,609,"%.1f m"%stop,23,c)
 g.text(810,608,"进站放大" if zoom else "全线",16,STEEL)
 g.text(901,608,"%d m"%length,18,JADE)
 g.box(x,y-3,w,6,RIM)
 for i in range(41):
  g.box(x+w*i/40.0,y-6 if i%5==0 else y-3,2,12 if i%5==0 else 7,STEEL)
 var rock=x+w*(f.crossing-offset)/length
 if not zoom and not f.passed:g.box(rock,y-9,3,18,HOT)
 var zone=w*24/length
 g.box(x+w-zone,y-9,zone,18,Color(JADE,.62))
 var engine=x+w*(s.x-offset)/length
 g.draw_circle(Vector2(engine,y),7,TYPE)
 var mark=clampf(engine+w*stop/length,x,x+w)
 g.line(mark,y-16,mark,y+17,c,3)
 g.draw_colored_polygon(PackedVector2Array([Vector2(mark-7,y-23),Vector2(mark+7,y-23),Vector2(mark,y-14)]),c)
static func meters(g,f,d):
 g.box(1045,574,352,116,DARK)
 var s=f.train
 var heat=d!=null
 var a=d.heat*.01 if heat else f.ratio
 var tint=HOT if a>=(.7 if heat else 1.0) else BRASS
 g.text(1063,601,"炮温" if heat else "车钩负荷",16,STEEL)
 g.text(1181,601,"%d%%"%roundi(a*100),19,tint)
 g.text(1272,601,("过热锁定" if d.locked else "90% 停火") if heat else "%+.2f m/s²"%f.acceleration,15,TYPE)
 bar(g,1064,611,316.0,a,tint)
 g.text(1063,650,"剩余电量",16,STEEL)
 g.text(1181,650,"%.1f kWh"%s.remaining(),19,JADE)
 if heat:g.text(1308,650,"%.2f/发"%d.kit.ENERGY[d.kit.gun],14,STEEL)
 bar(g,1064,661,316.0,s.remaining()/f.capacity,JADE)
static func bank(g,x,w,id,key,caption,note,c,fill):
 var rect=Rect2(x,574,w,116)
 var over=g.mouse_focus and not g.mobile and rect.has_point(g.get_local_mouse_position())
 g.hits.append([rect,id,g.panel])
 g.box(x,574,w,116,DARK)
 g.box(x+4,578,w-8,100,Color("304755") if over else Color("203541"))
 g.box(x+4,578,w-8,2,STEEL)
 g.box(x+13,591,33,33,DARK)
 if g.pad_active:g.mid(x+29,614,{"cycle":"Y","fire":"X","guard":"RB"}[id],17,c)
 elif g.mobile:g.deck.icon(g,x+29,607,{"cycle":"junction","fire":"fire","guard":"stop"}[id],c)
 else:g.mid(x+29,614,key,18,c)
 g.text(x+56,615,caption,19,c)
 g.text(x+15,647,note,15,TYPE)
 bar(g,x+15,662,w-30.0,fill,c,16)
static func combat(g,d,ready,immune,danger,arc):
 var kit=d.kit
 var target=d.module(d.target) if d.boss else d.MODULES[d.target]
 var note=["击破牵引机获胜","降低齐射频率","断电后伤害翻倍"][d.target]
 if d.boss:note=["核心受保护" if immune else "击破核心获胜","阻止后续特殊攻击","摧毁后暴露核心"][d.target]
 if d.boss==2 and d.pulses and not danger and g.freight.f.notch==1:note="恢复牵引"
 bank(g,248,240,"cycle","Q","换目标 · "+target if g.mobile or g.pad_active else target,note,JADE,float(d.hp[d.target])/d.hull[d.target])
 var label="核心受保护" if immune else ("散热中" if d.locked else ("装填 %.2f s"%(d.reload_ticks*.05) if d.reload_ticks else ("开火" if ready else "电量不足")))
 var loaded=1.0-float(d.reload_ticks)/kit.LOAD[kit.gun]
 bank(g,496,264,"fire","J",label,kit.GUNS[kit.gun]+"   ·   "+kit.TYPES[kit.body],BRASS if ready else STEEL,loaded if not d.locked else 0.0)
 var pulse=arc and danger
 var block=d.guard>0
 var armed=danger and not pulse and not d.recharge and (d.attack!="双发" or d.incoming<kit.duration()-13)
 var title="电弧穿透" if pulse else ("拦截中" if block else ("复位 %.1f s"%(d.recharge*.05) if d.recharge else "拦截"))
 var progress=d.coast/12.0 if pulse else (float(d.guard)/kit.duration() if block else 1.0-float(d.recharge)/kit.recharge())
 bank(g,768,260,"guard","K",title,"切至滑行 0.60 秒" if pulse else "防御 %.2f s    复位 %.1f s"%[kit.duration()*.05,kit.recharge()*.05],HOT if pulse else (JADE if armed or block else STEEL),progress)
 # Each remaining segment is one hit the train can sustain before defeat.
 g.box(22,521,183,32,PANEL)
 g.text(38,544,"防线",16,STEEL)
 for j in range(3):g.box(89+j*29,531,22,12,JADE if j<3-d.impacts else DARK)
 if d.insulated:g.draw_circle(Vector2(184,537),5,BRASS)
func controls(g,f,d=null):
 gauge(g,f)
 meters(g,f,d)
 if d==null:rail(g,f)
 g.box(248,699,780,98,DARK)
 g.box(271,763,734,12,RIM)
 g.box(272,766,732,6,Color.BLACK)
 for i in range(4):
  var x=248+i*STEP
  var key=Rect2(x,699,STEP,98)
  var c=[JADE,TYPE,BRASS,HOT][i]
  var active=f.notch==i
  g.hits.append([key,"gear"+str(i),g.panel])
  if active or (not g.mobile and g.mouse_focus) and key.has_point(g.get_local_mouse_position()):g.box(x+4,703,STEP-8,46,Color(c,.16 if active else .07))
  g.mid(x+STEP/2,733,f.NOTCH[i] if g.mobile or g.pad_active else "%d    %s"%[i+1,f.NOTCH[i]],22,c if active or i==3 else STEEL)
  g.box(x+STEP/2-6,756,12,26,RIM)
  g.box(x+STEP/2-3,758,6,22,Color.BLACK)
 var hx=248+STEP*(.5+(handle if g.motion or dragging else f.notch))
 var col=HOT if f.notch==3 else BRASS
 g.box(hx-42,751,84,39,Color.BLACK)
 g.box(hx-39,753,78,32,col.darkened(.45))
 g.box(hx-39,753,78,27,col)
 g.box(hx-39,753,78,3,TYPE)
 for j in range(-3,4):g.box(hx+6*j-1,760,2,15,col.darkened(.46))
 var rect=Rect2(1045,699,352,98)
 g.hits.append([rect,"go",g.panel])
 g.box(1045,699,352,98,DARK)
 g.box(1050,704,342,86,Color("344856") if not g.mobile and g.mouse_focus and rect.has_point(g.get_local_mouse_position()) else Color("243947"))
 g.box(1050,704,342,3,RIM)
 var c=BRASS if not g.live else JADE
 var p=Vector2(1102,747)
 g.draw_circle(p,32,DARK)
 g.draw_arc(p,27,0,TAU,48,c,3,true)
 if g.live:
  for dx in [-9,4]:g.box(p.x+dx,p.y-10,5,20,c)
 else:g.draw_colored_polygon(PackedVector2Array([p+Vector2(-7,-12),p+Vector2(12,0),p+Vector2(-7,12)]),c)
 g.text(1152,755,"暂停" if g.live else (("开战" if not d.age else "继续") if d!=null else ("发车" if not f.train.t else "继续")),23,c)
 if g.pad_active or not g.mobile:g.deck.key(g,1320,747,"START" if g.pad_active else "空格")
