extends RefCounted
var view=preload("res://src/crew/interior.gd").new()
const Service=preload("res://src/world/service.gd")
const PLATE=Color("162731")
const EDGE=Color("46616c")
const BLACK=Color("081219")
const TAG=Color("b5c8cf")
func open(g):
 g.onboard.stop()
 g.freight.console.dragging=false
 g.atlas.panel(g,"watch")
func key(g,k):
 var keys={KEY_U:"leave",KEY_ESCAPE:"leave",KEY_SPACE:"resume",KEY_T:"slow",KEY_R:"rest",KEY_H:"aid",KEY_TAB:"next",KEY_C:"inside"}
 if k in keys:act(g,keys[k])
 elif k>=KEY_1 and k<=KEY_7:act(g,"car"+str(k-KEY_1))
func act(g,id):
 var n=g.atlas.n
 var w=n.watch
 var f=g.freight.f
 var p=w.team[w.selected]
 if id=="leave":
  g.panel="freight"
  g.live=false
 elif id=="inside":
  g.live=false
  g.onboard.open(g)
 elif id=="resume":g.live=not g.live
 elif id=="slow":w.slow=not w.slow
 elif id=="next":w.selected=(w.selected+1)%w.team.size()
 elif id.begins_with("crew"):w.selected=int(id.right(1))
 elif id=="rest":
  w.recall(p,f)
  w.say(f,n.NAMES[p.id]+" 返回机车轮休")
 elif id=="aid":w.order(g,w.selected,f.cars.size(),true)
 elif id.begins_with("car"):
  var room=int(id.right(1))
  if room>f.cars.size():return
  w.order(g,w.selected,room)
 else:return
 if id not in ["resume","slow"]:g.machinery.cue("lever",g.gain())
 g.queue_redraw()
func actor(g,p,x,y,scale):
 var w=g.atlas.n.watch
 var face=1 if p.dest>p.pos or (not w.moving(p) and w.team.find(p)==0) else -1
 var task=view.activity(g,p) if scale>1.5 else "idle"
 view.worker(g,x,y,scale,p.id,face,task,g.s.t*.05+g.phase)
func cabin(g,x,width,i):
 var f=g.freight.f
 var d=f.damage
 var k=f.kind(i)
 var w=g.atlas.n.watch
 var v=d.state[i]
 var c=g.RED if v==2 else (g.GOLD if v else g.freight.PAINT[k])
 var h=Rect2(x+3,145,width-6,269)
 var hover=not g.mobile and g.mouse_focus and h.has_point(g.get_local_mouse_position())
 var center=x+width*.5
 var marked=w.team[w.selected].dest==i and w.team[w.selected].task!=w.REST
 g.hits.append([h,"car"+str(i),g.panel])
 g.box(x+4,146,width-8,46,Color("273d49") if hover else PLATE)
 g.box(x+4,146,width-8,3,g.GOLD if marked else EDGE)
 g.mid(center,177,"%02d    %s    %d°C"%[i+1,f.KIND[k],roundi(d.temp[i])],18,c)
 # Chassis, bogies, roof and insulated room walls.
 for dx in [-.31,.31]:
  var ax=center+dx*width
  g.box(ax-31,344,62,17,BLACK)
  for a in [-17,17]:
   g.draw_circle(Vector2(ax+a,357),13,BLACK)
   g.draw_arc(Vector2(ax+a,357),10,0,TAU,24,EDGE,3)
   g.draw_circle(Vector2(ax+a,357),4,TAG)
 g.box(x,328,width,13,BLACK)
 view.room(g,i,Rect2(x+4,196,width-8,151))
 g.box(x+5,346,width-10,4,c.darkened(.45))
 var label=["值守","抢修 · 1 件","灭火 → 抢修","到站恢复","已脱离"][v]
 if not v and not k and not w.sorted_cargo and not w.team.any(func(q):return q.task==w.SORT and q.dest!=i):label="分拣 · +1 件"
 g.box(x+4,375,width-8,39,BLACK if not hover else EDGE)
 g.mid(center,401,label if g.mobile or g.pad_active else "%d    %s"%[i+1,label],19,g.GOLD if hover else c)
 if hover or marked:g.draw_rect(h,g.GOLD if hover else Color(g.ICE,.6),false,2)
func card(g,w,j,x,width):
 var p=w.team[j]
 var on=j==w.selected
 var n=g.atlas.n
 var f=g.freight.f
 var col=g.ICE if on else EDGE
 var r=Rect2(x,491,width,152)
 g.hits.append([r,"crew"+str(j),g.panel])
 g.box(x,491,width,152,Color("243a45") if on or r.has_point(g.get_local_mouse_position()) else PLATE)
 g.draw_rect(r,col,false,1.5)
 g.box(x,491,4,152,col)
 for xx in [x+10,x+width-10]:
  for yy in [500,634]:
   g.draw_circle(Vector2(xx,yy),3,BLACK)
   g.line(xx-1,yy+1,xx+1,yy-1,TAG)
 g.box(x+17,508,49,64,BLACK)
 actor(g,p,x+42,567,1.38)
 g.text(x+80,530,n.NAMES[p.id]+"   /   "+n.JOBS[p.id],20,col if on else Color.WHITE)
 g.text(x+80,558,"烟伤 · 效率 −20%" if p.smoke>=w.SMOKE_LIMIT else w.TRAIT[p.id],16,g.RED if p.smoke>=w.SMOKE_LIMIT else TAG)
 var line=w.TASK[p.task]
 if w.moving(p):line="前往 "+line
 elif p.task==w.FIX and g.onboard.spares(g)<1:line="缺零件"
 elif w.TIME[p.task]>0:line+=" %d%%"%floori(p.work*100/w.TIME[p.task])
 g.text(x+width-165,531,"%02d   ·   %s"%[p.dest+1,line],17,g.ICE)
 if p.task>=w.FIRE:
  g.box(x+width-165,550,144,6,BLACK)
  g.box(x+width-165,550,144*p.work/w.TIME[p.task],6,g.GOLD)
 for h in range(2):
  var level=p.tired if h else p.hp
  var c=(g.RED if level>=80 else g.GOLD) if h else (g.RED if level<=35 else g.ICE)
  g.text(x+20,598+29*h,("疲劳  %d"%roundi(level)) if h else ("健康  %d"%ceili(level)),17,c)
  view.meters(g,x+121,585+29*h,width-143,10,level,c)
func render(g):
 var n=g.atlas.n
 var w=n.watch
 var f=g.freight.f
 var s=g.s
 var p=w.team[w.selected]
 g.draw_texture_rect(g.SCENERY[f.map],Rect2(-s.x*.13,-85,1640,820),false,Color(.55,.65,.72))
 g.box(0,0,1440,121,g.INK)
 g.text(44,44,"乘 员 调 度    /    "+("暂停" if not g.live else ("¼ 速" if w.slow else "常速")),18,g.GOLD)
 g.text(43,93,"车内剖面",32)
 g.text(336,46,"%.1f m/s    ·    %s    ·    距站 %.0f m    ·    余时 %.1f s"%[s.v,f.NOTCH[f.notch],f.left(),f.time_left()],20,Color.WHITE)
 var risk=f.stopping()>=f.left()
 var note="立即回驾驶台制动" if risk else ("已通过限速点" if f.passed else "前方 %.0f m    /    限速 %d m/s"%[f.crossing-s.x,f.SAFE[f.map]])
 g.text(336,88,note+"    ·    可用零件 %d    ·    急救包 %d"%[g.onboard.spares(g),int(w.kit)],18,g.RED if risk else g.ICE)
 view.switch(g,1010,36,174,51,"手动巡检  C","inside")
 view.switch(g,1202,36,195,51,"返回驾驶台  U","leave")
 var count=f.cars.size()+1
 var pitch=minf(339,1354.0/count)
 var start=720-pitch*count*.5
 g.box(0,369,1440,4,EDGE)
 for i in range(count):cabin(g,start+pitch*i,pitch,i)
 for i in range(w.team.size()):
  var q=w.team[i]
  var x=start+pitch*(.5+q.pos)+55*(i-(w.team.size()-1)*.5)
  actor(g,q,x,330,1.96)
  g.box(x-25,208,50,26,BLACK)
  g.mid(x,227,n.NAMES[q.id],16,g.GOLD if i==w.selected else Color.WHITE)
 g.box(0,431,1440,379,g.INK)
 var step_hint=g.Practice.cue(g)
 if step_hint:g.text(45,469,step_hint[1],21,g.ICE)
 else:g.text(45,469,"先选乘员，再选车厢派工" if g.mobile or g.pad_active else "随车班组    /    Tab 切换乘员    ·    点击车厢或按编号派工",18,TAG)
 if not step_hint or w.log_time>s.t:g.text(723,469,w.message if w.log_time>s.t else "值守时自动灭火抢修，火场高温会损伤健康。",18,g.GOLD)
 var width=1368.0/w.team.size()
 for i in range(w.team.size()):card(g,w,i,44+i*width,width-16)
 g.text(45,680,"当前    /    "+n.NAMES[p.id]+"    ·    轮休每秒消除 3 疲劳    ·    包扎恢复 %d 健康"%[25 if n.a.hp[3]>0 else 15],18,TAG)
 g.text(968,680,"本段作业    /    检修 %d 次    分拣 %s"%[w.repairs,"已完成" if w.sorted_cargo else "未完成"],17,g.ICE)
 view.switch(g,45,700,268,80,"R    召回轮休","rest")
 view.switch(g,329,700,271,80,"H    返回包扎","aid",w.kit and p.hp<100)
 view.switch(g,764,700,282,80,"T    "+("切换常速" if w.slow else "切换慢速"),"slow")
 view.switch(g,1062,700,333,80,"空格    "+("暂停行车" if g.live else "恢复行车"),"resume",true)
