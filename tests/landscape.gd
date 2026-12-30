extends SceneTree
var g
var checks=0
var fails=0
var folder=""
var render=false
func _initialize():
 run.call_deferred()
func expect(value,label):
 checks+=1
 if not value:
  fails+=1
  push_error(label)
func key(code):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=code
 g._input(e)
func snap(label):
 if not render:return
 g.queue_redraw()
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder.path_join(label+".png"))
func run():
 folder=OS.get_environment("ASHLINE_TEST_DIR")
 render=DisplayServer.get_name()!="headless" and folder!=""
 g=load("res://main.tscn").instantiate()
 g.record_path=(folder if folder else "user://").path_join("trial-09-%d.ini"%Time.get_ticks_usec())
 g.testing=true
 g.mute=true
 g.transient=true
 root.add_child(g)
 g.set_process(false)
 g.restart(0)
 var w=g.world
 for i in range(6):
  w.sample(g.s,0,i,0)
  expect(is_equal_approx(w.hour,fposmod(w.HOURS[i],24.0)),"leg start")
  w.sample(g.s,810,i,0)
  expect(is_equal_approx(w.hour,fposmod(w.HOURS[i+1],24.0)),"leg end")
 w.sample(g.s,0,-1,4)
 expect(w.dark>.99,"night")
 w.sample(g.s,0,-1,2)
 expect(w.dark==0,"day")
 key(KEY_2)
 key(KEY_3)
 key(KEY_SPACE)
 for k in range(20):g._process(.05)
 expect(g.ride.embers>.6 and g.ride.rpm>2,"engine running")
 key(KEY_2)
 key(KEY_3)
 g._process(.05)
 var last=g.ride.embers
 expect(last>.5,"residual heat")
 for k in range(40):g._process(.05)
 expect(g.ride.embers<last*.3 and g.ride.rpm<.1,"cooldown")
 g.restart(0)
 expect(g.ride.embers==0 and g.ride.shaft==0,"reset")
 g.on_run=true
 g.camp.begin(1)
 g.camp.a.hp=[100,100,100,100,100]
 g.camp.a.rooms=[1,2]
 g.depart_camp()
 key(KEY_2)
 key(KEY_3)
 key(KEY_SPACE)
 for i in range(114):g._process(.05)
 key(KEY_V)
 key(KEY_ESCAPE)
 expect(g.live and not g.panel,"resume without focus loss")
 key(KEY_V)
 g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 key(KEY_ESCAPE)
 expect(not g.live and not g.panel,"cannot unpause after focus loss")
 key(KEY_SPACE)
 await snap("dawn")
 if g.live:key(KEY_SPACE)
 var state=[g.s.t,g.s.x,g.s.temp,g.s.used,g.s.commands.duplicate(),g.ride.shaft,g.phase]
 key(KEY_V)
 expect(g.panel=="photo" and not g.live,"viewfinder pause")
 key(KEY_LEFT)
 expect(g.photo.light==4,"cycle")
 await snap("finder")
 if render:
  g.photo.folder=folder
  key(KEY_P)
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  expect(not g.photo.exporting and FileAccess.file_exists(g.photo.path),"saved png")
  var image=Image.load_from_file(g.photo.path)
  var pixels=root.get_texture().get_image()
  print("PNG ",image.get_size()," framebuffer ",pixels.get_size()," viewport ",root.get_texture().get_size()," window ",root.size)
  expect(image.get_size()==pixels.get_size() and not image.is_empty(),"output resolution")
  expect(image.get_pixel(40,24)!=pixels.get_pixel(40,24),"saved without controls")
  expect(image.get_pixel(250,300)==pixels.get_pixel(250,300),"same subject")
  image.save_png(folder.path_join("night.png"))
 for i in range(1,5):
  key(KEY_0+i)
  g._process(.24)
  expect(g.photo.focus==i,"focus")
  await snap("detail%d"%i)
 key(KEY_SPACE)
 key(KEY_0)
 expect(g.photo.focus==0 and not g.live,"lock controls")
 expect(state==[g.s.t,g.s.x,g.s.temp,g.s.used,g.s.commands,g.ride.shaft,g.phase],"no simulation drift")
 key(KEY_ESCAPE)
 expect(not g.live and not g.panel,"exit while parked")
 key(KEY_V)
 key(KEY_V)
 expect(not g.live and g.panel=="","remain parked")
 for stage in [2,3,4,5]:
  g.camp.a.step=stage
  g.depart_camp()
  key(KEY_2)
  key(KEY_SPACE)
  for k in range(210):g._process(.05)
  await snap("stage%d"%stage)
  expect(g.s.t==210,"normal drive")
 g.on_run=false
 g.restart(1)
 g.s.command(3)
 key(KEY_V)
 key(KEY_1)
 expect(g.photo.focus==0,"no detached focus")
 key(KEY_ESCAPE)
 g.motion=false
 key(KEY_SPACE)
 for k in range(30):g._process(.05)
 await snap("reduced")
 expect(g.s.t==30,"reduced")
 g.release_audio()
 g.free()
 print("Landscape tests ",checks," failures=",fails)
 quit(int(fails>0))
