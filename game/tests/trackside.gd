extends "res://tests/phone.gd"

func draw_frame():
 g.queue_redraw()
 await process_frame
 await process_frame
func point(x,y):
 return g.get_global_transform_with_canvas()*Vector2(x,y)
func wheel(up,x=540):
 var event=InputEventMouseButton.new()
 event.button_index=MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
 event.position=point(x,382)
 event.pressed=true
 g._input(event)
func drag_switch(x,d):
 var p=point(x,555)
 var q=point(x+d,555)
 finger(0,p,true)
 drag(0,q)
 finger(0,q,false)
func stick():
 var e=InputEventJoypadButton.new()
 e.pressed=true
 e.button_index=JOY_BUTTON_RIGHT_STICK
 g._input(e)
func physics():
 var r=g.ride
 var s=g.s
 var f=s.forces()
 var unladen=r.tonnes(s,0)
 s.habitat_kg=1500.
 verify(is_equal_approx(r.tonnes(s,0)-unladen,1.5),"habitat load")
 s.habitat_kg=0.
 for i in range(50):r.step(s,f)
 verify(r.stretch[2]>r.stretch[1] and r.stretch[1]>r.stretch[0] and r.stretch[0]>0,"cumulative draft force")
 verify(r.displacement(0)<r.displacement(2) and r.displacement(3)==0,"anchored locomotive")
 f[3]=-1.2
 for i in range(50):r.step(s,f)
 verify(r.stretch[2]<0 and r.displacement(0)>0 and r.stretch[2]>=-.08,"buffer compression is limited")
 s.lost=true
 r.step(s,f)
 verify(r.stretch[0]==0. and r.rate[0]==0.,"uncoupled")
 s.lost=false
 s.x=0.
 r.reset(s)
 verify(r.displacement(0)==0. and not r.strike and not r.joint,"reset")
 s.v=12.
 for i in range(100):
  s.x+=.6
  r.step(s,s.forces())
  if r.strike:
   verify(r.joint>0,"seam pulse")
   r.step(s,s.forces())
   verify(not r.strike,"no double strike")
   break
 verify(r.joint>0,"distance triggered joint")
func run():
 folder=OS.get_environment("ASHLINE_TEST_DIR")
 render=DisplayServer.get_name()!="headless" and folder!=""
 path=(folder if folder else "user://").path_join("journey-%d.dat"%Time.get_ticks_usec())
 spawn()
 g.restart(0)
 physics()
 g.restart(0)
 await draw_frame()
 var reference=[g.s.t,g.s.code(),g.s.mass(),g.s.temp]
 wheel(true)
 ticks(3)
 verify(g.photo.target>g.photo.cab and g.photo.cab>1.,"wheel smoothing")
 ticks(16)
 verify(is_equal_approx(g.photo.cab,1.14),"wheel settles")
 press(KEY_0)
 ticks(16)
 verify(g.photo.cab==1. and g.photo.left==0.,"wide shortcut")
 g.nav.screen=""
 g.pad_active=true
 g.nav.selected="2"
 stick()
 ticks(16)
 verify(g.photo.cab==1.5 and absf(g.photo.left+448.)<.01,"right stick targets selected pump")
 stick()
 ticks(16)
 verify(g.photo.cab==1. and g.s.code()==reference[1],"pad zoom leaves order alone")
 g.release_audio()
 g.free()
 g=load("res://main.tscn").instantiate()
 g.record_path=path+".records"
 g.atlas.n.path=path
 g.freight.file=path+".yard"
 g.start_title=true
 g.testing=true
 g.mobile=true
 root.add_child(g)
 g.set_process(false)
 g.restart(0)
 verify(g.font is FontFile and g.font.has_char("桥".unicode_at(0)),"mobile font loaded")
 await draw_frame()
 pinch(point(460,361))
 ticks(19)
 await draw_frame()
 verify(is_equal_approx(g.photo.cab,1.5) and not g.s.heat and g.phone.pending.is_empty(),"pinch cancels press")
 var projected=g.photo.project(Rect2(386,287,320,209))
 verify(projected.size.x>460. and projected.end.y<510.,"world hitbox projected")
 var p=g.get_global_transform_with_canvas()*projected.get_center()
 finger(0,p,true)
 ticks(10)
 verify(g.phone.detail=="1","long press")
 await snap("touch_zoom")
 finger(0,p,false)
 verify(g.phone.detail=="" and [g.s.t,g.s.code(),g.s.mass(),g.s.temp]==reference,"inspection preserves simulation")
 await tap("wide")
 ticks(18)
 await draw_frame()
 verify(g.photo.cab==1.,"tap wide")
 drag_switch(546,72)
 verify(g.s.heat,"right opens")
 drag_switch(546,72)
 verify(g.s.heat,"repeat right never closes")
 drag_switch(546,-70)
 verify(not g.s.heat,"left closes")
 g.action("go")
 ticks(160)
 await draw_frame()
 finger(0,point(546,384),true)
 ticks(3)
 await draw_frame()
 finger(0,point(546,384),false)
 verify(g.s.heat,"moving carriage tap")
 ticks(220)
 verify(g.live,"moving")
 await snap("crossing")
 g.live=false
 g.action("pause")
 g.action("settings")
 await tap("vibration")
 verify(g.vibration,"haptics switch")
 await tap("motion")
 verify(not g.motion and g.car_shift(2)==0.,"reduced movement")
 await snap("touch_options")
 g.action("cab_back")
 g.action("cab_back")
 g.release_audio()
 g.free()
 spawn()
 g.restart(0)
 g.motion=false
 wheel(true)
 verify(g.photo.cab==g.photo.target and g.photo.cab>1.,"reduce motion immediate zoom")
 g.motion=true
 g.restart(1)
 verify(g.photo.cab==1.,"new run resets camera")
 var env=g.trackside
 verify(env.cover(g.s,0.)==0. and env.cover(g.s,860*.64)==1. and env.cover(g.s,860)==0.,"shelter interval")
 verify(is_equal_approx(env.cover(g.s,860*.545),.5),"portal feather")
 var strikes=[]
 for tick in range(600):
  if env.thunder(tick,g.s.DT):strikes.append(tick)
 verify(strikes==[130,394],"one distant rumble per storm pulse")
 # Drive through a real order. Leave the four switches in standard positions.
 g.action("go")
 ticks(110)
 g.action("1")
 ticks(410)
 if g.s.heat:g.action("1")
 for i in range(1200):
  if g.s.x>=535. or not g.live:break
  ticks(1)
 verify(g.live and env.cover(g.s,g.s.x)==1.,"normal order reaches gallery")
 await snap("gallery")
 g.action("photo")
 var frozen=[g.s.t,g.s.x,g.s.used,g.ride.stretch.duplicate(),g.ride.joint]
 ticks(25)
 verify(g.panel=="photo" and frozen==[g.s.t,g.s.x,g.s.used,g.ride.stretch,g.ride.joint],"photograph freezes camera physics")
 g.restart(2)
 g.live=true
 ticks(200)
 g.action("1")
 ticks(220)
 await snap("redwind")
 var expected=[]
 for reduced in [false,true]:
  g.motion=not reduced
  g.restart(0)
  g.live=true
  ticks(160)
  g.action("1")
  ticks(340)
  g.action("1")
  ticks(1400)
  var result=[g.s.code(),g.s.t,g.s.x,g.s.v,g.s.used,g.s.plates(),g.s.medal()]
  if not reduced:expected=result
  else:verify(g.s.medal()>0 and expected==result,"same replay, arrival, energy and score in both modes")
 g.release_audio()
 g.free()
 print("Trackside checks ",checks," failures=",errors)
 quit(int(errors>0))
