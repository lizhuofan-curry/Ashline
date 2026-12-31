extends RefCounted
# Original procedural sound effects only. Continuous channels have separate
# gain and pitch controls, so the cab mix follows throttle, weather and brakes.
var layers=[]
var impact
var noise=RandomNumberGenerator.new()
var clips=[]
const RATE=22050
const NAMES=["牵引电机","风声","制动摩擦","水泵","火焰"]
func attach(parent):
 noise.seed=57007
 for i in range(9):
  var wav=AudioStreamWAV.new()
  wav.format=AudioStreamWAV.FORMAT_16_BITS
  wav.mix_rate=RATE
  var length=[1.0,2.0,1.0,1.0,1.5,1.5,.25,.36,.48][i]
  var frames=roundi(length*RATE)
  var data=PackedByteArray()
  data.resize(2*frames)
  var low=0.0
  var mid=0.0
  var last=0.0
  var pop=0.0
  for k in range(frames):
   var t=float(k)/RATE
   var w=TAU*t
   var n=noise.randf_range(-1,1)
   low+=.025*(n-low)
   mid+=.33*(n-mid)
   var sample=0.0
   match i:
    0:sample=.39*sin(54*w)+.24*sin(108*w)+.12*sin(324*w+sin(3*w))+.18*low
    1:sample=(3.4*low+.21*mid)*(.7+.18*sin(w*.5)+.08*sin(w*3))
    2:sample=.22*(n-last)+.18*sin(1214*w+3*sin(7*w))+.22*sin(837*w+4*sin(5*w))+.25*mid
    3:sample=.26*sin(86*w)+.2*sin(258*w)+.46*mid*(.65+.3*sin(w*19))
    4:
     if n>.996:pop=.75
     pop*=.961
     sample=low*2.4+n*pop+.14*mid
    5:
     var delay=fmod(t,.187)
     sample=exp(-2.6*t)*(low*4.5+.36*sin(38*w)+exp(-24*delay)*(.7*n+.42*sin(245*w)))
    6:sample=exp(-20*t)*(.6*mid+.39*sin(w*218)+.24*sin(w*527))
    7:sample=exp(-13*t)*(.7*mid+.54*sin(w*(151-258*t))+.24*n)
    8:sample=exp(-9*t)*(.69*mid+.38*sin(w*83)+.18*sin(w*1097))
   last=n
   var fade=clampf(minf(t,length-t)*160,0,1) if i!=0 else 1.0
   data.encode_s16(k*2,int(clampf(sample*fade,-1,1)*22000))
  wav.data=data
  if i<5:
   wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
   wav.loop_end=frames
   var player=AudioStreamPlayer.new()
   player.name="Layer"+str(i)
   player.stream=wav
   player.volume_db=-60
   parent.add_child(player)
   layers.append(player)
  else:clips.append(wav)
 impact=AudioStreamPlayer.new()
 parent.add_child(impact)
 attach_bank(parent)
func fx(index,gain):
 if clips.is_empty() or gain<=0:return
 impact.stream=clips[index]
 impact.volume_db=linear_to_db(gain)-3
 impact.play()
func mix(s,ride,gain,ambience,delta,freight=null,inside=false):
 if layers.is_empty():return
 var drive=s.on_grid() and s.drive and not (s.incident and s.incident.traction_cut(s,s.mass()))
 var wind=clampf((s.v+s.wind)/40.0,.22,1)
 var fire=s.incident!=null and s.incident.burning
 var pump=clampf(ride.rpm/4.,0.,1.)
 var levels=[.31 if drive else .04,ambience*wind*.54,ride.braking*.46,.23*pump,.5 if fire else .16*ride.embers]
 if freight!=null:
  levels[0]=.04+.31*clampf(freight.force/maxf(1,freight.mass)*1.5,0,1)
  levels[2]=minf(.49,ride.braking*.47)*minf(s.v/4,1.0)
  levels[3]=0
  levels[4]=.42 if 2 in freight.damage.state else 0
 if inside:
  levels[0]*=.25
  levels[1]*=.28
  levels[2]*=.48
  levels[4]=0.
 var pitch=[.73+s.v*.033,.72+.52*wind,.8+s.v*.014,.68+.4*pump,1.0]
 for i in range(5):
  var p=layers[i]
  var target=gain*levels[i]
  p.pitch_scale=pitch[i]
  if target>0 and not p.playing:p.play()
  p.volume_linear=lerpf(p.volume_linear,target,1.0-exp(-delta*17))
  if target==0 and p.volume_linear<.001:p.stop()
func silence():
 for p in voices:p.stop()
 for p in layers:
  p.stop()
  p.volume_db=-60
 if impact:impact.stop()
func release():
 silence()
 for p in layers:p.stream=null
 if impact:impact.stream=null
 for p in voices:p.stream=null
 voices.clear()
 transients.clear()
 layers.clear()
 clips.clear()

# Independently triggered mechanical transients. Voices may overlap the motor
# and each other, without stealing the decay of a shell hit for a gear click.
var transients={}
var voices=[]
var cursor=0
func attach_bank(parent):
 for key in ["lever","brake","shot","plate","break","load","guard","arc","joint","thunder"]:
  var duration={"lever":.17,"brake":.53,"shot":.58,"plate":.42,"break":.9,"load":.24,"guard":.31,"arc":.48,"joint":.45,"thunder":1.82}[key]
  var size=roundi(duration*RATE)
  var data=PackedByteArray()
  data.resize(size*2)
  var bass=0.0
  var air=0.0
  for i in range(size):
   var t=float(i)/RATE
   var w=t*TAU
   var n=noise.randf_range(-1,1)
   bass+=.033*(n-bass)
   air+=.42*(n-air)
   var attack=exp(-75*t)
   var latch=exp(-60*absf(t-.062))
   var v=0.0
   match key:
    "lever":v=(.5*air+.49*sin(w*328))*attack+(.72*sin(w*158)+air)*latch
    "brake":v=(.9*sin(w*145)+air)*exp(-43*t)+(.57*(n-air)+.34*air)*exp(-6*t)*minf(1,t*22)
    "shot":v=.64*sin(w*51+6*(1-exp(-62*t)))*exp(-10*t)+2.4*bass*exp(-7*t)+.75*n*exp(-38*t)
    "plate":v=(.38*sin(w*346)+.24*sin(w*991)+.19*sin(w*1531))*exp(-13*t)+n*exp(-57*t)
    "break":v=(.39*sin(w*48)+3*bass)*exp(-4*t)+.7*air*exp(-8*t)+n*exp(-38*fmod(t,.097))*exp(-5*t)
    "load":v=(.73*air+.4*sin(w*710))*latch+(.86*air+.43*sin(w*197))*exp(-46*absf(t-.137))
    "guard":v=(air+.4*sin(w*458)+.3*sin(w*1049))*exp(-14*t)
    "joint":v=(.56*sin(w*102)+.35*sin(w*481)+.22*sin(w*1293))*exp(-18*t)+air*attack+.35*sin(w*77)*latch
    "thunder":
     var rumble=4.*bass+.23*sin(w*(39.-t*5.)+bass)
     v=rumble*(.83+.16*sin(w*3.))*minf(1.,t*9.)*exp(-1.95*t)+air*.3*exp(-10*t)
    "arc":v=(.45*(n-air)+.36*sin(w*92+1.7*sin(w*65)))*exp(-5*t)*(.78+.22*sin(w*33))
   var env=clampf(minf(t,duration-t)*600,0,1)
   data.encode_s16(i*2,roundi(20900*env*tanh(v)))
  var clip=AudioStreamWAV.new()
  clip.format=AudioStreamWAV.FORMAT_16_BITS
  clip.mix_rate=RATE
  clip.data=data
  transients[key]=clip
 for i in range(8):
  var p=AudioStreamPlayer.new()
  parent.add_child(p)
  voices.append(p)
func cue(key,gain,pitch=1.0):
 if gain<=0 or voices.is_empty():return
 var p=voices[cursor]
 cursor=(cursor+1)%voices.size()
 p.stream=transients[key]
 p.pitch_scale=pitch
 p.volume_linear=gain*.68
 p.play()
