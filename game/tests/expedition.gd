extends SceneTree
const Camp=preload("res://src/world/survival.gd")
var total=0
var failures=0
func test(ok,msg):
 total+=1
 if not ok:
  failures+=1
  push_error(msg)
func drive(s):
 var d=s.incident
 while not s.reason:
  if s.t==0 or (s.heat and s.plates()>=s.route[7]+4):s.command(1)
  if s.temp>87 and not s.pump or s.pump and s.temp<70:s.command(2)
  if d:
   if d.offer(s) and s.plates()>0:s.command(7)
   if d.can_act(s) and d.entry-s.x<[95,8,0][s.m]:s.command(5)
  s.step()
func _init():
 winter_runs()
 var folder=OS.get_environment("ASHLINE_TEST_DIR")
 var path=(folder if folder else "user://").path_join("survival-%d.dat"%Time.get_ticks_usec())
 var n=0
 var orders=[]
 for id in range(1,13):
  var c=Camp.new()
  c.begin(id)
  if c.a.events not in orders:orders.append(c.a.events)
  test(c.transact("hire2") and c.transact("room1"),"starter")
  for stage in range(6):
   if stage==1:test(c.transact("hire1"),"driver")
   if stage==2:test(c.transact("room3"),"guard")
   if c.a.fuel<2:test(c.transact("fuel"),"fuel")
   if not c.can_leave():
    test(false,"cannot leave "+str(c.a))
    break
   var s=c.train()
   test(s.mass()==200000+c.mass_t()*1000,"mass")
   drive(s)
   if not s.medal():
    test(false,"failed %d/%d %s %.1f m"%[id,stage,s.reason,s.x])
    break
   test(c.settle(s) and not c.settle(s),"once")
   test(c.save(path),"save")
   var reloaded=Camp.new()
   test(reloaded.restore(path) and reloaded.a==c.a,"reload")
   c=reloaded
   if c.a.pending:
    test(not c.transact("food") and c.train()==null,"decision required")
    var index=0
    if c.a.events[stage]==4:index=1
    if not c.allowed(c.choices()[index]):index=1
    test(c.choose(index) and not c.choose(index),"choose once")
  if id==1:print(c.summary())
  if c.a.step==6:n+=1
  test(c.a.end=="北境灯塔","ending %d %s"%[id,c.a.end])
 print("Convoys ",n,"/12, event orders ",orders.size())
 var c=Camp.new()
 c.begin(1)
 test(not c.transact("heal"),"no clinic")
 var base=c.train()
 test(c.transact("hire4") and c.train().capacity()==base.capacity()+1.5,"engineer")
 test(c.transact("hire3") and c.damage()==4,"doctor")
 test(not c.transact("hire1"),"beds")
 c.a.parts=12
 test(c.transact("room2") and c.transact("hire1") and not c.transact("room2"),"beds in use")
 test(c.transact("room0") and not c.transact("room3"),"two slots")
 c.a.hp[1]=5
 c.health(-6)
 test(c.a.hp[1]==0 and not c.transact("hire1"),"death")
 test(c.transact("heal") and c.a.hp[1]==0 and c.a.hp[0]==100,"only living")
 c.begin(1)
 c.a.food=0
 c.a.hp[0]=30
 var s=c.train()
 drive(s)
 test(c.settle(s) and c.a.end=="无人应答","starvation")
 c.begin(5)
 c.a.fuel=0
 c.a.parts=1
 test(not c.transact("food") and c.transact("fuel"),"reserve enough fuel")
 c.a.hp[0]=40
 c.a.pending=true
 c.a.step=1
 c.a.journal=["A"]
 c.a.events=[2,0,1,3,4]
 test(c.choose(0) and c.a.hp[0]==16,"hostile")
 c.a.parts=0
 c.a.fuel=0
 c.finish()
 test(c.a.end=="最后的炉火","stranded")
 c.begin(3)
 test(c.save(path),"rotate")
 c.transact("hire1")
 test(c.save(path),"rotate again")
 var bad=FileAccess.open(path,FileAccess.WRITE)
 bad.store_var({"version":-1})
 bad.close()
 test(c.restore(path) and c.a.id==3 and c.a.hp[1]==-1,"recovery")
 for suffix in ["",".bak",".pending"]:
  if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 c.begin(1)
 c.a.step=6
 c.finish()
 test(c.a.end=="归港之夜","quiet night")
 c.a.hp[1]=0
 c.finish()
 test(c.a.end=="空着的座位","lost passenger")
 c.begin(1,true)
 c.a.rooms=[0,1]
 c.a.parts=0
 c.a.fuel=0
 c.finish()
 test(c.a.end=="" and c.transact("room0") and c.transact("room1") and c.transact("fuel") and c.transact("fuel") and c.can_leave(),"salvage before stranding")
 var clone=c.a.duplicate(true)
 test(c.available("boost") and clone==c.a,"read-only offer")
 test(c.transact("boost") and c.fuel_cost()==4 and c.train().capacity()==17.5,"boost")
 test(c.transact("boost") and c.fuel_cost()==3 and c.train().capacity()==15.5,"cancel boost")
 print("Survival tests ",total," failures=",failures)
 quit(int(failures>0))

func winter_runs():
 var victories=0
 for id in range(1,13):
  var c=Camp.new()
  c.begin(id,true)
  test(c.a.food==6 and c.fuel_cost()==3 and c.damage()==16,"winter")
  c.transact("hire2")
  c.transact("room1")
  for stage in range(6):
   if not c.at_camp():break
   if stage==1:c.transact("hire1")
   if stage>=2 and 0 not in c.a.rooms:c.transact("room0")
   while c.a.fuel<3 and c.transact("fuel"):pass
   if not c.can_leave():break
   if c.a.hp[0]<56:c.transact("heal")
   var s=c.train()
   drive(s)
   test(c.settle(s),"winter drive")
   if c.a.pending:
    var idx=c.a.events[stage]
    var option=[0,0,1,0,1][idx]
    if not c.allowed(c.choices()[option]):option=[0,1,0,2,2][idx]
    test(c.choose(option),"winter choice")
  if c.a.end=="北境灯塔":victories+=1
  else:print("Winter ",id," ",c.summary()," resources ",c.a.fuel," ",c.a.parts)
 print("Winter lighthouse ",victories,"/12")
 test(victories==12,"winter completion")
