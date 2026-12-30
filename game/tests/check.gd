extends SceneTree
const Sim=preload("res://src/train/sim.gd")
func _init():
 for c in ["AS2-0-0-1up-2u2-39l-3dm-Z","AS2-1-0-18h-2ge-2ul-31y-Z","AS2-2-0-1up-28m-3rp-Z"]:
  var decoded=Sim.decode(c)
  var s=Sim.new(decoded[0],0)
  s.setup(decoded[4],decoded[5])
  var cmds=decoded[2]
  while s.reason=="":
   while cmds.size()>0 and floori(cmds[0]/4.0)==s.t:
    s.command(cmds.pop_front()%4)
   s.step()
  print([s.code(),s.reason,s.t/20.0,s.temp,s.x,s.medal()])
  if s.code()!=c or s.medal()!=3 or s.t!=[1095,1732,1379][s.m]:
   quit(1)
   return
 quit()
