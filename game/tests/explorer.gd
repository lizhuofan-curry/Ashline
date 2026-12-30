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
 render=DisplayServer.get_name()!="headless" and folder!=""
 path=(folder if folder else "user://").path_join("explore-%d.dat"%Time.get_ticks_usec())
 spawn()
 press(KEY_N)
 press(KEY_ENTER)
 var n=g.atlas.n
 var f=g.freight.f
 var p=g.scenery_fx
 var inside=g.onboard
 for city in range(7):
  n.start_world(1)
  n.a.city=city
  n.select_first()
  g.atlas.select_job(g)
  press(KEY_ENTER)
  verify(g.panel=="freight" and p.origin==city,"departure")
  ticks(23)
  await snap("city"+str(city))
  press(KEY_ESCAPE)
  press(KEY_ESCAPE)
 n.start_world(1)
 n.target=1
 g.atlas.select_job(g)
 press(KEY_ENTER)
 var battery=f.capacity
 var standard=f.time_left()
 press(KEY_SPACE)
 ticks(25)
 var before=g.s.x
 await click("inside")
 verify(g.panel=="net_inside" and not g.live,"entered")
 press(KEY_E)
 verify(inside.used<0,"out of reach")
 press(KEY_A)
 ticks(5)
 g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 var prev=inside.at
 ticks(10)
 verify(prev==inside.at and g.s.x==before,"focus")
 await click("walk3")
 ticks(12)
 await snap("engine")
 press(KEY_E)
 verify(f.time_left()==standard+3-1.25,"clock")
 await click("walk1")
 ticks(70)
 press(KEY_E)
 verify(inside.used==3 and f.capacity==battery and g.s.x==before,"one tool")
 press(KEY_C)
 verify(not g.live and g.panel=="freight","manual resume")
 press(KEY_R)
 verify(f.time_left()==standard and inside.used==-1,"retry")
 press(KEY_C)
 await click("walk1")
 ticks(80)
 await snap("battery")
 await click("operate")
 verify(f.train.remaining()==battery+1 and f.capacity==battery+1,"reserve")
 press(KEY_ESCAPE)
 press(KEY_R)
 verify(f.train.remaining()==battery,"reset battery")
 press(KEY_C)
 await click("walk0")
 ticks(115)
 var old=n.a.parts
 press(KEY_E)
 await snap("cargo")
 verify(n.trip.salvage==1 and n.a.parts==old,"defer spare")
 press(KEY_ESCAPE)
 press(KEY_SPACE)
 var views=["forest","plant","tunnel","gorge","approach"]
 var progress=[.21,.46,.59,.76,.97]
 var i=0
 for k in range(2800):
  if g.panel=="net_event":
   press(KEY_1)
   press(KEY_SPACE)
  if not g.live:break
  if not f.passed and g.s.v>f.SAFE[0]-.2 and f.notch==0:press(KEY_2)
  if f.left()+9<=f.stopping() and f.notch!=2:press(KEY_3)
  ticks(1)
  if i<views.size() and g.s.x>=g.s.route[5]*progress[i]:
   await snap(views[i])
   i+=1
 verify(g.panel=="net_dock" and not n.active and n.a.city==1,"offload")
 verify(n.a.parts==old+1 and n.read_file(path)==n.a,"commit once and persist")
 ticks(29)
 await snap("unload")
 ticks(31)
 verify(g.panel=="net_report" and n.a.parts==old+1,"automatic exit")
 press(KEY_ENTER)
 n.start_world(1)
 n.a.city=3
 n.a.step=2
 n.a.seen=[0,1,3]
 n.a.journal=["1","2"]
 n.target=4
 g.atlas.select_job(g)
 press(KEY_ENTER)
 press(KEY_SPACE)
 for j in range(1200):
  if g.s.x>g.s.route[5]*.26:break
  ticks(1)
 await snap("pursuit")
 verify(p.event==0 and p.chase_x(g.s,.25)<p.chase_x(g.s,.28),"pursuit")
 for j in range(650):
  if not g.live:break
  ticks(1)
 verify(g.panel=="net_event","intercept")
 press(KEY_2)
 verify(n.choice==1 and p.chase_x(g.s,.28)>p.chase_x(g.s,.32),"separation")
 press(KEY_ESCAPE)
 g.motion=false
 press(KEY_ENTER)
 verify(p.dock==p.LOAD_TIME and not p.unloading,"reduced")
 g.release_audio()
 g.free()
 for suffix in ["",".bak",".pending"]:
  if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 print("Explorer checks ",checks," failures=",errors)
 quit(int(errors>0))
