extends SceneTree
const Sim=preload("res://src/train/sim.gd")

func _init():
 var count=0
 var fails=[]
 for level in range(3):
  for n in range(78):
   if level==1 and n in Sim.EXCLUDED:continue
   var solved=false
   for start in [20,0,10,30,35,15,25,5]:
    var s=Sim.new(level,n)
    while s.reason=="":
     if s.t==start*20 or (s.heat and s.plates()>=s.route[7]+4):s.command(1)
     if s.temp>87 and not s.pump or s.pump and s.temp<70:s.command(2)
     s.step()
     if s.used>s.route[8] or not is_finite(s.temp) or s.v<0:
      push_error("Physics invariant failed")
      quit(1)
      return
    if s.medal()==3:
     solved=true
     count+=1
     break
   if not solved:fails.append([level,n])
 print("Gold routes: ",count,". Unsolved: ",fails)
 quit(0 if count==207 else 1)
