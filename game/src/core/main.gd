extends Node2D
const Incident=preload("res://src/world/incident.gd")
var chosen=1
var tour_risk=0
const Sim=preload("res://src/train/sim.gd")
const SCENERY=[preload("res://art/frost.png"),preload("res://art/ridge.png"),preload("res://art/valley.png")]
const CARS=preload("res://art/train.png")
const ATLAS=[Rect2(12,258,598,291),Rect2(645,200,598,349),Rect2(12,779,598,287),Rect2(620,775,634,293)]
const GOLD=Color("ffcc7a")
const ICE=Color("8be4df")
const INK=Color("08151e")
const PALE=Color("c7d6df")
const RED=Color("ff8e63")
var mobile=OS.has_feature("android")
const Tower=preload("res://src/ui/white_tower.gd")
var story=preload("res://src/world/story.gd").new()
var deck=preload("res://src/ui/deck.gd").new()
var achievements=preload("res://src/core/achievements.gd").new()
var phone=preload("res://src/ui/phone.gd").new()
var font=SystemFont.new()
var s=Sim.new()
var live=false
var held=false
var panel=""
var info=false
var clean=false
var mute=false
var phase=0.0
var hits=[]
var last_mouse=Vector2.INF
var ghost=[]
var rival=""
var note=""
var best=ConfigFile.new()
var record_path="user://records.ini"
var sample=AudioStreamPlayer.new()
var sounds=[]
var testing=false
var warn=false
var track=AudioStreamPlayer.new()
const Cab=preload("res://src/ui/cab.gd")
const Stock=preload("res://src/train/rolling_stock.gd")
var world=preload("res://src/world/world.gd").new()
var photo=preload("res://src/ui/viewfinder.gd").new()
var scenery_fx=preload("res://src/ui/panorama.gd").new()
var manifest=preload("res://src/crew/manifest.gd").new()
var onboard=preload("res://src/crew/onboard.gd").new()
var atlas=preload("res://src/ui/railmap.gd").new()
const Yard=preload("res://src/train/marshalling.gd")
var freight=Yard.new()
var saved_yard
var saved_train
var saved_atlas
var lab=preload("res://src/combat/armory.gd").new()
const Hunt=preload("res://src/combat/bounty.gd")
var from_lab=false
func practice(rescue=false,boss=0):
 if saved_yard==null:
  saved_atlas=atlas
  saved_yard=freight
  saved_train=s
 atlas=preload("res://src/ui/railmap.gd").new()
 freight=Yard.new()
 atlas.enabled=true
 var n=atlas.n
 n.start_world(2)
 if lab.testing_kit:n.a.tech=lab.data.duplicate(true)
 n.target=2 if boss==2 else 1
 var f=freight.f
 f.decode("FT1-01-200040" if rescue else f.STOCK[n.target-1])
 freight.start(self)
 for i in range(1400):
  if n.interrupt(f):break
  if boss!=2 and f.train.v>=12.65:f.notch=1
  f.step()
 if rescue:
  n.decide(0,f)
  scenery_fx.event=-1
  f.damage.strike(f,0)
  f.train.v=11.2
  f.notch=1
  live=false
  queue_redraw()
 elif n.fight(f,boss>0):freight.engage(self)
func exit_practice():
 var hunt=freight.duel!=null and freight.duel.boss>0
 atlas=saved_atlas
 freight=saved_yard
 s=saved_train
 saved_train=null
 ride.reset(s)
 photo.reset_cab()
 saved_atlas=null
 saved_yard=null
 if hunt:
  panel="bounty"
  lab.testing_kit=false
  live=false
  queue_redraw()
 elif lab.testing_kit:
  lab.testing_kit=false
  panel="tech"
  live=false
  lab.note="演练结束    /    可更换装备再次试射"
 else:go_title()
 queue_redraw()
var ride=preload("res://src/train/ride.gd").new()
var stage_audio=preload("res://src/audio/soundstage.gd").new()
var machinery=preload("res://src/audio/machinery.gd").new()
var clock_time=0.0
var volume=8
var ambience=7
var motion=true
var vibration=false
var pad_device=-1
var last_pulse=-500
func pulse():
 if testing or not vibration:return
 var now=Time.get_ticks_msec()
 if now-last_pulse<110:return
 last_pulse=now
 if pad_active and pad_device in Input.get_connected_joypads():
  Input.start_joy_vibration(pad_device,.36,.17,.065)
 elif mobile and OS.get_name()=="Android":
  Input.vibrate_handheld(32)

var to_title=false
var focus_item=0
const Practice=preload("res://src/ui/practice.gd")
const Driving=preload("res://src/ui/driving.gd")
var mouse_focus=true
var pad_active=false
var nav=preload("res://src/ui/navigation.gd").new()
var learned=false
var drag_id=""
var drag_origin=Vector2.ZERO
var options_origin=""
var prefs_error=""
var start_title=false
var closing=false
func _ready():
 if not mobile:get_window().min_size=Vector2i(820,462)
 get_tree().auto_accept_quit=false
 if mobile:
  get_tree().quit_on_go_back=false
  font=load("res://android_only/NotoSansSC-Regular.otf")
 elif DisplayServer.get_name()=="headless":
  font=ThemeDB.fallback_font
 else:
  font.font_names=PackedStringArray(["PingFang SC","Microsoft YaHei","Noto Sans CJK SC","Arial Unicode MS"])
  font.font_weight=550
 if FileAccess.file_exists(record_path):best.load(record_path)
 achievements.open(record_path+".achievements")
 var saved_design=best.get_value("yard","blueprint",Sim.STOCK)
 if Sim.valid_design(saved_design):blueprint=saved_design
 s.setup(blueprint)
 add_child(sample)
 add_child(track)
 # Repeating wheel impacts on rail joints. Pitch follows ground speed.
 var joint_audio=AudioStreamWAV.new()
 joint_audio.format=AudioStreamWAV.FORMAT_16_BITS
 joint_audio.mix_rate=22050
 var raw=PackedByteArray()
 raw.resize(44100)
 var noise=RandomNumberGenerator.new()
 noise.seed=539
 for i in range(22050):
  var u=i/22050.0
  var q=fposmod(u,0.5)
  var delta=q if q<.14 else q-.14
  var hit=(0.55 if q>=.14 else 1.0)*exp(-35*delta)
  var signal_value=(hit*(sin(500*delta)+.34*sin(1850*delta))+.075*sin(220*u)+noise.randf_range(-1,1)*(.039+hit*.52))
  raw.encode_s16(i*2,int(6500*signal_value))
 joint_audio.data=raw
 joint_audio.loop_mode=AudioStreamWAV.LOOP_FORWARD
 joint_audio.loop_end=22050
 track.stream=joint_audio
 track.volume_db=-11
 for freq in [215,410,630,105,845]:
  var a=AudioStreamWAV.new()
  a.format=AudioStreamWAV.FORMAT_16_BITS
  a.mix_rate=22050
  var buf=PackedByteArray()
  buf.resize(6300)
  for i in range(3150):
   var t=i/22050.0
   buf.encode_s16(2*i,int(5900*sin(TAU*freq*t*(1-1.3*t))*exp(-35*t)))
  a.data=buf
  sounds.append(a)
 # Twin relay bells for incoming dispatches, driven by the physical tick.
 var bell=AudioStreamWAV.new()
 bell.format=AudioStreamWAV.FORMAT_16_BITS
 bell.mix_rate=22050
 var ring=PackedByteArray()
 ring.resize(26460)
 for i in range(13230):
  var u=i/22050.0
  var a=fmod(u,0.22)
  var strike=(sin(TAU*710*a)+0.43*sin(TAU*1711*a))*exp(-18*a)
  ring.encode_s16(2*i,int(5300*strike) if u<0.44 else 0)
 bell.data=ring
 sounds.append(bell)
 var args=OS.get_cmdline_user_args()
 if (get_tree().current_scene==self or start_title) and not (OS.is_debug_build() and ("--travel-preview" in args or "--yard-preview" in args)):
  load_prefs()
  focus_item=1 if learned else 0
  panel="title"
 if not testing:
  machinery.attach(self)
  stage_audio.attach(self)
 ride.reset(s)
 photo.reset_cab()
 if OS.is_debug_build() and "--travel-preview" in args:
  testing=true
  transient=true
  var out=args[args.find("--travel-preview")+1]
  for n in range(7):
   if n==0:show_panel("dispatch")
   if n==1:
    new_tour(Sim.STOCK)
    start_leg()
    while s.reason=="":
     if s.t==600 or (s.heat and s.plates()>=14):s.command(1)
     if (s.temp>87 and not s.pump) or (s.pump and s.temp<70):s.command(2)
     s.step()
    score_leg()
    show_panel("leg_result")
   if n==2:open_depot()
   if n==3:
    trade("repair")
    trade("pack")
    trade("pack")
    trade("charge")
    trade("express")
   if n==4:
    start_leg()
    s.command(1)
    for j in range(155):s.step()
   if n==5:
    while s.reason=="":
     if s.heat and s.plates()>=s.route[7]:s.command(1)
     if (s.temp>88 and not s.pump) or (s.pump and s.temp<70):s.command(2)
     s.step()
    if s.medal():
     score_leg()
     open_depot()
    else:show_panel("leg_fail")
   if n==6:
    trade("repair")
    trade("charge")
    start_leg()
    while s.reason=="":
     if s.t==600 or s.heat and s.plates()>=s.route[7]+4:s.command(1)
     if s.temp>87 and not s.pump or s.pump and s.temp<70:s.command(2)
     s.step()
    if s.medal():
     score_leg()
     open_depot()
    else:show_panel("leg_fail")
   queue_redraw()
   await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   get_viewport().get_texture().get_image().save_png(out+"/route%d.png"%n)
  get_tree().quit()
 if OS.is_debug_build() and "--yard-preview" in args:
  testing=true
  var folder=args[args.find("--yard-preview")+1]
  workshop()
  preview("201030")
  selected=2
  for n in range(7):
   if n==6:
    run_bench()
   if n==1:
    panel=""
    s=Sim.new(2)
    s.setup("201030")
    s.command(1)
    s.command(2)
    info=true
    for k in range(45):s.step()
   elif n==2:
    for k in range(15):s.step()
    show_panel("breaker")
   elif n==3:
    s.command(1)
    action("reset_grid")
    info=false
    show_panel("cut")
   elif n==4:
    action("yes")
    for k in range(160):s.step()
   elif n==5:
    workshop()
    preview("012214")
   queue_redraw()
   await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   get_viewport().get_texture().get_image().save_png(folder+"/shot%d.png"%n)
  get_tree().quit()
 if OS.is_debug_build() and "--snapshot" in args:
  testing=true
  var index=args.find("--snapshot")
  var directory=args[index+1]
  for i in range(3):
   s=Sim.new(i)
   s.command(1)
   s.command(2)
   for step_i in range(250):s.step()
   queue_redraw()
   await RenderingServer.frame_post_draw
   queue_redraw()
   await RenderingServer.frame_post_draw
   get_viewport().get_texture().get_image().save_png(directory+"/scene%d.png"%i)
  get_tree().quit()
func sound(i):
 if mute or testing or volume<=0 or sounds.is_empty():return
 sample.volume_linear=gain()
 sample.stream=sounds[i]
 sample.play()
func release_audio():
 stage_audio.release()
 machinery.release()
 sample.stop()
 track.stop()
 sample.stream=null
 track.stream=null
 sounds.clear()
func _notification(what):
 if what==NOTIFICATION_WM_GO_BACK_REQUEST and mobile and not closing:
  phone.back(self)
  return
 if what==NOTIFICATION_WM_CLOSE_REQUEST:
  if closing:return
  closing=true
  set_process_input(false)
  live=false
  mute=true
  release_audio()
  get_tree().create_timer(0.16).timeout.connect(get_tree().quit)
 if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
  if mobile:phone.cancel(self)
  onboard.stop()
  freight.console.dragging=false
  atlas.survey.down=false
  drag_id=""
  live=false
  held=false
  queue_redraw()
func _process(delta):
 achievements.pump()
 photo.advance(self,delta)
 if mobile:phone.advance(self,delta)
 manifest.view.advance(self,delta)
 deck.advance(self,delta)
 if panel=="title" and motion:
  clock_time+=minf(.1,delta)
  queue_redraw()
 var collapsing=ride.collapse()
 if ride.update(minf(delta,.1),s) or collapsing:queue_redraw()
 var mix_gain=gain()
 var tunnel=trackside.cover(s,s.x) if panel=="" else 0.
 if not testing:
  var inside=panel in ["net_inside","net_watch"]
  machinery.mix(s,ride,mix_gain if live else 0.0,ambience*.1*(1.-.88*tunnel),delta,freight.f if panel in ["freight","net_inside","net_spur","net_watch"] else null,inside)
  stage_audio.mix(self,delta,mix_gain)
 if live and mix_gain>0 and s.v>.25:
  track.volume_linear=mix_gain*(.19 if panel in ["net_inside","net_watch"] else .36+.12*tunnel)
  track.pitch_scale=clampf(s.v/12.0,0.35,2.7)
  if not track.playing:track.play()
 elif track.playing:track.stop()
 if panel=="net_spur":
  atlas.siding.advance(self,delta)
  return
 if panel=="net_watch":
  if live:freight.advance(self,delta*(.25 if atlas.n.watch.slow else 1.0))
  return
 if panel=="net_inside":
  onboard.travel(self,minf(.1,delta))
  if onboard.emergency and live:freight.advance(self,delta*(.25 if onboard.slow else 1.0))
  return
 if atlas.enabled and panel in ["net_dock","freight"]:scenery_fx.tick(self,delta)
 if panel in ["works","freight"]:
  freight.advance(self,delta)
  if last_mouse!=get_local_mouse_position():
   last_mouse=get_local_mouse_position()
   queue_redraw()
  return
 if live:
  phase+=minf(delta,0.25)
  while phase>=Sim.DT and live:
   phase-=Sim.DT
   var previous=s.trips
   var cue=s.incident.cue if s.incident else 0
   var forces=s.forces()
   s.step()
   ride.step(s,forces)
   if ride.strike and ride.joint>.12 and panel=="":
    machinery.cue("joint",mix_gain*(.34+tunnel*.19)*ride.joint,.91+ride.joint*.12-tunnel*.24)
   if s.m==1 and panel=="" and trackside.thunder(s.t,s.DT):
    machinery.cue("thunder",mix_gain*ambience*.062*(1.-tunnel*.86))
   deck.tick(self)
   if s.incident and cue!=s.incident.cue:sound(5)
   if s.trips!=previous:
    sound(4)
    if s.reason=="":
     phase=0.0
     show_panel("breaker")

   if s.temp>=90 and not warn:
    warn=true
    sound(4)
   if s.temp<85:warn=false
   if s.reason!="":
    live=false
    if story.active:Tower.arrive(self)
    elif on_run:
     if s.medal():arrive_camp()
     else:show_panel("camp_fail")
    elif touring:
     if s.medal():
      score_leg()
      show_panel("leg_result")
     else:show_panel("leg_fail")
    else:
     if not deck.stage:save_result()
     elif s.medal() and not learned:
      learned=true
      save_prefs()
     show_panel("result")
    queue_redraw()
    if s.reason==Incident.FAIL[0]:
     if motion:ride.begin_crash()
     machinery.fx(0,gain())
    else:sound(2 if s.medal() else 3)
 if live or last_mouse!=get_local_mouse_position():
  last_mouse=get_local_mouse_position()
  queue_redraw()
func result_physics_summary():
 var parts=["峰温 %.1f°C"%s.peak,"耗电 %.2f kWh"%(s.used+s.extra_used)]
 if s.trips:parts.append("跳闸 %d 次"%s.trips)
 if s.incident and s.m==0:parts.append("入桥 %.1f km/h"%(s.v*3.6))
 return " · ".join(parts)

var result_notice=""
var record_delta=""
var return_to_report=false
const SHARE_MARK="挑战码  "
func result_summary():
 var rank=s.medal()
 var title=["未送达","铜章","银章","金章"][rank]
 if s.incident:title+=" · "+Incident.NAMES[s.m]+" %02d"%s.incident.bulletin
 return "灰烬桥 · %s · %s\n%s · 用时 %.2f 秒 · 钢板 %d/%d\n%s\n%s\n%s%s"%[s.route[0],title,"交付完成" if rank else s.reason,s.t/20.,s.plates(),s.route[7],result_physics_summary(),next_tip(),SHARE_MARK,s.code()]

func next_tip():
 var gap=s.route[7]-s.plates()
 match s.medal():
  1:return "下次保住尾厢，交付达标即可拿银章。"
  2:return "保住尾厢，再多交 %d 块钢板就能拿金章。"%(4+gap)
  3:return "金章到手！复制行车记录，邀朋友挑战你的用时。"
 match s.reason:
  "钢板不足":
   if not s.present(1):return "熔炉随尾厢脱离了。下次备齐钢板后再脱钩。"
   if s.work==0:return "还差 %d 块。下次%s，炼够 %d 块再关炉。"%[gap,"发车前先开炉" if s.m==1 else "提速后打开熔炉",s.route[7]]
   return "还差 %d 块，提早约 %.1f 秒开炉，够数后再关炉。"%[gap,(s.route[7]*600.-s.work)/(.68*s.furnace_kw())]
  "冷却回路过热":return "冷却液达到 105°C。下次在 90°C 前开泵，必要时关炉。"
  "风暴追上列车":return "还差 %d 米。上坡前先提速，钢板够数就关炉。"%ceili(s.incident.distance_left(s) if s.incident else s.route[5]-s.x)
  "失电停车":return "电量耗尽，列车未能滑到终点。按需开泵，减少空耗。"
  "坡口验货未通过":return "344 米处还差 %d 块钢板。试试发车前开炉。"%(6-s.plates())
  "桥跨坍塌","积雪困车","机舱失火":return Incident.HINTS[s.m]
  _:return s.route[10]

func retry_preservation():
 return "重试保留编组、研究和路线进度"

func save_result():
 if not testing:
  achievements.record_result({"success":s.medal()>0,"rank":s.medal(),"peak":s.peak,"trips":s.trips,"incident":s.incident!=null})
  result_notice=achievements.take_notice()
 if s.medal()==0 or testing:return
 var name_key=s.record_key()
 var score=s.medal()*10000-s.t
 var dirty=false
 if s.incident:
  var key="%02d-%d"%[s.incident.bulletin,s.m]
  if score>best.get_value("storm",key,0):
   best.set_value("storm",key,score)
   dirty=true
  if s.incident.support and not best.has_section_key("aid",key):
   best.set_value("aid",key,true)
   dirty=true
 var previous=best.get_value("best",name_key,0)
 if previous and floori((previous+9999)/10000.)==s.medal():
  var delta=(score-previous)/20.
  record_delta=("刷新纪录，快 %.2f 秒"%delta if delta>0 else ("追平纪录" if not delta else "距同章纪录 %.2f 秒"%-delta))
 elif score>previous:record_delta="本线新纪录" if previous else "首次交付"
 if score>previous:
  best.set_value("best",name_key,score)
  dirty=true
 if dirty and best.save(record_path)!=OK:push_warning("无法保存本局成绩")
func restart(i,n=0,keep=false,order_id=0):
 deck.reset()
 result_notice=""
 record_delta=""
 return_to_report=false
 drag_id=""
 if keep and s.incident:order_id=s.incident.bulletin
 queue_redraw()
 if not keep:
  ghost.clear()
  rival=""
 phase=0
 warn=false
 var previous_design=s.design if keep else blueprint
 var classic=keep and s.classic
 s=Sim.new(i,n)
 s.setup(previous_design,classic)
 if order_id:s.enable_risk(order_id)
 ride.reset(s)
 photo.reset_cab()
 to_title=false
 live=false
 held=false
 info=false
 panel=""
 note=""
func challenge(text):
 if text.length()>14000:return false
 var value=text.strip_edges()
 if value.begins_with("灰烬桥 · "):
  var last=value.get_slice("\n",value.get_slice_count("\n")-1)
  if not last.begins_with(SHARE_MARK):return false
  value=last.trim_prefix(SHARE_MARK)
 var decoded=Sim.decode(value)
 if decoded.is_empty():return false
 var o=Sim.new(decoded[0],decoded[1])
 o.setup(decoded[4],decoded[5])
 if decoded[6]:o.enable_risk(decoded[6])
 var stride=o.stride()
 var cmds=decoded[2]
 var trail=[]
 var outcome=""
 if decoded[3]:
  trail.append(0.0)
  var k=0
  while o.reason=="":
   while k<cmds.size() and floori(cmds[k]/float(stride))==o.t:
    o.command(cmds[k]%stride)
    k+=1
   o.step()
   trail.append(o.x)
  if k!=cmds.size() or o.commands.size()!=k:return false
  outcome=Sim.MEDALS[o.medal()]+" %.2f 秒"%(o.t/20.0)+(" · 救援" if o.incident and o.incident.support else "")
 restart(decoded[0],decoded[1])
 s.setup(decoded[4],decoded[5])
 if decoded[6]:s.enable_risk(decoded[6])
 ghost=trail
 rival=outcome
 return true
func show_panel(which):
 if panel=="result" and which in ["share","yard"]:return_to_report=true
 drag_id=""
 queue_redraw()
 if panel=="":held=live
 live=false
 panel=which
 note=""
func dismiss():
 queue_redraw()
 if return_to_report and panel in ["share","yard"]:
  return_to_report=false
  show_panel("result")
  return
 if to_title and panel in ["yard","dispatch","risk","maps","share","manual"]:
  go_title()
  return
 live=held and s.reason==""
 panel=""
 note=""
func action(id):
 queue_redraw()
 if deck.act(self,id):return
 if Tower.act(self,id):return
 if id=="bounty" and panel in ["title","tech"]:
  from_lab=panel=="tech"
  panel="bounty"
  return
 if panel=="bounty" and id!="screen":
  if id=="back":panel="tech" if from_lab else "title"
  elif id in ["boss1","boss2"]:
   lab.testing_kit=from_lab
   practice(false,int(id.right(1)))
  return
 if panel=="tech" and id!="screen":
  lab.act(self,id)
  return
 if panel=="title" and id=="lab":
  lab.open(self,true)
  return
 if panel=="title" and id=="rescue":
  practice(true)
  return
 if panel=="title" and id=="drill":
  practice()
  return
 if panel=="title" and id=="network":
  atlas.open(self)
  return
 if panel=="net_watch" and id!="screen":
  manifest.act(self,id)
  return
 if panel=="net_inside" and id!="screen":
  onboard.act(self,id)
  return
 if panel=="net_dock" and id!="screen":
  if id=="skip":scenery_fx.finish(self)
  return
 if panel.begins_with("net_") and id!="screen":
  atlas.act(self,id)
  return
 if panel=="title" and id=="free_build":
  freight.open(self)
  return
 if panel in ["works","freight"] and id!="screen":
  freight.act(self,id)
  return
 if campaign_action(id):return
 if cab_action(id):return
 if risk_action(id):return
 if tour_action(id):return
 if panel=="yard" and id!="back" and id!="screen":
  yard_action(id)
  return
 match id:
  "yard_return":panel="yard"
  "yard":workshop()
  "breaker":
   if s.tripped>=0:show_panel("breaker")
  "reset_grid":
   if s.tripped>=0 and s.reset_blocker()<0:
    s.command(4)
    dismiss()
    sound(0)
  "go":
   if s.reason!="":restart(s.m,s.variant,true)
   else:
    live=not live
    sound(0)
  "retry":restart(s.m,s.variant,true)
  "next":restart((s.m+1)%3,0,false,s.incident.bulletin if s.incident else 0)
  "photo":photo.open(self)
  "wide":photo.magnify(self,Vector2(720,390),.5)
  "hide":clean=not clean
  "meter":info=not info
  "sound":
   mute=not mute
   save_prefs()
   sound(1)
  "screen":DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
  "maps","manual","share":show_panel(id)
  "back":dismiss()
  "licenses":
   var dialog=AcceptDialog.new()
   dialog.title="Godot Engine · 第三方许可"
   dialog.size=Vector2i(740,450)
   var licenses=TextEdit.new()
   licenses.editable=false
   licenses.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
   licenses.text=Engine.get_license_text()
   licenses.text+="\n\nNoto Sans SC\n"+FileAccess.get_file_as_string("res://android_only/OFL.txt")
   for lib in Engine.get_license_info():
    licenses.text+="\n\n"+lib+"\n"+Engine.get_license_info()[lib]
   dialog.add_child(licenses)
   add_child(dialog)
   dialog.confirmed.connect(dialog.queue_free)
   dialog.canceled.connect(dialog.queue_free)
   dialog.popup_centered()
  "yes":
   s.command(3)
   dismiss()
   sound(3)
  "copy":
   DisplayServer.clipboard_set(s.code())
   note="已复制挑战码"
  "copy_result":
   if panel=="result":
    var summary=result_summary()
    DisplayServer.clipboard_set(summary)
    if not testing:
     achievements.record_share()
     achievements.publish_result(summary.get_slice("\n",0))
     var unlocked=achievements.take_notice()
     if unlocked:result_notice=unlocked
    note="已复制本局行车记录"
  "load":
   if not challenge(DisplayServer.clipboard_get()):note="需要有效的 AS6、AS4 或 AS2 挑战码"
  "new":
   var z=randi_range(1,77)
   while z==s.variant or (s.m==1 and z in Sim.EXCLUDED):z=randi_range(1,77)
   restart(s.m,z)
  "0","1","2":
   if s.on_grid() and s.reason=="":
    var count=s.commands.size()
    s.command(int(id))
    if s.commands.size()>count:
     pulse()
     machinery.fx(1,gain())
  "3":
   if not s.lost and s.reason=="":show_panel("cut")
  _:
   if id.begins_with("line"):restart(int(id.right(1)))
func _input(e):
 if mobile:
  if e is InputEventScreenTouch or e is InputEventScreenDrag:
   phone.route(self,e)
   return
  if e is InputEventMouse and e.device==-1:return
 controls(e)
func controller_key(e):
 if not (e is InputEventJoypadButton and e.pressed):return 0
 match e.button_index:
  JOY_BUTTON_A:return KEY_ENTER
  JOY_BUTTON_B:return KEY_ESCAPE
  JOY_BUTTON_DPAD_UP:return KEY_UP
  JOY_BUTTON_DPAD_DOWN:return KEY_DOWN
  JOY_BUTTON_DPAD_LEFT:return KEY_LEFT
  JOY_BUTTON_DPAD_RIGHT:return KEY_RIGHT
 return 0

func controls(e):
 if e is InputEventJoypadButton and e.pressed:
  if not pad_active:nav.clear()
  pad_active=true
  pad_device=e.device
  mouse_focus=false
  queue_redraw()
  var code=controller_key(e)
  if panel=="title":
   deck.nav(self,code)
   return
  if ride.collapse():
   if code in [KEY_ENTER,KEY_ESCAPE]:ride.crash=ride.DURATION
   return
  if code==KEY_ESCAPE:
   if live and panel in ["freight","net_spur","net_watch","net_inside"]:
    live=false
    return
   e=InputEventKey.new()
   e.keycode=KEY_ESCAPE
   e.pressed=true
  else:
   if code:nav.navigate(self,code)
   elif deck.stage and panel=="" and e.button_index==JOY_BUTTON_START:action("go")
   else:nav.shortcut(self,e.button_index)
   return
 elif e is InputEventKey and e.pressed and not e.echo:
  if pad_active:
   pad_active=false
   nav.clear()
   queue_redraw()
  if not (e.meta_pressed or e.ctrl_pressed or e.alt_pressed):
   if panel not in ["title","net_watch","net_inside"] and (e.keycode==KEY_TAB or (nav.keyboard and (e.keycode in nav.DIRECTIONS or e.keycode==KEY_ENTER))):
    nav.navigate(self,e.keycode,e.shift_pressed)
    return
   if e.keycode==KEY_ESCAPE:nav.clear()
 elif e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length_squared()>0):
  if pad_active or nav.keyboard:queue_redraw()
  pad_active=false
  mouse_focus=true
  nav.clear()
 if photo.available(self) and drag_id=="":
  if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   var at=get_global_transform_with_canvas().affine_inverse()*e.position
   if at.y>116 and at.y<510:photo.magnify(self,at,1.14 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.14)
   return
  if e is InputEventKey and e.pressed and e.keycode==KEY_0 and not (e.meta_pressed or e.ctrl_pressed or e.alt_pressed):
   action("wide")
   return
 if panel=="net_map" and not atlas.locked and atlas.survey.pointer(self,e):return
 var desk=freight.console
 if desk.dragging:
  if panel not in ["freight","net_spur"] or freight.f.reason or (freight.duel!=null and freight.duel.result) or (e is InputEventKey and e.pressed):
   desk.dragging=false
  elif e is InputEventMouseMotion:
   if e.button_mask&MOUSE_BUTTON_MASK_LEFT:desk.drag(self,get_global_transform_with_canvas().affine_inverse()*e.position)
   else:desk.dragging=false
   return
  elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
   desk.dragging=false
   queue_redraw()
   return
 if panel=="net_inside" and e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
  manifest.view.adjust(self,1.11 if e.button_index==MOUSE_BUTTON_WHEEL_UP else .9)
  return
 if panel=="net_inside" and e is InputEventKey and e.keycode!=KEY_F11:
  onboard.input(self,e)
  return
 if e is InputEventMouseMotion:return
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed and drag_id!="":
  var dx=(get_global_transform_with_canvas().affine_inverse()*e.position).x-drag_origin.x
  var id=drag_id
  drag_id=""
  var status=[s.drive,s.heat,s.pump][int(id)]
  if panel=="" and (absf(dx)<6 or (dx>0)!=status):action(id)
  queue_redraw()
  return
 var keydown=e is InputEventKey and e.pressed and not e.echo
 if ride.collapse():
  if (keydown and e.keycode in [KEY_SPACE,KEY_ESCAPE,KEY_ENTER]) or (e is InputEventMouseButton and e.pressed):
   ride.crash=ride.DURATION
   queue_redraw()
  return
 if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
  for target in hits:
   if target[0].has_point(get_global_transform_with_canvas().affine_inverse() * e.position) and target[2]==panel:
    if panel in ["freight","net_spur"] and target[1].begins_with("gear"):
     desk.dragging=true
     desk.drag(self,get_global_transform_with_canvas().affine_inverse()*e.position)
    elif not mobile and panel=="" and target[1] in ["0","1","2"] and target[0].position.y>510:
     drag_id=target[1]
     drag_origin=get_global_transform_with_canvas().affine_inverse()*e.position
     queue_redraw()
    else:action(target[1])
    return
 if not (e is InputEventKey and e.pressed and not e.echo):return
 if e.meta_pressed or e.ctrl_pressed or e.alt_pressed:return
 if e.keycode==KEY_F11:action("screen")
 elif deck.guide_input(self,e):return
 elif panel.begins_with("story_"):
  if e.keycode==KEY_ESCAPE:action("story_back")
  elif e.keycode==KEY_ENTER or e.keycode in nav.DIRECTIONS:nav.navigate(self,e.keycode)
  elif e.keycode==KEY_SPACE and panel=="story_fail":action("retry")
 elif panel=="medals":
  if e.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_SPACE]:action("back")
 elif panel=="radio":
  if e.keycode==KEY_ESCAPE:action("back")
  elif e.keycode in [KEY_1,KEY_2]:action("repair_call" if e.keycode==KEY_1 else "battle_call")
 elif panel=="bounty":
  if e.keycode==KEY_ESCAPE:action("back")
  elif e.keycode in [KEY_1,KEY_2]:action("boss"+str(1+e.keycode-KEY_1))
 elif panel=="tech":lab.key(self,e.keycode)
 elif panel=="net_watch":manifest.key(self,e.keycode)
 elif panel=="net_dock":
  if e.keycode in [KEY_ENTER,KEY_ESCAPE,KEY_SPACE]:action("skip")
 elif panel.begins_with("net_"):atlas.key(self,e.keycode)
 elif panel in ["works","freight"]:freight.key(self,e.keycode)
 elif panel=="photo":photo.key(self,e.keycode)
 elif panel=="title":
  if deck.nav(self,e.keycode):return
  match e.keycode:
   KEY_H:action("bounty")
   KEY_L:action("lab")
   KEY_V:action("rescue")
   KEY_B:action("drill")
   KEY_N:action("network")
   KEY_F:action("free_build")
   KEY_S:action("survival")
   KEY_D:action("risk")
   KEY_T:action("tour")
   KEY_G:action("yard")
   KEY_M:action("maps")
 elif panel.begins_with("camp"):
  if e.keycode==KEY_ESCAPE:action("camp_back")
  elif e.keycode==KEY_ENTER and panel=="camp":action("camp_depart")
  elif e.keycode==KEY_SPACE and panel=="camp_fail":action("retry")
  elif panel=="camp_new" and e.keycode in [KEY_LEFT,KEY_RIGHT]:action("camp_prev" if e.keycode==KEY_LEFT else "camp_next")
 elif panel in ["settings","pause","quit_ask","home_ask"]:
  if e.keycode==KEY_ESCAPE:action("cab_back")
  elif e.keycode==KEY_SPACE and panel=="pause":action("cab_back")
  elif e.keycode==KEY_ENTER and panel=="home_ask":action("home")
 elif e.keycode==KEY_ESCAPE:
  if tour_escape():return
  if panel=="bench":action("yard_return")
  elif panel!="":dismiss()
  else:show_panel("pause")
 elif panel=="":
  var key={KEY_T:("leave_ask" if touring else "tour"),KEY_D:"risk",KEY_4:"resolve",KEY_5:"detour",KEY_6:"rescue",KEY_B:"breaker",KEY_G:"yard",KEY_SPACE:"go",KEY_1:"0",KEY_2:"1",KEY_3:"2",KEY_H:"hide",KEY_V:"photo",KEY_I:"meter",KEY_M:"maps",KEY_R:"retry"}
  if key.has(e.keycode):action(key[e.keycode])
 elif panel=="risk":
  var shortcuts={KEY_1:"risk_line0",KEY_2:"risk_line1",KEY_3:"risk_line2",KEY_LEFT:"risk_prev",KEY_RIGHT:"risk_next",KEY_R:"risk_roll"}
  if shortcuts.has(e.keycode):action(shortcuts[e.keycode])
 elif panel=="leg_result" and e.keycode==KEY_SPACE:open_depot()
 elif panel=="depot" and e.keycode==KEY_ENTER:action("depart")
 elif panel=="leg_fail" and e.keycode==KEY_SPACE:action("retry")
 elif panel=="result" and e.keycode==KEY_SPACE:action("retry")
 elif panel=="yard":
  var key={KEY_LEFT:"left",KEY_RIGHT:"right",KEY_ENTER:"install",KEY_1:"select_0",KEY_2:"select_1",KEY_3:"select_2"}
  if key.has(e.keycode):action(key[e.keycode])
 elif panel=="breaker":
  var key={KEY_2:"1",KEY_3:"2",KEY_ENTER:"reset_grid"}
  if key.has(e.keycode):action(key[e.keycode])
func box(x,y,w,h,color):
 draw_rect(Rect2(x,y,w,h),color)
func line(x,y,a,b,c,w=1):
 draw_line(Vector2(x,y),Vector2(a,b),c,w,true)
func text(x,y,value,size=18,color=Color.WHITE):
 var label=str(value)
 # Keep pixel text legible over snow, fire and moving scenery. The outline is
 # deliberately subtle and disabled for already-dark labels.
 if color.r+color.g+color.b>0.42:
  draw_string_outline(font,Vector2(x,y),label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,2,Color(INK,.86))
 draw_string(font,Vector2(x,y),label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)
func mid(x,y,value,size=18,color=Color.WHITE):
 text(x-font.get_string_size(str(value),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2,y,value,size,color)
# Remove only marked keyboard hints. Numbers such as prices and carriage IDs
# are part of gameplay, so never strip arbitrary digits from a label.
func control_label(label):
 if not mobile and not pad_active:return label
 for key in ["Esc","ESC","F11","空格","回车","↵","R","H","E","F","C","U","X","J","K","Q","G","P","L","M","T","D","B","V","N","S"]:
  if label.ends_with(" "+key):return label.trim_suffix(key).strip_edges()
  if label.begins_with(key+"  "):return label.trim_prefix(key).strip_edges()
 return label

func pad(x,y,w,h,label,id,active=false,lit=null):
 label=control_label(label)
 deck.button(self,x,y,w,h,label,id,active,"",17,lit)
func halo(x,y,r,color):
 for k in range(8,0,-1):
  draw_circle(Vector2(x,y),r*k/8,Color(color,0.07))
var trackside=preload("res://src/world/trackside.gd").new()
func scenery(pos,travel,elapsed,main_line=false):
 world.sample(s,pos,camp.a.step if on_run else -1,photo.light if panel=="photo" else 0)
 world.sky(self,pos,elapsed)
 if main_line:trackside.horizon(self,pos,elapsed)
 world.viaduct(self,travel)
 var shade=[Color("334a65"),Color("0b2c3b"),Color("693930")][s.m]
 for j in range(5):
  var x=posmod(405*j-pos*2.4+35,2025)-235
  var y=235+(j%3)*46
  var c=Color(shade.lerp(INK,world.dark),.65)
  line(x-21,570,x,y,c,5)
  line(x+21,570,x,y,c,5)
  line(x-41,y+30,x+41,y+30,c,5)
  for q in range(9):
   var w=4+q*1.7
   line(x-w,y+q*30,x+w+1,y+30+q*30,c,2)
   line(x+w,y+q*30,x-w-1,y+30+q*30,c,2)
  var prev=Vector2(x,y+30)
  var dest=235+((j+1)%5%3)*46
  for n in range(1,21):
   var t=n/20.0
   var next=Vector2(x+t*405,lerpf(y,dest,t)+30+180*t*(1-t))
   draw_line(prev,next,c,1.5,true)
   prev=next
 if main_line:trackside.near(self,pos,elapsed)
 for j in range(10):
  var x=j*190-fposmod(travel*24,190.0)-190
  var c=Color("213342")
  line(x,514,x+190,701,c,16)
  line(x+190,514,x,701,c,16)
  box(x,514,18,162,INK)
  box(x+4,514,7,161,c)
  for sy in [543,659]:
   box(x-4,sy,26,14,Color("354453"))
   for sx in [1,12]:box(x+sx,sy+4,3,3,Color("9c9d96"))
  box(x,536,190,8,Color("44505a"))
 box(0,495,1440,32,Color("14212c"))
 box(0,495,1440,4,Color("acb5b4"))
 box(0,501,1440,5,Color("617380"))
 for j in range(50):
  var x=j*32-fposmod(travel*24,32.0)
  box(x,506,26,16,Color("35414c"))
  box(x+4,509,3,3,PALE)
  box(x+18,509,3,3,PALE)
func car_shift(slot):
 return ride.displacement(slot) if motion and ride.crash<0 and not (slot==0 and s.lost) else 0.
func wheels(x,dist):
 box(x+10,447,294,11,INK)
 box(x+123,456,66,18,Color("182934"))
 for j in range(5):box(x+126,458+j*3,59,1,Color("58656c"))
 for side in [60,239]:
  draw_arc(Vector2(x+side+14,451),22,.1,3.04,22,INK,5,true)
 for group in [65,248]:
  for j in [-1,1]:
   var p=Vector2(x+group+j*27,472)
   draw_circle(p,23,Color("0a1017"))
   draw_arc(p,20,0,TAU,36,Color("748490"),3,true)
   for k in range(6):
    var dir=Vector2.from_angle(dist*24/22.0+TAU*k/6)
    draw_line(p,p+dir*17,Color("546573"),4,true)
   draw_circle(p,8,Color("18242b"))
   draw_circle(p,4,Color("cc9d5b"))
  box(x+group-50,460,100,7,Color("293640"))
  for j in range(3):
   box(x+group-10,459+4*j,20,3,Color("6c7377"))
  for j in [-1,1]:
   box(x+group+j*42-4,456,8,21,Color("38454c"))
  var crank=Vector2.from_angle(dist*24/22.0)*11
  draw_line(Vector2(x+group-27,472)+crank,Vector2(x+group+27,472)+crank,Color("bc9c7b"),4,true)
  for side in [-27,27]:
   var pin=Vector2(x+group+side,472)+crank
   draw_circle(pin,4.8,INK)
   draw_circle(pin,2.7,GOLD)
  box(x+group-55,449,110,10,Color("3c4b58"))
  for q in range(7):box(x+group-50+q*16,451,3,3,Color("90949c"))
func car(i,x,dist,t,slot):
 var y=450
 var h=[154,185,154,154][i]
 var pivot=Vector2(x+156,462)
 if ride.crash>=0:
  var drop=ride.fall(slot)
  var angle=drop*.00135
  photo.transform(self,pivot+Vector2(drop*.18,drop)-pivot.rotated(angle),angle)
 wheels(x,dist)
 if i==3:Stock.hardware(self,x,dist)
 if motion and ride.crash<0:
  var a=ride.z[2*slot]
  var b=ride.z[2*slot+1]
  var angle=(b-a)/183.0
  var bounce=Vector2(0,(a+b)*.5)
  photo.transform(self,pivot+bounce-pivot.rotated(angle),angle)
 box(x+5,443,302,11,INK)
 draw_texture_rect_region(CARS,Rect2(x,y-h,317,h),ATLAS[i],Color.WHITE.lerp(Color("9db5d6"),world.dark*.83))
 if i==1:Stock.furnace(self,x,t)
 if i==2:Stock.coolant(self,x,t)
 if i==0 and on_run:Station.modules(self,x)
 Stock.crew(self,x,i,t)
 if i==0 and not s.lost:
  box(x+9,415,5,8,RED)
  world.glow(self,x+11,419,28,27,Color(1,.21,.07,.66))
 if i<3 and s.gear[i]!=0:
  var device=s.gear[i]
  var paint=[PALE,ICE,Color("a0e9a3"),GOLD,Color("78beff")][device]
  box(x+12,335,33,67,INK)
  draw_rect(Rect2(x+12,335,33,67),paint,false,2)
  for j in range(4):
   box(x+17,342+j*9,23,5,paint if device!=2 or s.extra_used<(4-j)*.625 else Color("344652"))
  mid(x+28,395,["","母","电","增","冷"][device],15,paint)
 if i<3 and s.tripped>=0 and s.order.find(i)<=s.tripped and s.present(i):
  box(x+5,304,305,141,Color(INK,.58))
  mid(x+159,384,"供电中断",20,RED)
 if i==3:
  world.headlight(self,x)
  if s.incident and s.incident.burning:fire_fx(t)
  if s.drive and s.on_grid() and not (s.incident and s.incident.traction_cut(s,s.mass())):box(x+36,373,66,3,ICE)
 photo.transform(self)
func _draw():
 render_frame()
 Practice.highlight(self)
 if mobile:phone.highlight(self)
 nav.decorate(self)
func render_frame():
 hits.clear()
 if panel.begins_with("story_"):
  Tower.render(self)
  return
 if panel=="bounty":
  Hunt.render(self)
  return
 if panel=="tech":
  lab.render(self)
  return
 if panel=="net_watch":
  manifest.render(self)
  return
 if panel=="net_inside":
  onboard.render(self)
  return
 if panel=="net_dock":
  scenery_fx.render_stop(self)
  return
 if panel.begins_with("net_"):
  atlas.render(self)
  return
 if panel in ["works","freight"]:
  freight.scene(self)
  return
 if panel.begins_with("camp"):
  Station.render(self)
  return
 if panel in ["title","medals"]:
  Cab.title(self)
  return
 if panel=="settings" and options_origin=="title" or panel=="quit_ask":
  Cab.title(self)
  hits.clear()
  Cab.dialog(self)
  return
 var offset=s.v*phase if s.reason=="" else 0.0
 var pos=s.x+(offset/s.incident.length_scale(s.x) if s.incident else offset)
 var travel=s.incident.odometer+offset if s.incident else pos
 var t=s.t/20.0+(phase if s.reason=="" else 0.0)
 photo.frame(self)
 scenery(pos,travel,t,true)
 if s.incident:incident_scene(t)
 if ride.crash>=0:Cab.bridge(self)
 var slide=0.0
 var tail=travel
 if s.started_short:
  slide=500.0
 elif s.lost:
  var elapsed=maxf(0,t-s.release_tick/20.0)
  var rolling=minf(elapsed,s.release_v/1.9)
  tail=s.release_x+s.release_v*rolling-.95*rolling*rolling
  slide=maxf(0,travel-tail)*24
 for j in range(3):
  if (j!=0 or not s.lost) and (ride.crash<0 or ride.fall(j+1)<18):
   var dx=car_shift(j)
   var gap=car_shift(j+1)-dx
   var start=322+350*j+dx
   box(start,426,82+gap,10,INK)
   box(start+20,428,45+gap,4,Color("ad8f60"))
   for n in range(6):
    box(start+33+gap*.5+n*4,424,3,14,Color("536270"))
   for n in range(10):
    var span=3.+gap*.1
    line(start+27+n*span,439+8*sin(n*PI/10),start+27+(n+1)*span,439+8*sin((n+1)*PI/10),INK,2.5)
 for j in range(4):
  var dx=car_shift(j)
  if j!=0 or slide<400:car(s.order[j],37+350*j+dx-(slide if j==0 else 0),(tail if j==0 else travel)+dx/24.,t,j)
 if ride.braking>0 and motion and ride.crash<0:Cab.sparks(self,t)
 trackside.atmosphere(self,pos)
 world.weather(self,travel,t,trackside.cover(s,pos))
 draw_set_transform(Vector2.ZERO)
 if panel=="photo":
  photo.overlay(self)
  return
 for k in range(52):
  box(0,k*3,1440,3,Color(INK,.98-k*.0188))
  box(0,810-(k+1)*5,1440,5,Color(INK,minf(1.0,(52-k)*.064)))
 if ride.collapse():
  Cab.wreck(self)
  hits.clear()
  return
 draw_hud()
 if panel in ["pause","settings","home_ask"]:
  hits.clear()
  Cab.dialog(self)
  return
 if panel!="":
  hits.clear()
  box(0,0,1440,810,Color(INK,.72))
  if panel=="phone_tools":deck.tools(self)
  elif panel=="result":
   if deck.stage:deck.finish(self)
   else:deck.report(self)
  elif panel=="radio":deck.radio(self)
  elif panel=="risk":risk_screen()
  elif panel in ["dispatch","depot","arrival","confirm_journey","leg_result","leg_fail","return_check"]:travel_popup()
  elif panel=="yard":draw_yard()
  elif panel=="bench":draw_bench()
  else:draw_popup()
func draw_hud():
 if deck.stage:
  deck.coach(self)
  return
 var f=s.forces()
 var time=s.route[6]-s.t/20.0
 text(72,61,s.route[0],34)
 text(72,94,"%s   %d°C   ·   逆风 %d m/s"%[s.route[1],s.air,s.wind],18,PALE)
 var mins=floori(world.hour*60)
 text(216,58,"%02d∶%02d"%[floori(mins/60.0),mins%60],18,GOLD)
 deck.icon(self,624,46,"clock",RED if time<10 else GOLD,1.22)
 var right_edge=deck.Pix.digits(self,730,60,"%.1f"%time,RED if time<10 else GOLD,4,true)
 text(right_edge+4,60,"s",23,GOLD)
 if story.active:
  mid(720,96,"白塔来电    /    第 %d 章    ·    %s"%[story.step()+1,story.current()[0]],20,ICE)
 elif not touring and not on_run:mid(720,94,"风 暴 抵 达",16,PALE)
 if not clean:
  deck.link(self,1125,19,131,"工具","tools","settings")
  deck.link(self,1277,19,130,"菜单","pause","menu")
 if on_run:
  box(412,81,586,31,Color(INK,.87))
  text(426,104,"远征  %d / 6    ·    %d 人    ·    口粮 %d    ·    燃料 %d    ·    零件 %d"%[camp.a.step+1,camp.living(),camp.a.food,camp.a.fuel,camp.a.parts],17,ICE)
 elif touring:
  text(437,104,"联运 %d / 3    ·    %s    ·    磨损 %d 级    ·    牵引效率 %.1f%%"%[s.m+1,"加急单" if rail.state.express else "标准单",s.wear,90-3.5*s.wear],17,ICE)
 photo.transform(self)
 grid_overlay()
 draw_set_transform(Vector2.ZERO)
 Driving.render(self,f,time)
 if info:
  box(36,114,370,128,Color(INK,.95))
  text(52,142,"车重 %.2f t    加速度 %+.3f m/s²"%[s.mass()/1000,f[3]],17,ICE)
  text(52,170,"牵引 %.1f kN   坡阻 %+.1f kN"%[f[4]/1000,f[8]/1000],17)
  if s.incident:
   text(52,198,"附着 %.3f    制动与雪阻 %.1f kN"%[f[10],f[9]/1000],17,ICE)
  else:text(52,198,"风阻 %.1f kN   滚阻 %.1f kN"%[f[6]/1000,f[7]/1000],17)
  text(52,226,"用电 %.0f kW   温变 %+.2f °C/s"%[f[1],f[2]],17)
 if ghost.size() and s.tripped<0:text(431,224,"对手   "+rival,17,GOLD)
 deck.dashboard(self,false)
func profile():
 var y=[0.0]
 for g in s.grade:y.append(y[-1]+g)
 var middle=(y.max()+y.min())*.5
 var scale_y=minf(.42,26./maxf(1.,y.max()-y.min()))
 for i in range(6):y[i]=777-(y[i]-middle)*scale_y
 for i in range(5):
  var x=267+i*164.8
  line(x,y[i],x+164.8,y[i+1],Color("81929d"),2)
  line(x,y[i]-4,x,y[i]+4,PALE,2)
 if s.incident:incident_hud(y)
 for n in range(2):
  if n==1 and ghost.is_empty():continue
  var distance=s.x if n==0 else ghost[mini(s.t,ghost.size()-1)]
  var p=clampf(distance*5/s.route[5],0,5)
  var j=mini(4,floori(p))
  var point=Vector2(267+p*164.8,lerpf(y[j],y[j+1],p-j))
  draw_circle(point,6,ICE if n==0 else GOLD)
  if n==0:deck.ring(self,point.x,point.y,10,ICE)
 if s.m==1:draw_rect(Rect2(590.6,y[2]-6,12,12),GOLD,false,2)
 deck.icon(self,1116,776,"flag",PALE,.8)
func draw_popup():
 box(360,154,720,500,INK)
 draw_rect(Rect2(364,158,712,492),Color("aa8960"),false,2)
 text(404,210,"北 境 铁 路   /   "+{"breaker":"配电保护","maps":"线路调度","share":"离线挑战码","manual":"驾驶手册","cut":"尾厢脱钩","result":"抵达记录"}[panel],23,GOLD)
 pad(933,178,104,40,"返回","back")
 if panel=="breaker":breaker()
 elif panel=="maps":
  for i in range(3):
   var r=Sim.ROUTES[i]
   var score=best.get_value("best","%d-0-"%i+blueprint,0)
   var record=Sim.MEDALS[ceili(score/10000.0)]+" %.2fs"%((ceili(score/10000.0)*10000-score)/20.0) if score else "暂无纪录"
   pad(404,255+i*93,625,44,"%s     %d m    %d 秒    %d 块       %s"%[r[0],r[5],r[6],r[7],record],"line"+str(i))
   text(408,323+i*93,r[10],16,PALE)
  pad(404,559,266,46,"随机切换当前线路路况","new",true)
  text(710,590,"切换线路将用本机编组重开",17)
 elif panel=="manual":
  var tips=["风暴前抵达终点，钢板必须提前备齐。到站过早也会失败。","1    牵引或滑行，机车使用剩余电力。","2    熔炉制板占 %d kW，达标后记得停炉。"%s.furnace_kw(),"3    开泵占 %d kW，冷却液达到 105°C 会停机。"%s.pump_kw(),"保住尾厢获银章，再多交四块获金章。断尾提速最多铜章。","折线表示坡形，白点是你，金点是好友。空格暂停可调度。","G 整备    B 复位    M 线路    R 重开    F11 全屏    Esc 返回"]
  if touring:
   tips[4]="进站继承余料和磨损。脱钩影响下一站，补给厢丢失会清空备件。"
   tips[5]="每段磨损 1 级，跳闸和温度峰值达 95°C 会追加磨损。"
   tips[6]="T 回站   R 重试本段   I 仪表   B 复位   Esc 返回或暂停"
  if on_run:
   tips[4]="生活舱禁止脱钩。每多交两块钢板多回收 1 零件，最多 2 件。"
   tips[5]="峰温达到 95°C 全员额外损失 8 健康。"
   tips[6]="T 回营   R 重试本段   I 仪表   Esc 暂停菜单"
  if s.incident:
   tips[4]="4 "+Incident.ACTION[s.m]+"   /   "+Incident.HINTS[s.m]
   tips[5]="5 提前绕行，6 投送 1 块钢板救援。过道岔后无法绕行。"
  if mobile or pad_active:
   tips[1]="点机车切换牵引与滑行。机车使用剩余电力。"
   tips[2]="点熔炉制板，占用 %d kW，达标后再点关炉。"%s.furnace_kw()
   tips[3]="点水泵降温，占用 %d kW。冷却液达到 105°C 会停机。"%s.pump_kw()
   if not touring and not on_run:tips[5]="线路上的白点是你，金点是好友的历史轨迹。"
   if s.incident:
    tips[4]=Incident.ACTION[s.m]+"   /   "+Incident.HINTS[s.m]
    tips[5]="过道岔前可以绕行。投送 1 块钢板可救援。"
   tips[6]="右下角暂停后仍可操作设备。点菜单可以回到主页。"
   if pad_active:
    tips[1]="X 切换牵引与滑行。机车使用剩余电力。"
    tips[2]="Y 控制熔炉，达标后关炉。"
    tips[3]="RB 控制水泵。冷却液达到 105°C 会停机。"
    tips[6]="方向键选择，A 确认，B 返回，Start 暂停行车。"
    tips.append("选中设备后按下右摇杆查看特写，再按一次回到全景。")
  if story.active:
   tips[4]="本章尾厢必须保留。停站自动保存，失败可重新整备。"
   tips[5]="峰温低于 95°C 获得苏禾信任。多交 2 块获得沈桐信任。"
   if not mobile and not pad_active:tips[6]="T 重新整备    R 重试本章    I 仪表    Esc 暂停"
  if not pad_active:
   tips.append("双指缩放 · 长按看详情 · 下方开关右滑开、左滑关" if mobile else "车厢上滚轮缩放 · 0 全景 · 悬停看详情 · 开关右拖开、左拖关")
  for i in range(tips.size()):text(408,260+37*i,tips[i],18,PALE)
  pad(404,552,188,46,"重开此局","retry",true)
  pad(826,552,188,46,"引擎与许可","licenses")
 elif panel=="share":
  text(404,278,"离线比成绩，不支持实时联机。",20)
  text(404,324,"结算前仅分享路况，结算后可与本局轨迹竞速。",18,PALE)
  text(404,378,s.code().left(43)+("…" if s.code().length()>43 else ""),19,ICE)
  text(404,436,"复制挑战码或整份行车记录，读取成功后重开本局。",17,PALE)
  pad(404,480,216,46,"复制挑战码","copy",true)
  pad(665,480,216,46,"读取剪贴板","load")
  text(404,582,note,18,GOLD)
 elif panel=="cut":
  text(404,293,"切断%s，减重 %d 吨。速度保持连续。"%[Sim.CAR[s.order[0]],(s.mass()-s.mass(true))/1000],21)
  text(404,356,"加速度   %+.3f   →   %+.3f m/s²"%[s.forces()[3],s.forces(true)[3]],22,ICE)
  text(404,420,["补给将遗失，可用电量减少 %.1f kWh。"%(s.remaining()-s.remaining(true)),"熔炉将遗失，不能再制板。","水泵将遗失，只能自然散热。"][s.order[0]],19,PALE)
  text(404,462,"钢板不足，脱钩后将无法完成订单！" if s.order[0]==1 and s.plates()<s.route[7] else "不可复原，本局至多获得铜章。",18,RED)
  if touring and s.m<2:text(404,502,"下一站补车需 %d 点。"%rail.cost_restore()+(" 本段备件将失去。" if s.order[0]==0 else ""),17,GOLD)
  pad(404,530,200,46,"确认脱钩","yes",true)
  pad(660,530,200,46,"保留尾厢","back")
# Yard is a draft. Previewing any combination never mutates the running trip.
var draft=null
var selected=1
var blueprint=Sim.STOCK
func workshop():
 selected=1
 preview(s.design)
 show_panel("yard")
func preview(key):
 draft=Sim.new(s.m,s.variant)
 draft.setup(key)
 note=""
func yard_action(id):
 if id.begins_with("select_"):
  selected=int(id.right(1))
  note=""
 elif id=="left" or id=="right":
  var slot=selected+(-1 if id=="left" else 1)
  if slot<0 or slot>2:return
  var key=draft.design
  var a=key[slot]
  key[slot]=key[selected]
  key[selected]=a
  selected=slot
  preview(key)
  sound(0)
 elif id.begins_with("equip_"):
  var key=draft.design
  key[draft.order[selected]+3]=id.right(1)
  preview(key)
  sound(1)
 elif id.begins_with("preset_"):
  preview(["012000","021000","012214","201030"][int(id.right(1))])
 elif id=="bench":run_bench()
 elif id=="install":
  if draft.design==s.design and not s.classic:
   dismiss()
   return
  blueprint=draft.design
  if not testing:
   best.set_value("yard","blueprint",blueprint)
   if best.save(record_path)!=OK:push_warning("无法写入整备记录")
  restart(s.m,s.variant,false,s.incident.bulletin if s.incident else 0)
  sound(2)
func draw_yard():
 box(42,40,1356,732,Color("091720"))
 draw_rect(Rect2(47,45,1346,722),Color("6b7775"),false,1)
 box(80,75,6,48,GOLD)
 text(105,95,"北 境 铁 路    /    车 库    04",15,GOLD)
 text(105,133,"编组整备",32)
 text(307,126,s.route[0]+"    ·    "+str(draft.mass()/1000)+" 吨    /    %.1f kWh"%draft.capacity(),19,PALE)
 for k in range(4):
  pad(732+k*130,82,118,42,["出厂配置","山岭轻装","远程保障","过载演示"][k],"preset_"+str(k),draft.design==["012000","021000","012214","201030"][k])
 pad(1260,82,93,42,"返回","back")
 line(82,158,1355,158,Color("465b66"))
 var flow=draft.grid(true)[0]
 var risk=draft.weakest(flow)
 var car_id=draft.order[selected]
 for slot in range(4):
  var x=82+slot*324
  var car_type=draft.order[slot]
  var active=slot==selected
  var hover=Rect2(x,177,300,227).has_point(get_local_mouse_position())
  box(x,177,300,227,Color("213641") if active or (hover and slot!=3) else Color("122530"))
  draw_rect(Rect2(x,177,300,227),GOLD if active else Color("37505d"),false,2 if active else 1)
  var mass_t=Sim.CAR_MASS[car_type]+(Sim.WEIGHT[draft.gear[car_type]] if slot<3 else 0)
  text(x+18,206,["01   尾部","02   中段","03   前段","04   车头锁定"][slot],15,GOLD if active else PALE)
  text(x+224,206,"%d t"%mass_t,15,PALE)
  var height=[96,114,96,96][car_type]
  draw_texture_rect_region(CARS,Rect2(x+49,332-height,202,height),ATLAS[car_type])
  line(x+30,336,x+270,336,Color("6c8391"),2)
  var device=Sim.GEAR[draft.gear[car_type]] if slot<3 else "1000 kW"
  mid(x+150,378,Sim.CAR[car_type]+"   /   "+device,19,ICE if slot<3 and draft.gear[car_type] else Color.WHITE)
  if slot<3:
   hits.append([Rect2(x,177,300,227),"select_"+str(slot),panel])
   var overflow=flow[slot]>draft.rating(slot)
   var col=RED if overflow else ICE
   line(x+130,427,x+446,427,col,2)
   line(x+298,427,x+309,420,col,2)
   line(x+298,427,x+309,434,col,2)
   draw_circle(Vector2(x+129,427),5,col)
   mid(x+155,463,"接头 %d    %d / %d kW"%[slot+1,flow[slot],draft.rating(slot)],17,col)
 mid(1204,463,"←    炉泵全开时的负荷",17,PALE)
 line(82,485,1355,485,Color("465b66"))
 text(83,527,"选中   /   "+Sim.CAR[car_id],22,GOLD)
 if selected>0:pad(285,497,92,40,"← 左移","left")
 if selected<2:pad(392,497,92,40,"右移 →","right")
 var options=[0,1,car_id+2]
 for i in range(3):
  var g=options[i]
  pad(83+i*180,558,166,44,Sim.GEAR[g],"equip_"+str(g),draft.gear[car_id]==g)
  mid(166+i*180,630,["标准重量","右侧接头 +220 kW",["可用电量 +2.5 kWh","制板功率 +140 kW","散热系数 +2.2 kW/K"][car_id]][i],15,PALE)
  mid(166+i*180,656,"+ %d 吨"%Sim.WEIGHT[g],15,PALE)
 line(657,504,657,669,Color("465b66"))
 text(695,530,"接头 %d 超载   /   3 秒后跳闸"%(risk+1) if risk>=0 else "供电检查通过   /   炉泵可同时开启",22,RED if risk>=0 else ICE)
 text(695,571,"牵引可用 %d kW    ·    生产一块 %.2f 秒    ·    开泵 %d kW"%[1000-flow[2],600.0/(.68*draft.furnace_kw()),draft.pump_kw()],18)
 text(695,610,("机车接头已超载，试试错峰用电，或把母线装到最右挂车。" if risk==2 else "在超载接头左侧的车厢加装母线，或将大功率设备右移。") if risk>=0 else "机车从右向左供电，每个接头承担左侧所有车厢的负荷。",17,PALE)
 text(695,651,["脱钩时丢失补给及该厢电池的剩余电量。","脱钩时丢失熔炉，无法继续生产。","脱钩时丢失水泵，只能自然散热。"][draft.order[0]],17,GOLD)
 line(82,681,1355,681,Color("465b66"))
 var same=draft.design==s.design and not s.classic
 var guidance="选中车厢后调整位置，点下方按钮装配。" if mobile or pad_active else "选择车厢后，用左右箭头换位。按回车装配，Esc 放弃修改。"
 if not same and s.t:guidance="装配后将从起点重新发车。"
 if not same and ghost.size():guidance="更换编组将重开本局并退出当前约战。"
 text(86,730,guidance,18,PALE)
 pad(887,698,184,48,"试车对比","bench")
 pad(1095,698,253,48,"返回列车" if same else ("装配并重开" if s.t or ghost.size() else "保存并装配"),"install",true)
func grid_overlay():
 if s.classic:return
 var flow=s.grid()[0]
 var power=s.on_grid()
 for k in range(3):
  if k==0 and s.lost:continue
  var x=371+k*350+.5*(car_shift(k)+car_shift(k+1))
  var offline=k<=s.tripped
  var col=RED if k==s.tripped or s.overload[k] else (ICE if power and not offline else PALE)
  box(x-11,416,22,19,INK)
  box(x-7,420,14,5,col if power and not offline else Color("475160"))
  if flow[k]>0 and not clean:
   var tick=fposmod((s.t/20.0+phase)*1.5,1.0)
   var center=x+65-130*tick
   line(x-63,431,x+64,431,Color(col,0.65),2)
   line(center-5,431,center+3,426,col,2)
   line(center-5,431,center+3,436,col,2)
  if k==s.tripped:
   line(x-7,418,x+7,432,RED,3)
   line(x+7,418,x-7,432,RED,3)
  if not clean and (info or s.overload[k] or s.tripped==k):
   box(x-60,462,120,31,INK)
   mid(x,483,"断路" if s.tripped==k else "%d / %d kW"%[flow[k],s.rating(k)],15,col)
 if s.tripped>=0 and s.reason=="":
  pad(586,207,268,39,"检查电路" if mobile or pad_active else "检查电路    /    B","breaker",true)
func breaker():
 if s.tripped<0:return
 var flow=s.grid(false,false,true)[0]
 var bad=s.reset_blocker()
 text(405,275,"接头 %d 跳闸   ·   负荷 %d kW / 上限 %d kW"%[s.tripped+1,s.trip_requested,s.rating(s.tripped)],23,RED)
 text(405,315,"已隔离 %d 节车厢。下方为复位后的预计负荷（kW）。"%[s.tripped+1-(1 if s.lost else 0)],17,PALE)
 for j in range(3):
  mid(500+215*j,370,"接头 %d    %d / %d"%[j+1,flow[j],s.rating(j)],16,RED if flow[j]>s.rating(j) else ICE)
 for j in [1,2]:
  if s.present(j):
   var active=s.heat if j==1 else s.pump
   pad(406+(j-1)*255,414,230,46,("关闭" if active else "开启")+["","熔炉","水泵"][j],str(j),active)
 text(405,506,"复位后接头 %d 仍会超载，请先关闭设备。"%(bad+1) if bad>=0 else "复位预检通过，可重新送电。",18,GOLD if bad>=0 else ICE)
 if bad<0:pad(406,551,206,46,"合闸送电","reset_grid",true)
 pad(650,551,205,46,"保持断开","back")

# Short synchronized bench runs. They never update records or active state.
var experiments=[]
func bench_trial(key,mode):
 var model=Sim.new(s.m,s.variant)
 model.setup(key)
 model.command(1)
 if mode==0:model.command(2)
 var series=[[model.temp,model.v,model.work,model.x]]
 for tick in range(400):
  if mode==1 and tick==200:
   model.command(1)
   model.command(2)
  model.step()
  if tick%5==4:series.append([model.temp,model.v,model.work,model.x])
 return [model,series]
func run_bench():
 experiments=[]
 for config in [s.design,draft.design]:
  experiments.append(bench_trial(config,0))
  experiments.append(bench_trial(config,1))
 panel="bench"
func draw_bench():
 box(70,55,1300,700,INK)
 draw_rect(Rect2(75,60,1290,690),Color("70838a"),false,1)
 text(115,117,"20 秒台架试车",32,GOLD)
 text(383,114,s.route[0]+"   /   同一路况，牵引常开，跳闸后保持断开",18,PALE)
 pad(1141,84,174,43,"返回整备","yard_return")
 text(115,166,"同时运行：炉泵齐开 20 秒        错峰运行：先开炉 10 秒，再关炉开泵 10 秒。试车不会消耗本局资源。",18,PALE)
 var xs=[118,361,550,722,918,1105]
 var titles=["对照方案","产量","行程","温度峰值","耗电","保护记录"]
 for j in range(6):text(xs[j],224,titles[j],17,GOLD)
 for i in range(4):
  var model=experiments[i][0]
  var y=243+52*i
  if i%2==0:box(108,y,1218,50,Color("162b38"))
  var status="未跳闸" if not model.trips else "%.1f 秒 · 接头 %d"%[model.last_trip/20.0,model.tripped+1]
  var row=[("当前" if i<2 else "草案")+("  /  同时运行" if i%2==0 else "  /  错峰运行"),"%d 块"%model.plates(),"%.1f m"%model.x,"%.1f °C"%model.peak,"%.2f kWh"%(model.used+model.extra_used),status]
  for j in range(6):text(xs[j],y+32,row[j],18,RED if j==5 and model.trips else (ICE if i>=2 else PALE))
 text(119,498,"草案   /   累计制板进度",19,GOLD)
 text(780,498,"草案   /   冷却液温度",19,GOLD)
 for graph in range(2):
  var x=121+graph*651
  var w=525
  for k in range(5):
   line(x,529+k*31,x+w,529+k*31,Color("273a45"))
   text(x+w+9,534+k*31,str(16-k*4) if graph==0 else str(105.0-k*22.5),13,PALE)
  for k in [0,10,20]:
   mid(x+w*k/20.0,680,"%d s"%k,15,PALE)
  for series_id in [2,3]:
   var series=experiments[series_id][1]
   var prev=Vector2.ZERO
   for n in range(series.size()):
    var percent=series[n][2]/9600.0 if graph==0 else (series[n][0]-15)/90.0
    var point=Vector2(x+w*n/80.0,653-124*percent)
    if n:draw_line(prev,point,ICE if series_id==2 else GOLD,3,true)
    prev=point
 text(116,721,"━━  同时运行",16,ICE)
 text(300,721,"━━  错峰运行",16,GOLD)
 text(780,721,"图示范围   /   产量 0–16 块，温度 15–105 °C",16,PALE)
# Long haul uses a separate account and never writes to the AS2/AS4 rankings.
const Journey=preload("res://src/world/journey.gd")
var rail=Journey.new()
var touring=false
var save_path="user://journey-06.dat"
var trading=[]
var dirty_rail=false
var station_note=""
var transient=false
func check_rail():
 if not rail.available():
  if not rail.restore(save_path) and save_path=="user://journey-06.dat" and not FileAccess.file_exists(save_path) and not FileAccess.file_exists(save_path+".bak"):
   if rail.restore("user://journey-05.dat"):rail.failure="已读取 0.5 存档，旧文件将保留。"
  station_note=rail.failure
func save_rail():
 if transient:return true
 if rail.save(save_path):
  dirty_rail=false
  return true
 station_note="存档写入失败。请重试后再退出。"
 return false
func new_tour(design):
 var old=rail.state
 rail.begin(design,tour_risk)
 if not save_rail():
  rail.state=old
  return
 touring=true
 to_title=false
 trading.clear()
 station_note="始发站已就绪。首段可直接发车，或先选加急单。"
 held=false
 clean=false
 ghost.clear()
 rival=""
 show_panel("depot")
func start_leg():
 if not rail.can_leave():return
 if not save_rail():return
 trading.clear()
 s=rail.train()
 ride.reset(s)
 photo.reset_cab()
 to_title=false
 phase=0
 warn=false
 info=false
 held=false
 live=false
 clean=false
 panel=""
 touring=true
 station_note=""
 ghost.clear()
 rival=""
 queue_redraw()
func score_leg():
 if not rail.settle(s):return
 trading.clear()
 station_note=""
 if not save_rail():dirty_rail=true
func open_depot():
 to_title=false
 held=false
 live=false
 touring=true
 clean=false
 show_panel("arrival" if rail.done() else "depot")
func exit_tour():
 if dirty_rail and not save_rail():return
 station_note=""
 touring=false
 trading.clear()
 restart(0)
func trade(id):
 if not rail.can(id):return
 var snapshot=rail.state.duplicate(true)
 rail.purchase(id)
 if not save_rail():
  rail.state=snapshot
  return
 trading.append(snapshot)
 station_note={"restore":"尾厢和附属设备已补回。","repair":"修复 1 级磨损，牵引效率回升 3.5 个百分点。","sell":"已售出 1 块余料。","part":"备件已入库。","charge":"已为下一段补充 1 kWh。","express":"加急单已切换。","pack":"预装钢板可以通过途中验货。","unpack":"已将 1 块钢板退回库存。"}[id]
 sound(0)
func tour_action(id):
 if id=="tour":
  tour_risk=0
  check_rail()
  show_panel("dispatch")
  return true
 if id=="tour_back":
  if touring:open_depot()
  else:dismiss()
  return true
 if id=="launch_stock" or id=="launch_custom":
  new_tour(blueprint if id=="launch_custom" else Sim.STOCK)
  return true
 if id=="continue_tour" and rail.available():
  open_depot()
  return true
 if id=="tour_reset":
  tour_risk=rail.bulletin() if rail.available() else 0
  if dirty_rail and not save_rail():return true
  show_panel("confirm_journey" if rail.available() else "dispatch")
  return true
 if not touring:return false
 if id in ["retry","go"] and s.reason!="" and s.medal():
  open_depot()
  return true
 if id=="retry":
  start_leg()
  return true
 if id in ["maps","yard","share","leave_ask"]:
  show_panel("return_check")
  return true
 if id=="return_single":
  exit_tour()
  return true
 if id=="return_pause":
  dismiss()
  return true
 if id=="station":
  open_depot()
  return true
 if id=="copy_report" and rail.done():
  DisplayServer.clipboard_set(rail.summary())
  station_note="已复制本次运单文字，可自行分享。"
  return true
 if id=="depart":
  start_leg()
  return true
 if id=="undo":
  if trading.size()>0:
   var current=rail.state
   rail.state=trading[-1]
   if save_rail():
    trading.pop_back()
    station_note="已撤销上一步。"
   else:rail.state=current
  return true
 if id.begins_with("buy_"):
  trade(id.substr(4))
  return true
 return false
func tour_escape():
 if panel=="dispatch":
  dismiss()
 elif panel=="confirm_journey":
  if touring:open_depot()
  else:show_panel("dispatch")
 elif panel in ["depot","arrival"]:exit_tour()
 elif panel in ["leg_result","leg_fail"]:open_depot()
 elif panel=="return_check":dismiss()
 else:return false
 return true
func route_line(progress,y):
 for i in range(3):
  var x=196+i*348
  var color=ICE if progress>i else (GOLD if progress==i else Color("607481"))
  line(x,y,x+348,y,color,3)
  for n in range(1,21):
   line(x+n*16+6,y-4,x+n*16+6,y+4,color)
  mid(x+174,y-17,Sim.ROUTES[i][0],16,color)
 for i in range(4):
  var x=196+i*348
  var color=GOLD if progress==i else (ICE if progress>i else Color("6e8798"))
  draw_circle(Vector2(x,y),11,INK)
  draw_circle(Vector2(x,y),8,color)
  draw_circle(Vector2(x,y),4,INK)
  mid(x,y+38,Journey.YARDS[i],19,color)
func tour_frame(title,subtitle):
 box(48,39,1344,731,INK)
 draw_rect(Rect2(53,44,1334,721),Color("6c858d"),false,1)
 box(88,77,6,48,GOLD)
 text(116,109,title,31)
 text(415,107,subtitle,18,PALE)
func dispatch_screen():
 var confirm=panel=="confirm_journey"
 var have=rail.available()
 var risk=rail.bulletin() if have and not confirm else tour_risk
 tour_frame("北境三站联运","连续交付   /   维修、交易与温度跨站保留")
 if not have or confirm:pad(898,76,280,44,"灾难调度    %02d    /    开"%risk if risk else "灾难调度    /    关","toggle_risk",risk>0)
 elif risk:text(934,105,"灾难调度    %02d"%risk,20,RED)
 pad(1204,76,140,44,"返回","tour_back")
 route_line(rail.state.stage if have and not confirm else 0,192)
 for i in range(3):
  var x=96+420*i
  var r=Sim.ROUTES[i]
  draw_texture_rect(SCENERY[i],Rect2(x,271,400,200),false)
  box(x,415,400,56,Color(INK,.82))
  text(x+16,451,"%s     %d m    %d 秒    %d 块"%[r[0],r[5],r[6]+(Incident.GRACE[i] if risk else 0),r[7]],18)
  text(x+5,508,Incident.NAMES[i]+"    /    "+Incident.ACTION[i]+"或提前绕行" if risk else ["保住补给厢，进站得到 1 件备件。","344 米处查验 6 块，预装货物也计入。","焚风高温，带好水泵并留意磨损。"][i],16,PALE)
 line(96,543,1337,543,Color("364b59"))
 if have and not confirm:
  var a=rail.state
  text(100,594,"上次进度    /    %s     ·     %d / 3 段     ·     %d 信用点"%[Journey.YARDS[a.stage],a.stage,a.money],22,ICE)
  text(100,637,station_note if station_note else "只保存停站状态。继续联运会离开当前单局，从上次停靠站出发。",17,PALE)
  pad(99,681,217,48,"查看运单" if rail.done() else "继续联运","continue_tour",true)
  pad(343,681,196,48,"新建联运","tour_reset")
 else:
  text(100,590,"新建将覆盖当前联运进度，保留单局成绩和本机编组。" if confirm else "选择起始编组。三段使用同一列车，途中可以补回脱离的尾厢。",19,GOLD)
  text(100,634,station_note if station_note and not confirm else "发车前自动存站。途中退出或失败可从本站恢复，无法重复领取报酬。",17,PALE)
  pad(99,678,222,49,"出厂编组出发","launch_stock",true)
  pad(345,678,270,49,"本机编组   "+blueprint,"launch_custom")
  text(656,709,"起始资金 24 点   ·   0 备件   ·   0 余料",17,PALE)
func trade_button(x,y,w,label,id,highlight=false):
 if rail.can(id):pad(x,y,w,40,label,"buy_"+id,highlight)
 else:
  box(x,y,w,40,Color("14252f"))
  mid(x+w/2,y+26,label,16,Color("748997"))
func depot_screen():
 var a=rail.state
 var r=Sim.ROUTES[a.stage]
 var title=Journey.YARDS[a.stage]
 tour_frame(title,"机务调度    /    已交付 %d 段     ·     站内自动保存"%a.stage)
 pad(1173,76,171,44,"返回单局","return_single")
 route_line(a.stage,177)
 var y=251
 for i in range(4):
  var x=94+i*316
  box(x,y,300,71,Color("142936"))
  text(x+17,y+28,["信用点","钢板余料","备件","机组磨损"][i],16,PALE)
  text(x+17,y+58,[str(a.money),str(a.steel)+" 块",str(a.parts)+" / 4",str(a.wear)+" / 3"][i],23,RED if (i==3 and a.wear>0) or (i==0 and a.money<0) else ICE)
 line(759,351,759,657,Color("425765"))
 if rail.bulletin():text(875,107,"调度 %02d   ·   救援 +12 点"%rail.bulletin(),17,GOLD)
 text(96,368,"维修与交易",22,GOLD)
 if trading.size()>0:pad(580,337,138,37,"撤销一步","undo")
 trade_button(96,388,298,"卖 1 块钢板    +%d 点"%Journey.PRICES[a.stage],"sell")
 trade_button(413,388,305,"采购 1 件备件    −12 点","part")
 trade_button(96,442,298,"修复 1 级    −1 备件" if a.parts>0 else "修复 1 级    −2 钢板","repair")
 trade_button(413,442,305,"加装 1 kWh    −8 点","charge")
 trade_button(96,496,298,"预装 1 块钢板    %d / 4"%a.cargo,"pack")
 trade_button(413,496,305,"卸回 1 块钢板","unpack")
 trade_button(96,550,298,"尾厢完好" if a.tail else "补回%s    −%d 点"%[rail.missing(),rail.cost_restore()],"restore")
 trade_button(413,550,305,"取消加急单" if a.express else "加急单    多交 3 块赚 18 点","express",a.express)
 text(96,624,"每段 22 点，全编组再得 6 点。跳闸或达到 95°C 会加重磨损。",17,PALE)
 text(96,652,"补炉、补泵可赊账。每级磨损使牵引效率降低 3.5 个百分点。",16,PALE)
 text(799,366,"下一段   /   "+r[0],22,GOLD)
 draw_texture_rect_region(SCENERY[a.stage],Rect2(799,385,538,134),Rect2(0,215,1774,442))
 box(799,476,538,43,Color(INK,.84))
 text(816,504,"%d m   ·   %d 秒   ·   %d°C   ·   交付 %d 块"%[r[5],r[6]+(Incident.GRACE[a.stage] if rail.bulletin() else 0),r[2],rail.goal()],18)
 var model=rail.train()
 if model!=null:
  text(799,553,"预装 %d 块   /   %.1f kWh   /   初温 %.1f°C"%[a.cargo,model.capacity(),model.temp],18,ICE)
  text(799,588,"车重 %.0f 吨   ·   牵引效率 %.1f%%   ·   %s"%[model.mass()/1000.0,90-3.5*a.wear,"全编组" if a.tail else "缺"+rail.missing()],17,PALE)
  text(799,626,"本段缺少水泵，请分批制板或赊账补车。" if not model.present(2) else r[10],17,PALE)
 else:
  text(799,566,"熔炉已脱离，需先补回才能出发。",19,RED)
  text(799,604,"即使余额不足，也可赊账补回熔炉。",17,PALE)
 line(95,671,1341,671,Color("435865"))
 text(96,718,station_note if station_note else "预装的钢板可抵交订单。额外电量仅下一段有效，上限 3 kWh。",17,GOLD)
 if rail.can_leave():pad(1061,688,276,48,"进入驾驶台     /     "+r[0],"depart",true)
func arrival_screen():
 var a=rail.state
 var h=a.history[-1]
 tour_frame("联运完成" if rail.done() else "到站交付",Journey.YARDS[a.stage]+"    /    货运结算")
 route_line(a.stage,180)
 for i in range(3):
  var x=96+i*420
  box(x,252,400,247,Color("122732"))
  draw_texture_rect_region(SCENERY[i],Rect2(x,252,400,113),Rect2(0,148,1774,501))
  box(x,322,400,43,Color(INK,.84))
  text(x+17,351,Sim.ROUTES[i][0],20)
  if i>=a.stage:
   text(x+22,425,"待发车",20,PALE)
   continue
  var item=a.history[i]
  text(x+19,399,"%s    %.2f 秒    +%d 点"%[Sim.MEDALS[item.medal],item.ticks/20.0,item.payment],20,ICE)
  text(x+19,439,"交货 %d    新制 %d    余料 +%d"%[item.goal,item.produced,item.bonus],17,PALE)
  text(x+19,473,"峰值 %.1f°C    跳闸 %d 次    磨损 +%d"%[item.peak,item.trips,item.wear],17,PALE)
 if rail.bulletin():
  for i in range(a.stage):
   var record=a.history[i]
   text(112+i*420,525,("绕行支线" if record.bypass else "主线通过")+("    救援 +12 点" if record.rescued else ""),16,ICE)
 text(98,552,"余额 %d 点     /     %d 块余料     /     %d 件备件     /     %d 级磨损"%[a.money,a.steel,a.parts,a.wear],22,GOLD)
 if rail.done():
  text(98,605,"最终运力积分 %d    ·    余料每块 9 分，备件每件 5 分，全编组加 15 分，磨损每级扣 8 分。"%rail.value(),17,PALE)
  pad(768,666,265,51,"复制运单文字","copy_report")
  pad(1070,666,262,51,"新建联运","tour_reset",true)
 else:
  var report="补给厢在首站带回 1 份备件。" if a.stage==1 and rail.supply() else "上一段的余料可以在本站出售或预装。"
  if not a.tail:report=rail.missing()+"已脱离。可在站内补回，缺少熔炉时需先补车。"
  text(98,602,report,18,PALE)
  pad(1070,666,262,51,"进入站内交易","station",true)
 if station_note:text(98,644,station_note,16,ICE if "复制" in station_note else RED)
 pad(98,666,174,51,"返回单局","return_single")
func travel_popup():
 if panel in ["dispatch","confirm_journey"]:dispatch_screen()
 elif panel=="depot":depot_screen()
 elif panel in ["arrival","leg_result"]:arrival_screen()
 else:
  box(342,211,756,376,INK)
  draw_rect(Rect2(347,216,746,366),GOLD,false,1)
  if panel=="return_check":
   text(395,290,"返回最近车站？",29,GOLD)
   text(395,357,"将放弃本段尚未交付的进度，保留最近一次停站存档。",19)
   text(395,406,"联运锁定始发编组，单局中可改装或参加好友约战。",17,PALE)
   pad(395,480,178,49,"继续行驶","return_pause")
   pad(614,480,188,49,"回到车站","station",true)
   pad(842,480,181,49,"返回单局","return_single")
  else:
   text(393,284,"本段未完成   /   "+s.reason,28,RED)
   text(393,346,"%s   ·   已交付 %d 段   ·   本段未扣款"%[s.route[0],rail.state.stage],19)
   text(393,396,{"钢板不足":"提前开炉或预装钢板，抵达后无法补货。","冷却回路过热":"先关炉再开泵，或回站修理机组。","风暴追上列车":"进站维修或补电，冲坡前需留足牵引。","失电停车":"回站购买额外电量，也可以试试滑行。","坡口验货未通过":"预装钢板也计入 344 米处的 6 块验货。"}.get(s.reason,Incident.HINTS[s.m]),18,PALE)
   pad(395,480,190,49,"重试本段","retry",true)
   pad(621,480,200,49,"回站交易","station")
   pad(852,480,178,49,"返回单局","return_single")

# The signal box consumes the simulation's state only. Drawing never rolls events.
func risk_action(id):
 match id:
  "risk":
   if touring:show_panel("return_check")
   else:
    chosen=s.incident.bulletin if s.incident else randi_range(1,Incident.TOTAL)
    show_panel("risk")
  "risk_roll":chosen=1+(chosen-1+randi_range(1,Incident.TOTAL-1))%Incident.TOTAL
  "risk_next":chosen=1+chosen%Incident.TOTAL
  "risk_prev":chosen=1+posmod(chosen-2,Incident.TOTAL)
  "risk_line0","risk_line1","risk_line2":
   restart(int(id.right(1)),0,false,chosen)
  "risk_tour":
   check_rail()
   tour_risk=chosen
   show_panel("confirm_journey" if rail.available() else "dispatch")
  "toggle_risk":tour_risk=0 if tour_risk else chosen
  "resolve","detour","rescue":
   if s.incident:
    var before=s.commands.size()
    s.command({"resolve":5,"detour":6,"rescue":7}[id])
    if s.commands.size()>before:sound(1)
   return true
  _:return false
 sound(0)
 return true

func risk_screen():
 tour_frame("灾难调度","北境铁路    /    应急行车令")
 var gold=0
 var aided=0
 for id in range(1,Incident.TOTAL+1):
  for m in range(3):
   var key="%02d-%d"%[id,m]
   if best.get_value("storm",key,0)>20000:gold+=1
   if best.get_value("aid",key,false):aided+=1
 text(791,106,"单局    金章 %d / 36     ·     救援 %d / 27"%[gold,aided],19,ICE)
 pad(1186,75,158,43,"返回","back")
 line(96,146,1340,146,Color("415567"))
 text(98,204,"第 %02d 号"%chosen,31,GOLD)
 pad(266,168,58,42,"◀","risk_prev")
 pad(335,168,58,42,"▶","risk_next")
 pad(411,168,156,42,"随机调度    R","risk_roll")
 text(641,198,"相同编号的险段、难度和求援位置固定，可分享 AS6 挑战码。",18,PALE)
 for i in range(3):
  var x=96+i*420
  var d=Incident.new(i,chosen)
  var r=Sim.ROUTES[i]
  box(x,248,400,348,Color("122732"))
  draw_texture_rect_region(SCENERY[i],Rect2(x,248,400,145),Rect2(0,122,1774,643))
  box(x,343,400,50,Color(INK,.86))
  text(x+18,376,r[0],23)
  text(x+178,374,"%d m    /    %d 秒    /    %d 块"%[r[5],r[6]+Incident.GRACE[i],r[7]],16,PALE)
  text(x+16,430,Incident.NAMES[i],23,GOLD)
  for j in range(3):box(x+309+j*21,412,16,16,RED if j<=d.severity else Color("36495b"))
  text(x+16,463,["入桥前限速。重车更易压垮桥跨。","冰面附着力低，撒砂只能维持 16 秒。","起火后隔离牵引，靠惯性滑行 4 秒。"][i],17)
  var key="%02d-%d"%[chosen,i]
  var saved=best.get_value("storm",key,0)
  var rank=clampi(ceili(saved/10000.0),0,3)
  var aid="已救援" if best.get_value("aid",key,false) else ("有求援" if d.rescue_at>0 else "无求援")
  text(x+16,494,"支线 +%d m   /   %s"%[d.extra,aid],17,PALE)
  if rank:text(x+234,494,"%s  %.2f s"%[Sim.MEDALS[rank],(rank*10000-saved)/20.0],16,GOLD if rank==3 else ICE)
  pad(x+16,524,368,50,"%d     驶入%s"%( [i+1,r[0]] ),"risk_line"+str(i))
 line(96,623,1340,623,Color("415567"))
 text(98,668,"行车中可暂停，再选择处置险情、提前绕行或投送钢板" if mobile or pad_active else "4  处置险情      5  提前绕行      6  投送钢板      空格  暂停调度",20,ICE)
 text(98,711,"单局救援并抵达可收集勋记。联运投送 1 块钢板，到站另付 12 点。",17,PALE)
 pad(1004,655,329,60,"三站联运    /    第 %02d 号"%chosen,"risk_tour",true)
func incident_hud(y):
 var d=s.incident
 var ink=ICE if d.safe or d.bypass else RED
 for p in [d.entry,d.end]:
  var n=p*5.0/s.route[5]
  var j=mini(4,int(n))
  var top=lerpf(y[j],y[j+1],n-j)
  line(267+n*164.8,top-11,267+n*164.8,top+7,ink,3)
 var marker=267+d.entry*824/s.route[5]
 box(marker,754,(d.end-d.entry)*824/s.route[5],4,ink)
 if d.rescue_at>0:draw_circle(Vector2(267+d.rescue_at*824/s.route[5],756),5,ICE if d.support else GOLD)
 if panel!="" or s.reason:return
 var title="调度 %02d   /   "%d.bulletin+Incident.NAMES[s.m]
 var detail="前方 %d m    ·    道岔提前 60 m 关闭"%ceili(d.entry-s.x)
 var button=""
 var second=""
 var distance=ceili(d.entry-s.x)
 if d.safe:
  title="险段已通过    /    %s"%("救援完成" if d.support else "继续交付")
  detail=d.report()
  ink=ICE
 elif d.offer(s):
  title="道班求援    /    还剩 %d m"%ceili(d.rescue_at-s.x)
  detail="投送 1 块钢板"+("，援助 +1" if on_run else ("，到站 +12 点" if touring else "，记入战报"))
  ink=GOLD
  if s.plates():button="6   投送钢板"
  else:detail+="    ·    需先开炉"
 elif d.bypass:
  title="支线行驶    /    增程 %d m"%d.extra
  detail="绕过%s    ·    %d m 后汇合"%[Incident.NAMES[s.m],ceili(d.distance_left(s)-(s.route[5]-d.end))]
 elif d.warning(s):
  title=Incident.NAMES[s.m]+("   /   前方 %d m"%distance if distance>0 else "   /   险段内")
  if s.m==0:
   detail="限速 %.1f km/h    ·    "%(floorf(d.speed_limit(s.mass())*36)/10.0)+("限速器已投入" if d.governor else "超速将坍塌")
   if d.governor:ink=ICE
  elif s.m==1:
   detail="附着 %.3f    ·    "%d.adhesion(s,s.route[3])+("撒砂 %.1f 秒"%(d.sand/20.0) if d.sand else ("砂箱已空" if d.sand_used else "入冰区前再撒砂"))
   if d.sand:ink=ICE
  elif d.isolation:
   detail="牵引已隔离    ·    %.1f 秒后恢复"%(d.isolation/20.0)
  elif d.burning:
   detail="机舱起火    ·    %.1f 秒内隔离"%((160-20*d.severity-d.fire_ticks)/20.0)
  else:detail="火警出现后按 4，隔离牵引 4 秒" if not d.fire_ticks else "火已扑灭，恢复牵引"
  if d.can_act(s):button="4    "+Incident.ACTION[s.m]
  if d.fork_open(s):
   second="5   绕行 +%d m"%d.extra
   title=Incident.NAMES[s.m]+"  %d m   /   道岔 %d m"%[distance,distance-60]
 elif s.t<d.notice_until:detail=d.notice
 elif not d.cue:ink=GOLD
 var h=135 if button or second else 83
 box(1016,113,383,h,Color(INK,.95))
 box(1016,113,5,h,ink)
 text(1037,145,title,20,ink)
 if mobile or pad_active:
  if button:button=button.trim_prefix("4 ").trim_prefix("6 ").strip_edges()
  second=second.trim_prefix("5 ").strip_edges()
  detail=detail.replace("按 4","点隔离")
 text(1037,178,detail,16,PALE)
 if button:pad(1036,194,150,40,button,"rescue" if d.offer(s) else "resolve",true)
 if second:pad(1199,194,182,40,second,"detour")
func incident_scene(t):
 var d=s.incident
 if d.offer(s) and not info:
  # The rescue post moves past the camera as the locomotive approaches.
  var px=340.0+(d.rescue_at-s.x)*4.7
  line(px,304,px,234,INK,7)
  box(px-25,200,50,49,INK)
  draw_rect(Rect2(px-23,202,46,45),GOLD,false,2)
  box(px-3,209,6,21,GOLD)
  box(px-3,234,6,6,GOLD)
  halo(px,223,32+sin(t*9)*9,GOLD)
 if d.bypass:
  if d.in_zone(s.x):
   for j in range(21):
    var x=j*74-fposmod(d.odometer*24,74.0)
    line(x,525,x+31,514,ICE,4)
  return
 if d.safe or s.x<d.entry-60:return
 var a=clampf((s.x-d.entry+60)/60,0.0,1.0)
 if s.m==1:
  box(0,126,1440,370,Color(.65,.88,1,.15*a))
  for j in range(126):
   var x=fposmod(j*79.2-t*(320+j%6*21),1440)
   var y=116+fposmod(j*121.3+t*(98+j%7*18),380)
   line(x,y,x-14,y+6,Color(.88,.97,1,.57*a),1+(j%3)*.5)
  box(0,493,1440,6,Color(.65,.96,1,a))
  if d.sand>0:
   for k in range(42):
    var u=fposmod(k*.17+t*2.8,1.0)
    box(1327-u*130,470+25*u*u+sin(k*7)*3,3,3,GOLD)
 elif s.m==0:
  var col=ICE if s.v<=d.speed_limit(s.mass()) else RED
  for j in range(19):
   var x=j*85-fposmod(d.odometer*24,85.0)
   line(x,525,x+15,510,col,5)
   line(x+13,525,x+28,510,col,5)
  if s.reason==Incident.FAIL[0]:
   for i in range(4):
    line(1040+i*80,495,1074+i*80,565,INK,12)
    line(1074+i*80,565,1055+i*80,587,INK,12)
func fire_fx(t):
 var d=s.incident
 var size=d.isolation/80.0 if d.isolation else 1.0+d.fire_ticks/210.0
 halo(1155,351,72*size,RED)
 for j in range(38):
  var u=fposmod(.139*j+t*1.12,1.0)
  var dx=sin(j*47.71)*38-u*u*175
  var col=Color(.14,.15,.17,.55*(1-u)) if not d.isolation else Color(.85,.97,1,.55*(1-u))
  draw_circle(Vector2(1150+dx,310-u*132),size*(7+19*u),col)
 # Wind advects hot particles above the louvres. Cooler smoke trails behind.
 for layer in range(3):
  var col=[Color(1,.21,.02,.47),Color(1,.5,.03,.65),Color(1,.87,.35,.85)][layer]
  for k in range(52):
   var age=fposmod(k*.618+t*(1.5+.27*sin(k*9)),1.0)
   var drift=age*age*(s.wind+s.v)*1.6
   var width=38.0-layer*8
   var dx=width*sin(k*31.37+layer*2.6)+sin(age*7+k)*6
   var rise=age*(76-layer*22)*(1.0+.27*cos(k*2.1))*size
   var at=Vector2(1150+dx-drift*size,371-rise)
   draw_circle(at,(1.5+9*(1-age))*size,Color(col,col.a*(1-age*age)))
 for i in range(28):
  var u=fposmod(i*.41+t*(.77+.35*cos(i)),1.0)
  var x=1155+sin(i*4.7)*36-u*u*175
  var y=360-u*(88+cos(i)*55)*size
  line(x,y,x+2+u*4,y+4,Color(GOLD,(1-u)*size),1.5)

func gain():
 return volume*.1 if not testing and not mute else 0.0
func load_prefs():
 var cfg=ConfigFile.new()
 var path=record_path+".prefs"
 if not FileAccess.file_exists(path) or cfg.load(path)!=OK:return
 for k in ["volume","ambience"]:
  var val=cfg.get_value("cab",k,get(k))
  if typeof(val)==TYPE_INT:set(k,clampi(val,0,10))
 for k in ["motion","mute","learned","vibration"]:
  var val=cfg.get_value("cab",k,get(k))
  if typeof(val)==TYPE_BOOL:set(k,val)
func save_prefs():
 if testing:return
 var cfg=ConfigFile.new()
 for k in ["volume","ambience","motion","mute","learned","vibration"]:cfg.set_value("cab",k,get(k))
 prefs_error="" if cfg.save(record_path+".prefs")==OK else "设置保存失败"
 if gain()==0:
  sample.stop()
  track.stop()
  stage_audio.silence()
  machinery.silence()
func go_title():
 if camp_dirty and not write_camp():return
 on_run=false
 if dirty_rail and not save_rail():return
 story.active=false
 touring=false
 trading.clear()
 restart(0)
 clean=false
 focus_item=1 if learned else 0
 panel="title"
func cab_action(id):
 if panel=="title" and id in ["tour","risk","yard","maps","manual","share"]:
  to_title=true
  panel=""
  held=false
  return false
 match id:
  "cab_start":
   restart(0)
   clean=false
  "quit_ask","pause","home_ask":show_panel(id)
  "home":go_title()
  "quit_game":_notification(NOTIFICATION_WM_CLOSE_REQUEST)
  "settings":
   options_origin=panel
   show_panel("settings")
  "volume+","volume-","ambience+","ambience-":
   var k=id.left(-1)
   set(k,clampi(get(k)+(1 if id.ends_with("+") else -1),0,10))
   if k=="volume" and volume>0:mute=false
   save_prefs()
  "vibration":
   vibration=not vibration
   save_prefs()
   pulse()
  "motion":
   motion=not motion
   save_prefs()
  "cab_back":
   match panel:
    "settings":panel=options_origin
    "home_ask":panel="pause"
    "quit_ask":panel="title"
    "pause":dismiss()
  _:return false
 if id!="quit_game":sound(0)
 return true

const Station=preload("res://src/ui/station.gd")
var camp=preload("res://src/world/survival.gd").new()
var camp_path="user://survival-08.dat"
var on_run=false
var camp_dirty=false
var camp_id=1
var winter=false
var camp_return="title"
var camp_error=""
func write_camp():
 if transient or camp.save(camp_path):
  camp_dirty=false
  camp_error=""
  return true
 camp_error="写入失败，请检查磁盘空间，再重试保存。"
 return false
func camp_view():
 held=false
 live=false
 show_panel("camp_end" if camp.a.end else ("camp_event" if camp.a.pending else "camp"))
func depart_camp():
 if not camp.can_leave() or camp_dirty:return
 s=camp.train()
 ride.reset(s)
 photo.reset_cab()
 clean=false
 live=false
 phase=0
 held=false
 info=false
 warn=false
 ghost.clear()
 rival=""
 panel=""
 queue_redraw()
func arrive_camp():
 if not camp.settle(s):
  show_panel("camp_fail")
  return
 camp_dirty=not write_camp()
 camp_view()
func campaign_action(id):
 if id=="survival" and panel=="title":
  on_run=true
  camp_error=""
  if camp.a.is_empty():camp.restore(camp_path)
  if camp.a.is_empty():
   camp_id=1
   camp_return="title"
   show_panel("camp_new")
  else:camp_view()
  return true
 if not on_run:return false
 if camp_dirty:
  if id=="camp_save":write_camp()
  elif id=="camp_revert":
   var previous=camp.a
   if camp.restore(camp_path):
    camp_dirty=false
    camp_error=""
    camp_view()
   else:camp.a=previous
  return true
 match id:
  "camp_reset":
   camp_return=panel
   winter=camp.a.winter
   camp_id=camp.a.id%12+1
   show_panel("camp_new")
  "camp_mode":winter=not winter
  "camp_next":camp_id=camp_id%12+1
  "camp_prev":camp_id=posmod(camp_id-2,12)+1
  "camp_begin":
   var old=camp.a
   camp.begin(camp_id,winter)
   if write_camp():camp_view()
   else:camp.a=old
  "camp_home":go_title()
  "camp_back":
   if panel=="camp_new" and camp_return!="title":camp_view()
   elif panel=="camp_return":dismiss()
   elif panel=="camp_fail":camp_view()
   elif panel=="camp_warn":camp_view()
   else:go_title()
  "camp_depart":
   if not camp.can_leave():return true
   if camp.shortage()>0 or camp.a.hp.any(func(h):return h>0 and h<=camp.damage()+8):show_panel("camp_warn")
   else:depart_camp()
  "camp_confirm","retry":depart_camp()
  "camp_resume":dismiss()
  "camp_stop":camp_view()
  "maps","risk","tour","leave_ask","yard","share":show_panel("camp_return")
  "3","yes":return true
  "camp_copy":
   DisplayServer.clipboard_set(camp.summary())
   camp.message="远征手记已复制"
  _:
   if id.begins_with("camp_buy_") or id.begins_with("camp_choice_"):
    var old=camp.a.duplicate(true)
    var hint=camp.message
    var ok=camp.transact(id.substr(9)) if id.begins_with("camp_buy_") else camp.choose(int(id[-1]))
    if ok:
     if write_camp():camp_view()
     else:
      camp.a=old
      camp.message=hint
   else:return false
 sound(0)
 return true
