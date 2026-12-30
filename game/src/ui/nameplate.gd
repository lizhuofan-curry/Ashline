extends RefCounted
const S=preload("res://src/ui/signals.gd")
# Hand-lettered engine number plate. Stroke endpoints are on a 25-cell grid.
# Runs also carry the light and chipped metal layers, calculated only once.
const GLYPHS=[
 [
 [1,4,23,4,3],[8,0,8,4,3],[8,5,5,14,3],[5,14,1,21,3],
 [10,10,12,15,2],[22,9,19,14,2],[16,8,16,13,3],[16,13,14,17,3],
 [14,17,10,21,3],[10,21,7,23,2],[16,14,19,19,3],[19,19,24,23,3]
 ],
 [
 [5,1,5,13,3],[1,6,1,12,2],[9,5,8,10,2],[5,13,1,23,3],[5,14,9,19,2],
 [11,2,22,2,3],[12,2,12,10,3],[22,2,22,9,3],[12,9,22,9,3],
 [12,10,10,16,3],[18,10,23,17,3],[14,14,18,17,2],[11,20,19,23,3]
 ],
 [
 [4,1,4,23,3],[0,7,9,7,3],[4,8,0,17,2],[4,9,8,14,2],
 [11,3,22,1,3],[10,8,24,8,3],[16,4,16,7,3],[16,8,11,14,3],[18,8,24,14,3],
 [14,15,14,19,3],[14,19,11,23,3],[21,15,21,23,3]
 ]]
const LETTERS={
 "A":[14,17,17,31,17,17,17],"S":[31,16,16,31,1,1,31],
 "H":[17,17,17,31,17,17,17],"L":[16,16,16,16,16,16,31],
 "I":[31,4,4,4,4,4,31],"N":[17,25,25,21,19,19,17],"E":[31,16,16,30,16,16,31]}
var ink=[]
var menu_font
func build():
 menu_font=load("res://android_only/NotoSansSC-Regular.otf").duplicate()
 menu_font.antialiasing=TextServer.FONT_ANTIALIASING_NONE
 menu_font.oversampling=1.
 menu_font.subpixel_positioning=TextServer.SUBPIXEL_POSITIONING_DISABLED
 for idx in range(3):
  var cells={}
  for s in GLYPHS[idx]:
   var a=Vector2(s[0],s[1])
   var b=Vector2(s[2],s[3])
   var steps=maxi(1,ceili(a.distance_to(b)))
   for n in range(steps+1):
    var p=Vector2i(a.lerp(b,n/float(steps)).round())
    for i in range(s[4]):
     for j in range(s[4]):
      var q=p+Vector2i(i-1,j-1)
      if q.x>=0 and q.x<25:cells[q]=true
  var colors=[Color("fff1c4"),Color("ffe398"),Color("ffbc51"),Color("b96a2f")] if idx==1 else [Color("ffffff"),Color("f3efdc"),Color("c4d1cd"),Color("7892a0")]
  for q in cells:
   var tone=1 if q.y<13 else 2
   if not cells.has(q+Vector2i.UP):tone=0
   elif not cells.has(q+Vector2i.DOWN):tone=3
   elif (q.x*31+q.y*13+idx)%37==0:tone=mini(3,tone+1)
   ink.append([q.x*5+idx*141,q.y*5,colors[tone]])
func logo(g):
 if not menu_font:build()
 var x=73
 var y=89
 var shadow=Color("07121b")
 # Extruded metal lettering against the dawn.
 for dot in ink:g.box(x+dot[0]-4,y+dot[1]-4,15,22,shadow)
 for dot in ink:g.box(x+dot[0]+3,y+dot[1]+8,5,5,Color("71361d") if dot[0]>=141 and dot[0]<282 else Color("3c5868"))
 for dot in ink:g.box(x+dot[0],y+dot[1],5,5,dot[2])
 # Enamel lettering and trusses under the title.
 for i in range(7):
  var letter=LETTERS["ASHLINE"[i]]
  for row in range(7):
   for col in range(5):
    if letter[row] & (16>>col):g.box(x+102+i*30+col*3,245+row*3,3,3,S.GOLD)
 for j in [0,1]:
  var a=x+318*j
  g.box(a,245,88,4,S.GOLD)
  g.box(a,264,88,3,Color("a87543"))
  for b in range(3):
   for p in range(9):g.box(a+3*p+29*b,249+3*abs(4-p),4,4,Color("d39753"))
 # Sparks from the central lettering, quantized to the same grid.
 for i in range(14):
  var step=floori(g.clock_time*7+i*8)%21
  var col=Color(S.GOLD,1.-step/21.)
  g.box(x+146+(i*47)%128+step*2,77-3*step,4,4 if i%3 else 8,col)
func menu_text(g,x,y,label,c):
 var k=2
 g.draw_set_transform(Vector2(roundi(x),roundi(y)),0,Vector2(k,k))
 for i in range(label.length()):
  g.draw_string(menu_font,Vector2(i*20+1,1),label[i],HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("050e17"))
  g.draw_string(menu_font,Vector2(i*20,0),label[i],HORIZONTAL_ALIGNMENT_LEFT,-1,17,c)
 g.draw_set_transform(Vector2.ZERO)
func plate(g,y,item,active):
 var x=70
 var w=386
 var color=S.GOLD if active else Color("acc1ca")
 var rim=Color("bf7437") if active else Color("486171")
 var bg=Color("432f21") if active else Color("122331")
 S.cut(g,x-3,y-36,w+6,76,Color("040d14"),13)
 S.cut(g,x,y-34,w,68,bg,13,rim)
 g.box(x+10,y-31,w-20,3,color if active else Color("354b5c"))
 g.box(x+10,y+27,w-20,3,Color("0a121a"))
 if active:
  g.box(x+7,y-25,w-14,4,Color("654528"))
  for i in range(12):
   g.box(x+11+i*30,y-34,10,2,S.GOLD)
 S.stud(g,x+14,y+1)
 S.stud(g,x+w-14,y+1)
 var tile=Color("ffb749") if active else Color("243d50")
 S.cut(g,x+30,y-24,61,48,tile,7)
 g.box(x+35,y-23,51,3,Color("ffe494") if active else Color("597383"))
 g.box(x+35,y+20,51,3,Color("af5d28") if active else Color("091724"))
 S.icon(g,x+60,y,item[2],Color("32221e") if active else color,1.25)
 menu_text(g,x+118,y+12,item[0],S.GOLD if active else S.PAPER)
 if active:
  for i in range(2):S.icon(g,x+322+i*17,y,"arrow",Color("bd7b39") if i==0 else S.GOLD)
 else:
  for i in range(4):
   g.box(x+319+i*7,y-10,4,20,Color("060f19"))
   g.box(x+319+i*7,y+10,4,2,Color("435462"))
