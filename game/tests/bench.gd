extends SceneTree
const Fleet=preload("res://src/train/freight.gd")
const Tech=preload("res://src/combat/research.gd")
func _initialize():
 var passed=0
 for m in range(3):
  for b in range(5):
   var f=Fleet.new()
   f.decode(f.STOCK[m])
   var profile={"levels":[3,3,3,3],"body":b,"gun":b}
   f.load_stock(f.Damage.empty_stock(),profile)
   var start_energy=f.capacity
   var initial_mass=f.mass
   var initial_power=f.available
   var blocked=f.blocked()
   if not blocked:
    for tick in range(3600):
     if f.reason:break
     if not f.shield and not f.passed and f.train.v>f.SAFE[m]-.3:f.notch=1
     if f.left()+9<=f.stopping():f.notch=2
     f.step()
   print("DRIVE|%s|%s|%.0f|%.0f|%.1f|%.2f|%.2f|%s"%[f.train.route[0],Tech.TYPES[b],initial_mass,initial_power,start_energy,f.train.t*.05,f.train.remaining(),blocked if blocked else f.reason])
   if f.success:passed+=1
 print("Drive bench ",passed,"/15")
 quit(int(passed!=15))
