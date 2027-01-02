extends SceneTree
const Book=preload("res://src/world/story.gd")
var checks=0
var errors=0
var solved=0
func verify(ok,why):
 checks+=1
 if not ok:
  errors+=1
  push_error(why)
func drive(b,extra=0):
 for start in [8,0,14,5,20]:
  var s=b.train()
  while s.reason=="":
   if s.t==start*20 or (s.heat and s.plates()>=s.route[7]+extra):s.command(1)
   if s.temp>86 and not s.pump or s.pump and s.temp<70:s.command(2)
   s.step()
  if s.medal() and s.plates()>=s.route[7]+extra:return s
 return null
func routes(b):
 var initial=b.a.duplicate(true)
 var n=b.step()
 for i in range(b.count()):
  for rig in range(b.slots(initial)):
   b.a=initial.duplicate(true)
   b.a.rig=rig
   b.change("pick"+str(i))
   var s=drive(b)
   verify(s!=null,"unreachable "+str([b.a.lap,n,i,rig,b.trust(b.a)]))
   if s==null:continue
   solved+=1
   verify(b.complete(s) and b.valid(b.a),"chapter validation")
   if n<2 and rig==0:
    b.change("next")
    routes(b)
    # Also exercise an arrival with no temperature or spare-steel bonus.
    if b.a.log[-1].peak<9500:
     b.a.log[-1].peak=9700
     routes(b)
 b.a=initial
func _initialize():
 var b=Book.new()
 var folder=OS.get_environment("ASHLINE_TEST_DIR")
 var path=(folder if folder else "user://").path_join("white-tower-%d.dat"%Time.get_ticks_usec())
 verify(b.open(path) and b.step()==0 and b.screen()=="story_call","first radio call")
 verify(not b.commit("pick2") and not b.commit("again") and not b.commit("rig"),"no shortcut")
 routes(b)
 verify(b.commit("pick0") and b.train().mass()==200720.,"load survivors")
 verify(not b.commit("rig") and b.commit("revise"),"first chapter locked")
 verify(b.commit("pick1") and b.train().mass()==204200. and b.train().route[7]==12,"generator changes order")
 var bad=b.train()
 bad.drive=false
 while not bad.reason:bad.step()
 verify(not b.commit("arrive",bad) and b.step()==0,"failed drive does not settle")
 var real=drive(b,2)
 verify(real!=null,"able to supply both factions")
 if real==null:
  quit(1)
  return
 var snap=b.a.duplicate(true)
 b.path=path+"/denied"
 verify(not b.commit("arrive",real) and b.a==snap,"failed write rolls back settlement")
 b.path=path
 verify(b.commit("arrive",real) and not b.commit("arrive",real),"award exactly once")
 verify(b.shared(b.a) and b.trust(b.a)[1]==1,"overdelivery")
 var restored=Book.new()
 verify(restored.open(path) and restored.a==b.a and restored.screen()=="story_report","resume at arrival")
 b=restored
 verify(b.commit("next") and b.commit("pick0") and b.commit("rig"),"fit first unlock")
 verify(b.train().gear[0]==2 and is_equal_approx(b.train().route[8],18.8),"perks carried over")
 var second=drive(b)
 verify(second!=null and b.commit("arrive",second) and b.commit("next"),"second arrival")
 var forged=b.a.duplicate(true)
 forged.log[0].plates=0
 verify(not b.valid(forged),"reject impossible delivery")
 forged=b.a.duplicate(true)
 forged.log[1].rig=3
 verify(not b.valid(forged),"reject locked rig")
 verify(b.commit("pick2") and b.train().route[7]==19,"cooperative ending enabled")
 var final_train=drive(b)
 verify(final_train!=null and b.commit("arrive",final_train) and b.screen()=="story_end","complete shared line")
 verify(b.a.seen==[2] and b.summary().contains("满线长明"),"collection and journal")
 verify(b.commit("again") and b.slots(b.a)==4 and b.a.seen==[2] and b.a.lap==2,"new game plus")
 routes(b)
 verify(b.commit("pick0") and b.train().route[7]==12,"second cycle quota")
 var f=FileAccess.open(path,FileAccess.WRITE)
 f.store_8(0)
 f.close()
 verify(b.open(path) and b.a.lap==2 and b.a.pick==-1 and b.a.seen==[2] and b.message!="","backup restoration")
 var corrupt=FileAccess.open(path+".bak",FileAccess.WRITE)
 corrupt.store_8(1)
 corrupt.close()
 verify(not b.open(path) and b.screen()=="story_damaged","do not overwrite unreadable save")
 verify(b.commit("new") and b.step()==0,"explicit restart")
 print("White Tower ",checks," checks, ",solved," drives, failures=",errors)
 quit(int(errors>0))
