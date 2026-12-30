extends SceneTree
const Sim=preload("res://src/train/sim.gd")
var failures=[]
var checked=0
func verify(ok,label):
 checked+=1
 if not ok:
  failures.append(label)
  push_error(label)
func _initialize():
 suite.call_deferred()
func suite():
 var all=0
 var safe=0
 for combination in ["012","021","102","120","201","210"]:
  for carg in "012":
   for heater in "013":
    for water in "014":
     var key=combination+carg+heater+water
     var sim=Sim.new()
     verify(sim.setup(key),"valid "+key)
     verify(Sim.decode(sim.code())[4]==key,"decode "+key)
     verify(sim.order[3]==3,"engine fixed")
     var flow=sim.grid(true)[0]
     verify(flow[2]==sim.furnace_kw()+sim.pump_kw() and flow[0]<=flow[1] and flow[1]<=flow[2],"wiring "+key)
     var j=sim.weakest(flow)
     sim.command(1)
     sim.command(2)
     for t in range(59):sim.step()
     verify(sim.tripped<0,"premature "+key)
     sim.step()
     verify((j>=0)==(sim.tripped>=0),"trip "+key)
     if j<0:safe+=1
     if sim.tripped>=0:
      var before=sim.tripped
      sim.command(4)
      verify(sim.tripped==before,"unsafe close "+key)
      sim.command(1)
      sim.command(4)
      verify(sim.tripped==-1 and sim.supply(2),"close "+key)
     var v=sim.v
     var mass=sim.mass()
     var a=sim.forces(true)[3]
     sim.command(3)
     verify(sim.v==v and sim.mass()<mass and sim.forces()[3]==a,"decouple "+key)
     verify(not sim.present(sim.order[0]),"tail "+key)
     all+=1
 print("Layouts ",all,", simultaneous safe ",safe,", require load management ",all-safe)
 var d=Sim.new()
 d.setup("102000")
 d.command(1)
 d.command(2)
 for k in range(60):d.step()
 verify(d.tripped==0 and d.supply(2) and not d.supply(1),"partial isolation")
 var old_work=d.work
 d.step()
 verify(d.work==old_work and d.forces()[1]<=1000,"open circuit")
 d.command(3)
 verify(d.tripped<0 and not d.heat and d.pump,"drop furnace")
 d=Sim.new()
 d.setup("012200")
 d.used=d.route[8]
 d.command(1)
 d.step()
 verify(d.extra_used>0 and d.on_grid(),"reserve battery")
 d.command(3)
 verify(not d.on_grid() and d.remaining()==0 and d.forces()[1]==0,"remove battery")
 d=Sim.new()
 d.setup("201030")
 d.command(1)
 d.command(2)
 for k in range(59):d.step()
 d.command(2)
 d.step()
 verify(d.hazard()==-1 and d.trips==0,"recover before trip")
 d.command(2)
 for k in range(60):d.step()
 verify(d.tripped==2 and d.power_log[0][0]==120,"re-arm delay")
 d.command(1)
 d.command(4)
 d.command(3)
 while d.reason=="":d.step()
 var scene=load("res://main.tscn").instantiate()
 root.add_child(scene)
 scene.testing=true
 await process_frame
 verify(scene.challenge(d.code()) and scene.s.design==d.design and scene.ghost.size()==d.t+1,"AS4 ghost")
 verify(absf(scene.ghost[-1]-d.x)<.00001,"position replay")
 print("AS4 trip replay ",d.code()," final x ",d.x)
 for bad in ["","AS4-000000-0-0","AS4-012432-0-0","AS4-012000-0-0-4-Z","AS4-012000-0-0-3-3-Z","AS4-012000-1-4","AS4-012000-0-0-zz-Z-Z"]:
  verify(not scene.challenge(bad),"reject "+bad)
 verify(scene.challenge("AS2-0-0-1up-2u2-39l-3dm-Z") and scene.s.classic,"legacy")
 scene.action("retry")
 verify(scene.s.classic and scene.ghost.size()==1096,"legacy restart")
 scene.action("yard")
 scene.action("preset_3")
 scene.action("select_2")
 scene.action("left")
 verify(scene.draft.design=="210030","move with gear")
 scene.action("equip_1")
 verify(scene.draft.design=="210010","equipment replace")
 scene.action("bench")
 verify(scene.experiments.size()==4 and scene.s.classic and scene.s.t==0,"sandbox")
 scene.action("yard_return")
 scene.action("back")
 verify(scene.s.classic and scene.ghost.size()==1096,"cancel edit")
 scene.action("yard")
 scene.action("preset_3")
 scene.action("install")
 verify(scene.s.design=="201030" and not scene.s.classic and not scene.ghost.size(),"save")
 scene.action("go")
 scene.action("1")
 scene.action("2")
 for k in range(65):scene._process(.05)
 verify(scene.s.t==60 and scene.panel=="breaker" and not scene.live,"auto pause")
 scene.action("reset_grid")
 verify(scene.s.tripped==2,"safety interlock")
 scene.action("2")
 scene.action("reset_grid")
 verify(scene.live and scene.s.tripped<0 and scene.s.heat,"resume")
 scene.action("retry")
 verify(scene.s.design=="201030" and not scene.s.trips,"loadout retry")
 scene.action("line2")
 verify(scene.s.design=="201030" and scene.s.m==2,"new route")
 scene.action("yard")
 scene.action("preset_2")
 scene.action("bench")
 for row in scene.experiments:
  var test=row[0]
  print(test.design," plates=",test.plates()," trips=",test.trips," distance=",test.x)
 scene.release_audio()
 scene.queue_free()
 await process_frame
 print("Yard tests ",checked,", failures=",failures.size())
 quit(0 if not failures.size() else 1)
