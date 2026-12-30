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
func run():
 folder=OS.get_environment("ASHLINE_TEST_DIR")
 render=DisplayServer.get_name()!="headless" and folder!=""
 path=(folder if folder else "user://").path_join("network-%d.dat"%Time.get_ticks_usec())
 spawn()
 await snap("menu")
 press(KEY_N)
 verify(g.panel=="net_new","new")
 await snap("start")
 press(KEY_RIGHT)
 press(KEY_LEFT)
 await click("begin")
 verify(g.panel=="net_map" and g.atlas.n.a.id==1,"route")
 await snap("map")
 await click("city2")
 verify(g.atlas.n.target==2,"choice")
 await click("market")
 await click("hire3")
 await click("buy1")
 verify(g.atlas.n.a.fuel==6 and g.atlas.n.living()==3,"supplies")
 await snap("market")
 press(KEY_ESCAPE)
 await click("new")
 press(KEY_ESCAPE)
 verify(g.atlas.n.a.id==1 and g.panel=="net_map","cancel")
 var state=g.atlas.n.a.duplicate(true)
 g.release_audio()
 g.free()
 spawn()
 await click("more")
 await click("network")
 verify(g.atlas.n.a==state,"resume")
 var n=g.atlas.n
 var f=g.freight.f
 for j in [1,3,4,6]:
  await click("city"+str(j))
  var o=n.offer(j)
  verify(n.target==j,"branch")
  await click("market")
  while n.a.fuel<o.fuel and n.a.cash>=n.price(n.a.city,1):g.action("buy1")
  while n.a.food<o.food+2 and n.a.cash>=n.price(n.a.city,0):g.action("buy0")
  press(KEY_ESCAPE)
  if j==4:await snap("junction")
  await click("dispatch")
  verify(g.panel=="works" and f.map==o.map,"yard")
  if j==1:
   await click("add1")
   await click("remove")
   await click("preset")
  if j==6:await snap("yard")
  press(KEY_ENTER)
  verify(g.panel=="freight" and n.active,"freight")
  if j==1:
   press(KEY_SPACE)
   g._process(.2)
   press(KEY_R)
   verify(n.active and not g.live and f.train.t==0 and n.choice==-1,"restart clears active")
   var before=n.a.duplicate(true)
   press(KEY_SPACE)
   for k in range(900):
    g._process(.05)
    if not g.live:break
   verify(g.panel=="net_event","interruption")
   press(KEY_ESCAPE)
   verify(g.panel=="works" and n.a==before,"abort")
   press(KEY_ENTER)
  press(KEY_SPACE)
  var event_count=0
  for k in range(3400):
   if g.panel=="net_event":
    event_count+=1
    var tick=g.s.t
    g._process(.2)
    verify(tick==g.s.t and not g.live,"frozen")
    await snap("event"+str(j))
    await click("decision0")
    verify(not g.live and g.panel=="freight","choice")
    press(KEY_SPACE)
   if not g.live:break
   if not f.shield and not f.passed and g.s.v>f.SAFE[f.map]-.2:press(KEY_2)
   if f.left()+9<=f.stopping() and f.notch!=2:press(KEY_3)
   g._process(.05)
   if k==245 and j==6:await snap("cab")
  if g.panel=="net_dock":
   verify(not n.active and not g.live and n.a.city==j,"unload already settled")
   press(KEY_ENTER)
  print("trip ",j," ",f.reason," ",g.panel," ",n.a.report)
  verify(event_count==1 and n.a.city==j and not g.atlas.locked,"arrived")
  if g.panel=="net_report":press(KEY_ENTER)
  elif g.panel!="net_end":break
 verify(g.panel=="net_end" and n.a.seen.size()==5,"end")
 verify(n.a.supplied==0 and n.a.end=="北境同盟","rescue discount")
 await snap("end")
 press(KEY_ESCAPE)
 verify(g.panel=="title" and not g.atlas.enabled,"home")
 press(KEY_F)
 verify(g.panel=="works" and not g.atlas.enabled,"standalone")
 verify(not FileAccess.file_exists(path+".records") and not FileAccess.file_exists(path+".yard"),"isolated")
 g.release_audio()
 g.free()
 for suffix in ["",".bak",".pending"]:
  if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 print("Network input ",checks," failures=",errors)
 quit(int(errors>0))
