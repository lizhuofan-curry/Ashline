extends RefCounted
# Spatialise the existing onboard sounds in the same 1440-unit canvas as the cars.
var sources=[]
var beat=[-1,-1,-1]
var manual=-1
func attach(g):
 var m=g.machinery
 for i in range(12):
  var player=AudioStreamPlayer2D.new()
  player.name="CabinEmitter%d"%i
  player.max_distance=1590
  player.attenuation=1.15
  player.panning_strength=1.35
  player.stream=m.layers[4].stream if i<7 else (m.layers[0].stream if i==7 else m.clips[1])
  player.volume_db=-70
  g.add_child(player)
  sources.append(player)
func x_at(g,car):
 if g.panel=="net_inside":return 720.+(car*g.onboard.SIZE-g.onboard.at)*g.manifest.view.zoom
 var count=g.freight.f.cars.size()+1
 return 720.+(car-.5*(count-1))*minf(339.,1354./count)
func continuous(player,x,vol,dt,pitch):
 player.position=Vector2(x,405)
 player.pitch_scale=pitch
 player.volume_linear=lerpf(player.volume_linear,vol,1.-exp(-dt*15))
 if vol>0 and not player.playing:player.play()
 if vol==0 and player.volume_linear<.001:player.stop()
func sound(g,idx,x,gain,clip,pitch):
 var player=sources[idx]
 player.position=Vector2(x,405)
 player.stream=clip
 player.volume_linear=gain
 player.pitch_scale=pitch
 player.play()
func mix(g,dt,gain):
 if sources.is_empty():return
 if not g.live or gain<=0 or g.panel not in ["net_inside","net_watch"]:
  silence()
  return
 var f=g.freight.f
 var w=g.atlas.n.watch
 var m=g.machinery
 var ambient=gain*g.ambience*.1
 var slow=g.onboard.slow if g.panel=="net_inside" else w.slow
 var pitch=.82 if slow else 1.
 for i in range(7):
  var fire=i<f.damage.state.size() and f.damage.state[i]==2
  continuous(sources[i],x_at(g,i),ambient*.51 if fire else 0.,dt,(.88+.04*i)*pitch)
 continuous(sources[7],x_at(g,f.cars.size()),ambient*.23,dt,(.65+g.s.v*.021)*pitch)
 for i in range(w.team.size()):
  var p=w.team[i]
  var pos=x_at(g,p.pos)
  var task=g.manifest.view.activity(g,p)
  var pace=5 if task=="run" else 9
  var strike=g.s.t/pace
  if beat[i]!=strike:
   beat[i]=strike
   if task in ["run","walk"]:sound(g,8+i,pos,gain*.26,m.clips[1],.6+.035*(strike%2))
   if task in ["fix","sort"]:sound(g,8+i,pos,gain*.31,m.transients["plate"],1.12+.08*(strike%2))
   if task=="fire":sound(g,8+i,pos,gain*.48,m.transients["brake"],1.27)
 if g.panel=="net_inside" and g.onboard.fixing>=0 and g.s.t/8!=manual:
  manual=g.s.t/8
  sound(g,11,720,gain*.32,m.transients["brake" if g.onboard.job_state==2 else "plate"],1.)
func silence():
 for player in sources:
  if player.playing:player.stop()
  player.volume_linear=0.
func release():
 silence()
 for player in sources:player.stream=null
 sources.clear()
