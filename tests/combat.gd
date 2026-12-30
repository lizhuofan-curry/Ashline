extends SceneTree
var g
var folder=""
var render=false
var checks=0
var errors=0
var path=""
func _initialize():
 run.call_deferred()
func verify(ok,why):
 checks+=1
 if not ok:
  errors+=1
  push_error(why)
func spawn():
 g=load("res://main.tscn").instantiate()
 g.record_path=path+".records"
 g.atlas.n.path=path
 g.freight.file=path+".yard"
 g.start_title=true
 g.testing=true
 root.add_child(g)
 g.set_process(false)
func press(code):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=true
 g._input(e)
func click(id):
 g.queue_redraw()
 await process_frame
 await process_frame
 for hit in g.hits:
  if hit[1]!=id:continue
  var ev=InputEventMouseButton.new()
  ev.position=hit[0].get_center()
  ev.pressed=true
  ev.button_index=MOUSE_BUTTON_LEFT
  root.push_input(ev,true)
  ev.pressed=false
  root.push_input(ev,true)
  return
 verify(false,"no hit "+id+" in "+g.panel)
func snap(label):
 if not render:return
 g.queue_redraw()
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder.path_join(label+".png"))
func ticks(num):
 for i in range(num):g._process(.05)
func fight():
 var d=g.freight.duel
 for k in range(450):
  if not g.live:break
  if d.incoming==15 and not d.recharge:press(KEY_K)
  if not d.reload_ticks and d.heat<55:press(KEY_J)
  ticks(1)
func approach():
 var f=g.freight.f
 press(KEY_SPACE)
 for k in range(1400):
  if not g.live:break
  if g.s.v>=12.65:press(KEY_2)
  ticks(1)
 verify(g.panel=="net_event" and not f.reason,"encounter")
func run():
 folder=OS.get_environment("ASHLINE_TEST_DIR")
 render=DisplayServer.get_name()!="headless" and folder!=""
 path=(folder if folder else "user://").path_join("combat-%d.dat"%Time.get_ticks_usec())
 spawn()
 var n=g.atlas.n
 var old=g.freight
 await snap("title13")
 await click("more")
 await click("drill")
 var d=g.freight.duel
 verify(g.panel=="freight" and d!=null and not g.live and g.saved_yard==old,"practice")
 await snap("ready")
 await click("lock2")
 verify(d.target==2,"mouse target")
 press(KEY_J)
 press(KEY_C)
 verify(d.shots==0 and g.panel=="freight","paused")
 var init_x=g.s.x
 var charge=g.s.remaining()
 await click("go")
 await click("fire")
 ticks(4)
 await snap("shot")
 press(KEY_J)
 verify(d.shots==1 and is_equal_approx(g.s.remaining(),charge-.12),"cost and reload")
 press(KEY_Q)
 ticks(6)
 verify(d.hp==[7,2,1] and d.target==0 and g.s.x>init_x and d.gap!=0,"target retained in flight")
 press(KEY_SPACE)
 ticks(10)
 verify(d.age==10 and d.shell==0,"freeze")
 press(KEY_SPACE)
 ticks(7)
 press(KEY_Q)
 press(KEY_Q)
 press(KEY_J)
 ticks(17)
 verify(d.hp[2]==0 and d.target==0,"battery destroyed")
 press(KEY_J)
 ticks(17)
 press(KEY_J)
 ticks(3)
 verify(d.locked and d.hp[0]==5,"overheat and double damage")
 await snap("alert")
 await click("guard")
 ticks(13)
 await snap("intercept")
 ticks(5)
 verify(d.blocks==1 and not d.impacts and d.recharge>0,"timed shield")
 g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 ticks(10)
 verify(d.age==72 and not g.live,"focus pause")
 press(KEY_SPACE)
 fight()
 print("Practice ",d.result," age=",d.age," hits=",d.impacts)
 verify(d.result=="击退黑旗" and d.hp[0]==0,"victory")
 await snap("victory")
 press(KEY_R)
 d=g.freight.duel
 verify(d.hp==[7,2,2] and d.age==0 and not g.live,"practice restart")
 press(KEY_SPACE)
 ticks(230)
 verify(d.impacts==3 and d.result=="防线失守" and d.payout[5]==-36,"defeat")
 await snap("lost")
 await click("edit")
 verify(g.panel=="title" and old==g.freight and n==g.atlas.n and not FileAccess.file_exists(path),"isolation")
 press(KEY_B)
 d=g.freight.duel
 press(KEY_Q)
 press(KEY_SPACE)
 press(KEY_J)
 ticks(17)
 press(KEY_J)
 ticks(55)
 verify(d.hp[1]==0 and d.incoming>120,"slow cannon")
 press(KEY_K)
 ticks(135)
 verify(not d.blocks and d.impacts==2,"early block fails")
 press(KEY_ESCAPE)
 press(KEY_B)
 d=g.freight.duel
 press(KEY_SPACE)
 ticks(44)
 press(KEY_3)
 ticks(28)
 verify(d.evaded==1 and d.impacts==0,"speed dodge")
 press(KEY_ESCAPE)
 press(KEY_B)
 d=g.freight.duel
 press(KEY_1)
 press(KEY_SPACE)
 ticks(310)
 verify(g.freight.f.reason.contains("落石") and not g.live,"freight risk")
 press(KEY_ESCAPE)
 press(KEY_N)
 press(KEY_RIGHT)
 press(KEY_ENTER)
 await click("city1")
 press(KEY_ENTER)
 press(KEY_ENTER)
 var baseline=n.a.duplicate(true)
 approach()
 await snap("offer")
 press(KEY_3)
 verify(n.choice==2 and n.trip.battle.is_empty() and not g.live,"commit to combat")
 press(KEY_SPACE)
 ticks(78)
 press(KEY_R)
 verify(g.freight.duel==null and n.choice==-1 and n.a==baseline and not n.trip.battle,"retry")
 approach()
 await click("fight")
 d=g.freight.duel
 press(KEY_SPACE)
 fight()
 verify(d.result=="击退黑旗" and not g.live and n.a==baseline and n.read_file(path)==baseline,"deferred")
 var coins=n.a.cash+n.trip.pay+18-1 # 10 tonnes of damaged freight
 var parts=n.a.parts+2
 press(KEY_SPACE)
 var f=g.freight.f
 for k in range(2700):
  if not g.live:break
  if f.left()+9<=f.stopping():press(KEY_3)
  ticks(1)
 print("Delivery ",f.reason," ",n.a.report)
 verify(f.success and n.a.cash==coins and n.a.parts==parts,"payout")
 verify(n.a.report.contains("击退黑旗") and n.read_file(path)==n.a and not n.complete(f),"save once")
 if g.panel=="net_dock":press(KEY_SPACE)
 await snap("report13")
 press(KEY_ESCAPE)
 press(KEY_ESCAPE)
 press(KEY_B)
 press(KEY_ESCAPE)
 verify(n.read_file(path)==n.a and n.a.cash==coins,"practice preserves existing save")
 # Operate on fresh test routes only, without mutating an existing save.
 for m in range(3):
  g.atlas.enabled=true
  n.start_world(1 if m==2 else 2)
  n.a.city=2 if m==2 else 0
  n.target=[1,2,3][m]
  f.decode(f.STOCK[m])
  g.freight.start(g)
  approach()
  press(KEY_3)
  d=g.freight.duel
  verify(d!=null and d.hp[0]==(9 if m==1 else 7) and d.interval==(56 if m==2 else 72),"opponent profile")
  verify(d.armor==(m!=0),"actual consist")
  await snap("type"+str(m))
  if m==0:
   g.s.used=f.capacity-.1
   press(KEY_SPACE)
   press(KEY_J)
   verify(d.shots==0 and is_equal_approx(g.s.remaining(),.1),"battery floor")
   g.s.used=1
   press(KEY_SPACE)
  if m==1:g.action("lock2")
  press(KEY_SPACE)
  fight()
  print(d.variant," ",d.result," ",d.payout)
  verify(d.result=="击退黑旗" and d.payout[5]==[-16,-8,-12][m],"balanced")
  press(KEY_ESCAPE)
  verify(g.panel=="works" and not n.active and n.a.step==0,"abandon")
 # Check late survival, disengagement and a non-black-flag offer.
 n.start_world(2)
 n.target=1
 f.decode(f.STOCK[0])
 g.freight.start(g)
 approach()
 press(KEY_3)
 d=g.freight.duel
 press(KEY_SPACE)
 for i in range(423):
  if d.incoming==12 and not d.recharge:press(KEY_K)
  ticks(1)
 verify(d.result=="脱离交火" and d.age==420 and not d.payout[1],"timeout")
 press(KEY_R)
 approach()
 press(KEY_3)
 d=g.freight.duel
 g.s.v=23
 press(KEY_SPACE)
 ticks(95)
 verify(d.result=="甩脱追兵" and d.gap< -22,"breakaway")
 press(KEY_ESCAPE)
 n.start_world(1)
 n.target=1
 g.freight.start(g)
 approach()
 press(KEY_3)
 verify(g.panel=="net_event" and g.freight.duel==null and n.choice==-1,"event isolation")
 g.release_audio()
 g.free()
 for suffix in ["",".bak",".pending"]:
  if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 print("Combat checks ",checks," failures=",errors)
 quit(int(errors>0))
