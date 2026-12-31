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
func run():
 folder=OS.get_environment("ASHLINE_TEST_DIR")
 if folder=="":
  folder=OS.get_environment("TMPDIR")
  if folder!="":folder=folder.path_join("ashline-repair-tests")
  else:folder="user://"
  DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
 render=DisplayServer.get_name()!="headless" and folder!=""
 path=folder.path_join("repair-%d.dat"%Time.get_ticks_usec())
 for suffix in ["",".bak",".pending",".yard"]:
  var stale=path+suffix
  if FileAccess.file_exists(stale):DirAccess.remove_absolute(ProjectSettings.globalize_path(stale))
 spawn()
 var n=g.atlas.n
 await snap("menu14")
 await click("more")
 await click("rescue")
 var f=g.freight.f
 var d=f.damage
 verify(g.panel=="freight" and d.state==[2,0,0,0] and not g.live,"fire drill")
 await snap("burn")
 var t=g.s.t
 var x=g.s.x
 press(KEY_C)
 await click("walk0")
 ticks(112)
 verify(g.s.t==t and g.onboard.room(f)==0,"paused walk")
 press(KEY_SPACE)
 press(KEY_E)
 ticks(62)
 verify(g.s.t==t+15 and g.s.x>x and d.leak==240 and d.state[0]==2,"quarter speed")
 await snap("fightfire")
 press(KEY_T)
 ticks(16)
 verify(d.state[0]==1 and d.leak==90 and d.spare_delta==0,"extinguished")
 var charge=g.s.remaining()
 press(KEY_E)
 ticks(10)
 g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 ticks(55)
 verify(not g.live and d.spare_delta==0 and g.onboard.fixing<0,"interrupted on focus loss")
 press(KEY_SPACE)
 press(KEY_E)
 ticks(20)
 await snap("rewire")
 ticks(21)
 verify(d.state[0]==0 and d.leak==0 and d.spare_delta==-1 and f.capacity==26,"repair")
 verify(g.s.remaining()<=charge and g.atlas.n.a.parts==3,"no free charge or early debit")
 await snap("fixed")
 press(KEY_C)
 press(KEY_R)
 f=g.freight.f
 verify(f.damage.state[0]==2 and not f.damage.spare_delta,"reset drill")
 press(KEY_X)
 await snap("cutview")
 press(KEY_2)
 press(KEY_ENTER)
 verify(g.panel=="net_release" and f.cars.size()==3,"protect cargo")
 await snap("denied")
 press(KEY_ESCAPE)
 verify(g.panel=="freight" and g.s.x==x,"cancel")
 var speed=g.s.v
 var mass=f.mass
 var energy=g.s.remaining()
 press(KEY_X)
 await click("detach")
 verify(f.cars.size()==2 and f.mass==mass-46 and g.s.v==speed and g.s.x==x,"cut physics")
 verify(f.capacity==16 and g.s.remaining()<energy and f.damage.leak==0,"lost energy")
 await snap("lighter")
 press(KEY_X)
 verify(g.panel=="freight","no second cut")
 press(KEY_R)
 press(KEY_C)
 await click("walk2")
 ticks(55)
 f=g.freight.f
 var stop=f.stopping()
 press(KEY_F)
 verify(f.damage.state[2]==0,"confirmation")
 press(KEY_F)
 verify(f.damage.state[2]==3 and f.damage.spare_delta==1 and f.stopping()>stop,"strip")
 press(KEY_F)
 press(KEY_F)
 verify(f.damage.spare_delta==1,"no duplicate scrap")
 press(KEY_C)
 press(KEY_R)
 f=g.freight.f
 press(KEY_SPACE)
 ticks(550)
 print("Heat ",f.damage.temp," states ",f.damage.state)
 verify(f.damage.state.count(2)>1,"spread")
 await snap("cascade")
 press(KEY_ESCAPE)
 verify(g.panel=="title" and g.atlas.n==n and not FileAccess.file_exists(path),"isolated drill")
 # Real trip. Detach the battery at the tail and verify the next departure.
 press(KEY_N)
 press(KEY_ENTER)
 press(KEY_ENTER)
 press(KEY_2)
 press(KEY_LEFT)
 press(KEY_ENTER)
 f=g.freight.f
 verify(f.code()=="FT1-01-200040" and n.active,"actual formation")
 var old=n.a.duplicate(true)
 press(KEY_X)
 press(KEY_ENTER)
 verify(f.draft()=="FT1-01-200040" and n.a==old,"pending cut")
 press(KEY_R)
 verify(f.code()=="FT1-01-200040" and not f.damage.removed and n.a==old,"retry draft")
 press(KEY_X)
 press(KEY_ENTER)
 press(KEY_SPACE)
 for i in range(3000):
  if g.panel=="net_event":
   press(KEY_1)
   press(KEY_SPACE)
  if not g.live:break
  if not f.passed and g.s.v>12.6 and f.notch==0:press(KEY_2)
  if f.left()+9<=f.stopping():press(KEY_3)
  ticks(1)
 print("Actual delivery ",f.reason," ",n.a.report," ",n.a.fleet)
 verify(f.success and n.a.city==1 and n.a.fleet[2]==[4] and n.a.plans[0]=="FT1-01-0040","settled loss")
 verify(n.read_file(path)==n.a,"persist loss")
 if g.panel=="net_dock":press(KEY_ENTER)
 press(KEY_ENTER)
 await click("city3")
 await snap("map14")
 press(KEY_ENTER)
 await snap("blocked")
 press(KEY_ENTER)
 verify(g.panel=="works" and f.blocked()!="","other blueprint cannot restore")
 press(KEY_ESCAPE)
 press(KEY_P)
 verify(g.panel=="net_depot","open depot")
 await snap("depot")
 var balance=n.a.parts
 await click("restore2")
 verify(n.a.parts==balance-3 and n.a.fleet[2]==[] and n.read_file(path)==n.a,"replace and persist")
 press(KEY_3)
 verify(n.a.parts==balance-3,"no repeat debit")
 press(KEY_ESCAPE)
 press(KEY_ENTER)
 press(KEY_ENTER)
 verify(g.panel=="freight" and f.capacity==26,"redeploy")
 var stock=f.Damage.empty_stock()
 stock[1]=[1]
 stock[3]=[1]
 stock[5]=[1]
 f.decode(f.STOCK[1])
 var power=f.available
 f.load_stock(stock)
 verify(f.available<power and not f.shield,"power and armor")
 var invalid=n.a.duplicate(true)
 invalid.fleet[5]=[4]
 verify(not n.valid(invalid),"reject missing engine")
 g.release_audio()
 g.free()
 for suffix in ["",".bak",".pending"]:
  if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 print("Repair checks ",checks," failures=",errors)
 quit(int(errors>0))
