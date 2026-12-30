extends SceneTree
const Sim=preload("res://src/train/sim.gd")
const Tour=preload("res://src/world/journey.gd")
var checks=0
var failures=0
var scene
func check(ok,msg):
 checks+=1
 if not ok:
  failures+=1
  push_error(msg)
func drive(s,mode,help=true,start=0,bonus=4):
 var d=s.incident
 while not s.reason:
  if s.t==start*20 or (s.heat and s.plates()>=s.route[7]+bonus):s.command(1)
  if s.temp>87 and not s.pump or s.pump and s.temp<70:s.command(2)
  if help and d.offer(s) and s.plates()>0:s.command(7)
  if mode==1 and d.fork_open(s):s.command(6)
  if mode==2 and d.can_act(s) and d.entry-s.x<([95,8,0][s.m]):s.command(5)
  s.step()
 return s
func _initialize():
 run.call_deferred()

func run():
 var folder=OS.get_environment("ASHLINE_TEST_DIR")
 var path=(folder if folder else "user://").path_join("storm-%s.dat"%Time.get_ticks_usec())
 scene=load("res://main.tscn").instantiate()
 scene.testing=true
 scene.mute=true
 scene.record_path=path+".ini"
 scene.save_path=path
 root.add_child(scene)
 var main_gold=0
 var branch_gold=0
 var ignores=[0,0,0]
 for m in range(3):
  for id in range(1,13):
   var reckless=Sim.new(m)
   reckless.enable_risk(id)
   drive(reckless,0)
   if not reckless.medal():ignores[m]+=1
   if m!=1:check(reckless.reason==Sim.Incident.FAIL[m],"unattended "+reckless.reason)
   for mode in [1,2]:
    var s=Sim.new(m)
    s.enable_risk(id)
    var d=s.incident
    drive(s,mode)
    check(d.support==(d.rescue_at>0),"missed call")
    check(d.bypass==(mode==1) and d.safe,"route")
    check(absf(s.x+(d.extra if mode==1 else 0)-d.odometer)<0.0001,"distance")
    check(s.medal()==3,"%s / %d / %d / %d"%[s.reason,m,id,mode])
    if s.medal()==3:
     if mode==1:branch_gold+=1
     else:main_gold+=1
    if mode==2 and m==1:check(s.t<reckless.t and d.ice_distance<reckless.incident.ice_distance,"ice")
    if mode==2 and m==2:check(d.fire_ticks==80 and not d.burning,"fire")
    check(scene.challenge(s.code()) and scene.ghost.size()==s.t+1 and scene.ghost[-1]==s.x,"ghost "+s.code())
    check(scene.s.incident.bulletin==id and scene.s.record_key()==s.record_key(),"dispatch")
    scene.action("retry")
    check(scene.s.incident.entry==d.entry and scene.s.t==0,"retry")
    if "--replay-list" in OS.get_cmdline_user_args():
     print("GOLD|%d|%02d|%d|%.2f|%d|%d|%s"%[m,id,mode,s.t/20.0,int(d.support),d.extra,s.code()])
    if id==1 and mode==2:print("Replay ",s.code()," ",s.t/20.0,"s")
 print("Gold direct=",main_gold," bypass=",branch_gold," unattended failures=",ignores)
 for code in ["AS6-012000-0-0-0","AS6-012000-13-0-0","AS6-012000-1-0-0-7-Z","AS6-012000-1-0-0-6-Z","AS6-012000-1-0-0-5-Z"]:
  check(not scene.challenge(code),"accepted "+code)
 var b=Sim.new()
 b.enable_risk(3)
 var h=b.incident
 b.x=h.entry-60.0
 b.command(6)
 check(not h.bypass,"fork locked")
 b.x=h.entry-10.0
 b.v=18.0
 b.command(5)
 check(b.forces()[9]>0 and b.forces()[4]==0,"brakes")
 check(h.speed_limit(b.mass(true))>h.speed_limit(b.mass()),"weight")
 while not b.reason:b.step()
 check(b.reason==Sim.Incident.FAIL[0],"late braking")
 var fire=Sim.new(2)
 fire.enable_risk(1)
 fire.x=fire.incident.entry-.05
 var temp_rate=fire.forces()[2]
 fire.step()
 check(fire.incident.burning and fire.forces()[2]>temp_rate+2,"fire heat")
 fire.command(5)
 for i in range(79):fire.step()
 check(fire.incident.isolation==1 and fire.forces()[4]==0,"isolation")
 fire.step()
 check(not fire.incident.burning and fire.forces()[4]>0,"reset")
 var ice=Sim.new(1)
 ice.enable_risk(1)
 ice.x=ice.incident.entry
 var limit=ice.forces()[4]
 ice.command(5)
 check(ice.forces()[4]>limit and ice.incident.sand==320,"adhesion")
 ice.command(5)
 check(ice.commands.size()==1,"one sand load")
 var aid=Sim.new()
 aid.enable_risk(1)
 aid.x=aid.incident.rescue_at-1
 aid.command(7)
 check(not aid.incident.support,"needs plate")
 aid.work=1200.0
 aid.command(7)
 aid.command(7)
 check(aid.work==600 and aid.incident.support,"no duplicate rescue")
 var tour=Tour.new()
 tour.begin(Sim.STOCK)
 tour.state.erase("risk")
 check(tour.valid(tour.state) and tour.train().incident==null,"v05 migration")
 for id in range(1,13):
  tour.begin(Sim.STOCK,id)
  for m in range(3):
   var vehicle=tour.train()
   drive(vehicle,2)
   if not vehicle.medal():
    check(false,"tour %d leg %d %s"%[id,m,vehicle.reason])
    break
   var cash=tour.state.money
   check(tour.settle(vehicle) and not tour.settle(vehicle),"settle")
   check(tour.state.money==cash+28+(12 if vehicle.incident.support else 0),"pay")
   check(tour.save(path),"save")
   tour=Tour.new()
   check(tour.restore(path) and tour.bulletin()==id and tour.state.stage==m+1,"load")
   if m!=2:
    for item in ["repair","pack","pack","charge"]:check(tour.purchase(item),"shop")
  check(tour.done() and tour.summary().contains("灾难调度"),"summary")
  if id==1:print(tour.summary())
 for suffix in ["",".bak",".pending"]:
  if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 scene.release_audio()
 scene.free()
 print("Storm tests ",checks," failures=",failures)
 quit(1 if failures else 0)
