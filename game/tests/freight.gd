extends SceneTree
const Fleet=preload("res://src/train/freight.gd")
var count=0
var fails=0
func check(ok,label):
 count+=1
 if not ok:
  fails+=1
  push_error(label)
func _initialize():
 var f=Fleet.new()
 for key in Fleet.STOCK:
  check(f.decode(key) and f.code()==key and f.blocked()=="","preset")
  for _i in range(3100):
   if f.reason:break
   if not f.shield and not f.passed and f.train.v>f.SAFE[f.map]-.2:f.notch=1
   if f.left()+9<=f.stopping():f.notch=2
   f.step()
  print(key," ",f.reason," stop ",f.left()," t ",f.train.t*.05," peak ",f.peak," used ",f.train.used)
  check(f.success,"contract")
  var final=f.train.x
  f.step()
  check(f.train.x==final,"terminal")
 var keep=f.code()
 for bad in [null,11,"","FT1","FT1-10-","FT1-3a-23","FT1-22-04","FT1-22-50","FT1-22-111","FT1-22-00000000000000","FT1-01-1e","AS6-012000","FT1-01-00-11","FT1-00-00".repeat(20)]:
  check(not f.decode(bad) and f.code()==keep,"atomic parser")
 for i in range(5):
  for j in range(4):
   var key="FT1-01-"+str(i)+str(j)
   check(f.decode(key) and f.code()==key and f.bodies.size()==2,"car")
 f.decode("FT1-20-030000")
 check(f.blocked()!="" and f.axle==18.75,"overload")
 f.decode("FT1-00-101000")
 check(f.factor==.6 and f.available==1450,"bus")
 f.decode("FT1-00-101101")
 check(f.factor==1 and f.available==1850,"reinforcement")
 f.decode("FT1-00-00")
 f.train.v=16
 var d=f.stopping()
 f.notch=2
 for i in range(10):f.step()
 var normal=f.train.v
 f.decode("FT1-00-00")
 f.train.v=16
 f.notch=3
 for i in range(10):f.step()
 check(f.train.v<normal and normal<16,"emergency brake")
 f.decode("FT1-00-0040")
 f.train.v=16
 check(f.stopping()<d,"extra brakes")
 f.decode("FT1-00-0020")
 check(f.capacity==26,"reserve")
 f.decode("FT1-01-0000000000")
 for i in range(19):f.step()
 check(f.ratio>1 and f.reason=="","grace")
 f.step()
 check(f.reason.contains("车钩"),"broken")
 f.decode("FT1-01-0000000002")
 for i in range(25):f.step()
 check(f.reason=="","heavy coupler")
 for k in ["00","0030"]:
  f.decode("FT1-01-"+k)
  f.train.x=f.ROCK[0]-.1
  f.train.v=16
  f.step()
  check(f.passed and (f.reason=="")==f.shield,"armor")
 f.reset()
 f.train.x=834
 f.train.v=1
 f.step()
 check(f.reason.contains("越过"),"overshoot")
 f.reset()
 f.train.used=f.capacity
 f.step()
 check(f.reason.contains("电量"),"loss")
 f.reset()
 f.train.t=f.LIMIT[0]*20-1
 f.step()
 check(f.reason.contains("风暴"),"timeout")
 print("Freight tests ",count," failures=",fails)
 quit(int(fails>0))
