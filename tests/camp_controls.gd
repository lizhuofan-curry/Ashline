extends SceneTree

var checks=0
var failures=0
var game
var path
func _initialize():
 run.call_deferred()
func verify(ok,why):
 checks+=1
 if not ok:
  failures+=1
  push_error(why)
func spawn():
 game=load("res://main.tscn").instantiate()
 game.record_path=path
 game.save_path=path+".dat"
 game.start_title=true
 game.camp_path=path+'.exp'
 game.testing=true
 game.mute=true
 root.add_child(game)
 game.set_process(false)
func key(code):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=true
 game._input(e)
func click(id,dx=0.0):
 game.queue_redraw()
 await process_frame
 await process_frame
 for hit in game.hits:
  if hit[1]!=id or hit[2]!=game.panel:continue
  if id in ["0","1","2"] and hit[0].position.y<510:continue
  var press=InputEventMouseButton.new()
  press.button_index=MOUSE_BUTTON_LEFT
  press.pressed=true
  press.position=hit[0].get_center()
  root.push_input(press,true)
  press.position.x+=dx
  press.pressed=false
  root.push_input(press,true)
  return
 verify(false,"missing hit "+id+" in "+game.panel)
var preview=false
var folder=""
func snap(name):
 if not preview:return
 game.queue_redraw()
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func run():
 folder=OS.get_environment("ASHLINE_TEST_DIR")
 preview="--camp-preview" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless" and not folder.is_empty()
 path=(folder if folder else "user://").path_join("test-camp-%d.ini"%Time.get_ticks_usec())
 spawn()
 game.focus_item=1
 await snap("title")
 await click("more")
 await click("survival")
 verify(game.panel=="camp_new","open survival")
 await snap("intro")
 await click("camp_mode")
 verify(game.winter,"select winter")
 await snap("winter")
 await click("camp_mode")
 verify(not game.winter,"standard")
 await click("camp_begin")
 verify(game.panel=="camp" and game.camp.a.id==1,"begin")
 var correct=game.camp_path
 game.camp_path=correct+"/invalid.dat"
 game.action("camp_buy_hire2")
 verify(game.camp.living()==1 and game.camp.a.parts==6 and not game.camp_error.is_empty(),"rollback failed write")
 game.camp_path=correct
 await click("camp_buy_hire2")
 await click("camp_buy_room1")
 verify(game.camp.living()==2 and game.camp.a.parts==1,"buy")
 await snap("camp")
 await click("camp_depart")
 verify(game.camp_error=="" and not game.camp_dirty,"save recovered")
 game.action("3")
 verify(game.panel=="" and not game.s.lost and game.s.mass()==205000,"living compartment")
 key(KEY_SPACE)
 game._process(.1)
 key(KEY_T)
 verify(game.panel=="camp_return" and not game.live,"return ask")
 key(KEY_ESCAPE)
 verify(game.live,"resume")
 for i in range(2000):
  if not game.live:break
  game._process(.05)
 verify(game.panel=="camp_fail" and game.camp.a.step==0 and game.camp.a.fuel==8,"failed leg")
 await click("retry")
 verify(game.panel=="" and game.s.t==0,"retry")
 for stage in range(6):
  if stage>0:
   if stage==1:await click("camp_buy_hire1")
   if stage==2:await click("camp_buy_room3")
   if game.camp.a.fuel<2:await click("camp_buy_fuel")
   if stage==3:await snap("camp3")
   key(KEY_ENTER)
  verify(game.panel=="" and game.s.m==game.camp.ROUTE[stage],"cab "+str(stage))
  key(KEY_2)
  key(KEY_SPACE)
  var s=game.s
  var d=s.incident
  for tick in range(2400):
   if not game.live:break
   if s.heat and s.plates()>=s.route[7]+4:key(KEY_2)
   if s.temp>87 and not s.pump or s.pump and s.temp<70:key(KEY_3)
   if d:
    if d.offer(s) and s.plates()>0:key(KEY_6)
    if d.can_act(s) and d.entry-s.x<[95,8,0][s.m]:key(KEY_4)
   game._process(.05)
   if stage==3 and s.t==1000:await snap("journey")
  verify(s.medal()>0 and game.camp.a.step==stage+1,"settle "+str(stage))
  if not s.medal():break
  if stage<5:
   verify(game.panel=="camp_event","event")
   if stage==0:
    await snap("event")
    var saved=game.camp.a.duplicate(true)
    game.release_audio()
    game.free()
    spawn()
    key(KEY_S)
    verify(game.panel=="camp_event" and game.camp.a==saved,"restore pending")
   if stage==2:await snap("enemy")
   var decision=1 if game.camp.a.events[stage]==4 else 0
   await click("camp_choice_"+str(decision))
   verify(game.panel=="camp" and not game.camp.a.pending,"choice")
 verify(game.panel=="camp_end" and game.camp.a.end=="北境灯塔","end")
 await snap("ending")
 await click("camp_reset")
 key(KEY_ESCAPE)
 verify(game.panel=="camp_end","cancel reset")
 await click("camp_home")
 verify(game.panel=="title" and not game.on_run,"home")
 key(KEY_S)
 verify(game.panel=="camp_end","open record")
 verify(not FileAccess.file_exists(path) and not FileAccess.file_exists(path+".dat"),"isolated")
 game.release_audio()
 game.free()
 for ext in [".exp",".exp.bak",".exp.pending"]:
  if FileAccess.file_exists(path+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+ext))
 print("Camp input tests ",checks," failures=",failures)
 quit(int(failures>0))
