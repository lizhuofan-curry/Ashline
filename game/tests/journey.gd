extends SceneTree
const Tour=preload("res://src/world/journey.gd")
const Sim=preload("res://src/train/sim.gd")
var path=OS.get_environment("ASHLINE_TEST_DIR").path_join("test-expedition-"+str(Time.get_ticks_usec())+".dat") if OS.get_environment("ASHLINE_TEST_DIR")!="" else "user://test-expedition-"+str(Time.get_ticks_usec())+".dat"
var failures=0
var tests=0
func verify(valid,why):
 tests+=1
 if not valid:
  failures+=1
  push_error(why)
func drive(sim,extra=4,drop=false):
 while sim.reason=="":
  if sim.t==[600,400,600][sim.m] or (sim.heat and sim.plates()>=sim.route[7]+extra):sim.command(1)
  if (sim.temp>87 and not sim.pump) or (sim.pump and sim.temp<70):sim.command(2)
  if drop and not sim.lost and sim.plates()>=sim.route[7]+extra:sim.command(3)
  sim.step()
func _init():
 var trip=Tour.new()
 verify(not trip.begin("bad"),"invalid layout")
 verify(trip.begin(Sim.STOCK),"stock")
 verify(trip.save(path),"write initial")
 var before=trip.state.duplicate(true)
 var fail=trip.train()
 while not fail.reason:fail.step()
 verify(fail.medal()==0 and not trip.settle(fail) and trip.state==before,"failed leg cannot earn money")
 for stage in range(3):
  var vehicle=trip.train()
  if stage>0:
   verify(vehicle.plates()==2,"preload")
   verify(absf(vehicle.temp-(12.0+(trip.state.history[-1].arrival_temp-12.0)*exp(-1.2*32/105)))<0.000001,"temp")
   verify(vehicle.route[8]==Sim.ROUTES[stage][8]+1,"bonus")
  drive(vehicle)
  print("Stage ",stage,": ",vehicle.reason,", time=",vehicle.t/20.0,", plates=",vehicle.plates(),", initial wear=",vehicle.wear)
  verify(vehicle.medal()!=0,"complete leg")
  if not trip.settle(vehicle):
   push_error("cannot settle")
   quit(1)
   return
  verify(not trip.settle(vehicle),"duplicate payout denied")
  verify(trip.state.wear>=1 and trip.state.stage==stage+1,"wear")
  verify(trip.state.cargo==0 and trip.state.reserve==0,"one-use cargo/energy")
  verify(trip.save(path),"station autosave")
  if stage<2:
   var worn=trip.train()
   verify(trip.purchase("repair"),"repair")
   var repaired=trip.train()
   verify(repaired.wear<worn.wear and repaired.forces()[2]<worn.forces()[2],"repairs reduce waste heat")
   for item in ["pack","pack","charge","express"]:verify(trip.purchase(item),"trade "+item)
   verify(trip.save(path),"save after trade")
   var restored=Tour.new()
   verify(restored.restore(path) and restored.state==trip.state,"load after trade")
   trip=restored
 print("End score ",trip.value(),", cash ",trip.state.money,", surplus ",trip.state.steel)
 verify(trip.done() and not trip.can_leave() and not trip.purchase("part"),"end locks trades")
 verify(trip.summary().contains("三站联运") and trip.summary().split("\n").size()==5,"receipt")
 var corrupt=FileAccess.open(path,FileAccess.WRITE)
 corrupt.store_var({"format":999},false)
 corrupt.close()
 var fallback=Tour.new()
 verify(fallback.restore(path) and fallback.state.stage==2 and fallback.failure!="","backup recovery")
 trip.begin("102100")
 var miswired=trip.train()
 drive(miswired,0,true)
 verify(miswired.trips==1 and miswired.reason=="钢板不足" and not trip.settle(miswired),"reinforcing wrong wagon leaves tail overloaded")
 for layout in ["012000","102010","201000"]:
  trip.begin(layout)
  if layout[0]=="1":
   for charge in range(3):trip.purchase("charge")
  var vehicle=trip.train()
  drive(vehicle,0,true)
  if not vehicle.medal():
   print("Cannot arrive with dropped ",layout," in this strategy; try earlier")
   vehicle=trip.train()
   while not vehicle.reason:
    if vehicle.t==0:vehicle.command(1)
    if vehicle.heat and vehicle.plates()>=10:
     vehicle.command(1)
     vehicle.command(3)
    vehicle.step()
  print("Drop ",layout,": ",vehicle.reason," lost=",vehicle.lost)
  verify(vehicle.lost and trip.settle(vehicle),"drop first leg "+layout)
  verify(not trip.state.tail,"missing tail")
  if layout.begins_with("1"):
   verify(trip.state.money==22,"funds after forced cut")
   verify(not trip.can_leave() and trip.train()==null,"furnace required")
   verify(trip.purchase("restore") and trip.state.money==-10 and trip.can_leave(),"rescue loan")
  else:
   var partial=trip.train()
   verify(partial.lost and partial.started_short and not partial.present(int(layout[0])),"loss persists")
   verify(trip.state.parts==(0 if layout[0]=="0" else 1),"spare inventory")
   verify(trip.purchase("restore") and not trip.train().lost,"repurchase")
 trip.begin("012000")
 for item in ["sell","restore","unpack","pack","repair"]:verify(not trip.purchase(item),"guard "+item)
 for k in range(3):verify(trip.purchase("charge"),"charge")
 verify(not trip.purchase("charge") and trip.state.money==0,"no overdraft")
 verify(Sim.ROUTES[1][7]==12 and Sim.ROUTES[1][8]==18,"no mutation")
 for suffix in ["",".bak",".pending"]:
  if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 print("Journey checks: ",tests," failures=",failures)
 quit(1 if failures else 0)
