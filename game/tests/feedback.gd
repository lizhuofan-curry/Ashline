extends "res://tests/combat.gd"
func pointer(x,mode):
 var ev=InputEventMouseMotion.new() if mode==1 else InputEventMouseButton.new()
 ev.position=Vector2(x,769)
 ev.button_mask=MOUSE_BUTTON_MASK_LEFT if mode!=2 else 0
 if mode!=1:
  ev.pressed=mode==0
  ev.button_index=MOUSE_BUTTON_LEFT
 root.push_input(ev,true)
func drive(motion):
 g.motion=motion
 var f=g.freight.f
 press(KEY_1)
 press(KEY_SPACE)
 var braking=false
 for i in range(2700):
  if not g.live:break
  if g.s.v>12.7 and not f.passed and f.notch==0:press(KEY_2)
  if f.left()+9<=f.stopping() and not braking:
   braking=true
   press(KEY_3)
  ticks(1)
  if motion and i==324:await snap("cab17")
  if motion and braking and f.train.v>4 and f.train.v<4.1:await snap("braking")
 verify(f.success,"delivery")
 return [g.s.x,g.s.v,g.s.t,g.s.used,f.score,f.peak]
func run():
 folder=OS.get_environment("ASHLINE_TEST_DIR")
 render=DisplayServer.get_name()!="headless" and folder!=""
 path=(folder if folder else "user://").path_join("feedback-%d.dat"%Time.get_ticks_usec())
 spawn()
 var audio=g.machinery
 audio.attach(g)
 verify(audio.voices.size()==8 and audio.transients.size()==10 and audio.transients.has("joint") and audio.transients.has("thunder"),"voice bank")
 for key in audio.transients:
  var peak=0
  var data=audio.transients[key].data
  for i in range(0,data.size(),2):peak=maxi(peak,absi(data.decode_s16(i)))
  verify(peak>1500 and peak<32767,key)
 audio.cue("lever",0)
 verify(audio.cursor==0,"mute")
 audio.cue("shot",.5)
 audio.cue("plate",.5)
 verify(audio.cursor==2 and audio.voices[0].stream!=audio.voices[1].stream,"overlap")
 audio.silence()
 verify(not audio.voices.any(func(v):return v.playing),"silence")
 press(KEY_F)
 press(KEY_ENTER)
 var f=g.freight.f
 var desk=g.freight.console
 var motion=g.freight.motion
 await click("gear1")
 verify(f.notch==1 and not desk.dragging,"click")
 pointer(540,0)
 pointer(733,1)
 verify(desk.dragging and f.notch==2,"slide")
 pointer(1150,1)
 pointer(1150,2)
 verify(f.notch==3 and not desk.dragging and not g.live,"clamp")
 pointer(730,0)
 g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 verify(not desk.dragging,"focus release")
 press(KEY_1)
 ticks(5)
 verify(desk.handle==0 and not g.s.t,"preselect")
 var first=await drive(true)
 verify(Array(motion.z).size()==14 and Array(motion.z).max()<=4 and Array(motion.z).min()>=-4 and Array(motion.z).max()!=Array(motion.z).min(),"springs")
 press(KEY_R)
 verify(Array(motion.z).max()==0 and Array(motion.z).min()==0,"reset")
 var second=await drive(false)
 verify(first==second,"freight parity")
 print("Freight parity ",first)
 press(KEY_ESCAPE)
 press(KEY_ESCAPE)
 var traces=[]
 for full in [true,false]:
  g.motion=full
  press(KEY_H)
  press(KEY_1)
  var d=g.freight.duel
  var fx=g.freight.motion
  press(KEY_SPACE)
  await click("fire")
  ticks(1)
  verify((fx.recoil>0)==full and (fx.offset.length()>0)==full,"recoil")
  if full:await snap("salvo")
  ticks(8)
  verify(d.hp[2]==2 and (fx.bursts.size()==1)==full,"hit")
  press(KEY_SPACE)
  var freeze=fx.offset
  ticks(5)
  verify(d.age==9 and fx.offset==freeze,"freeze")
  press(KEY_SPACE)
  for i in range(420):
   if not g.live:break
   if d.incoming==6 and not d.recharge:press(KEY_K)
   if not d.reload_ticks and not d.locked:press(KEY_J)
   ticks(1)
   if full and d.age==46:await snap("breach")
   if full and d.age==77:await snap("guard17")
   if full and d.age==94:await snap("battle17")
  verify(d.result=="击破铁棺号","victory")
  traces.append([d.age,d.payout,g.s.t,g.s.used,d.shots,d.blocks,d.impacts])
  ticks(3)
  if full:await snap("blast17")
  ticks(26)
  verify(fx.bursts.is_empty() and fx.offset==Vector2.ZERO,"settle")
  press(KEY_ESCAPE)
  press(KEY_ESCAPE)
 verify(traces[0]==traces[1],"combat parity")
 print("Combat parity ",traces[0])
 g.release_audio()
 g.free()
 if FileAccess.file_exists(path+".yard"):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".yard"))
 print("Feedback checks ",checks," failures=",errors)
 quit(int(errors>0))
