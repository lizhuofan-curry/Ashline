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
func run():
 var folder=OS.get_environment("ASHLINE_TEST_DIR")
 path=(folder if folder else "user://").path_join("test-cab-%d.ini"%Time.get_ticks_usec())
 change_scene_to_file("res://main.tscn")
 await scene_changed
 verify(current_scene.panel=="title","boot via project main scene")
 current_scene.release_audio()
 unload_current_scene()
 await process_frame
 spawn()
 verify(game.panel=="title" and not game.live,"boot")
 key(KEY_UP)
 key(KEY_ENTER)
 verify(game.panel=="quit_ask","keyboard navigation")
 key(KEY_ESCAPE)
 await click("settings")
 verify(game.panel=="settings","options")
 await click("volume-")
 await click("ambience-")
 await click("motion")
 await click("sound")
 verify(game.volume==7 and game.ambience==6 and not game.motion and game.mute,"settings changed")
 game.release_audio()
 game.free()
 spawn()
 verify(game.volume==7 and game.ambience==6 and not game.motion and game.mute,"settings reloaded")
 verify(not FileAccess.file_exists(path) and not FileAccess.file_exists(path+".dat"),"separate save")
 await click("more")
 await click("risk")
 key(KEY_ESCAPE)
 verify(game.panel=="title","back from dispatch")
 key(KEY_G)
 key(KEY_ESCAPE)
 verify(game.panel=="title","back from yard")
 key(KEY_T)
 key(KEY_ESCAPE)
 verify(game.panel=="title","back from journey")
 await click("cab_start")
 verify(game.panel=="" and not game.live and game.s.t==0,"new train")
 await click("1",18)
 verify(game.s.heat,"drag on")
 await click("1",16)
 verify(game.s.heat,"drag on twice")
 await click("1",-13)
 verify(not game.s.heat,"drag off")
 await click("2")
 verify(game.s.pump,"switch click")
 key(KEY_SPACE)
 game._process(.25)
 var before=game.s.t
 key(KEY_ESCAPE)
 verify(game.panel=="pause" and not game.live,"pause")
 await click("settings")
 await click("motion")
 game._process(.25)
 verify(game.s.t==before and game.motion,"options do not advance")
 key(KEY_ESCAPE)
 key(KEY_SPACE)
 verify(game.live and game.panel=="","resume")
 for j in range(40):game._process(.05)
 verify(Array(game.ride.z).max()!=Array(game.ride.z).min() and Array(game.ride.z).max()<=4 and Array(game.ride.z).min()>=-4,"bounded suspension")
 key(KEY_ESCAPE)
 await click("home_ask")
 key(KEY_ESCAPE)
 verify(game.panel=="pause","cancel end")
 await click("home_ask")
 await click("home")
 verify(game.panel=="title" and game.s.t==0,"home")
 game.restart(0,0,false,1)
 key(KEY_SPACE)
 var angle=0.0
 var brake=0.0
 while not game.s.reason:
  if game.s.x>395 and not game.s.incident.governor:key(KEY_4)
  game._process(.05)
  angle=maxf(angle,game.ride.load_shift)
  brake=maxf(brake,game.ride.braking)
 verify(angle>0.1 and brake>0.0,"brake and pitch")
 game.restart(0,0,false,1)
 key(KEY_SPACE)
 while not game.s.reason:game._process(.1)
 verify(game.ride.collapse() and game.ride.debris.size()==96,"collapse")
 var end=game.s.t
 for i in range(18):game._process(.1)
 verify(not game.ride.collapse() and end==game.s.t and game.ride.fall(3)>game.ride.fall(1),"end of animation")
 game.restart(0,0,false,1)
 game.motion=false
 key(KEY_SPACE)
 while not game.s.reason:game._process(.1)
 verify(game.ride.crash<0 and end==game.s.t,"reduced motion preserves result")
 verify(game.machinery.layers.size()==5 and game.machinery.clips.size()==4,"five continuous layers and four impact effects")
 for sound in game.machinery.layers+game.machinery.clips:
  var wav=sound.stream if sound is AudioStreamPlayer else sound
  var peak=0
  for i in range(0,wav.data.size(),80):peak=maxi(peak,absi(wav.data.decode_s16(i)))
  verify(peak>900 and peak<32767,"non-silent, unclipped PCM")
 game.release_audio()
 game.queue_free()
 await process_frame
 await process_frame
 if FileAccess.file_exists(path+".prefs"):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".prefs"))
 print("Cockpit tests ",checks," failures=",failures)
 quit(int(failures>0))
