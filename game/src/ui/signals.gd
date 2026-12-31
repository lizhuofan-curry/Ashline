extends RefCounted
# All geometry is in the common 1440 × 810 canvas. Hit targets deliberately
# extend past the painted edges of the thinner switches.
const GOLD=Color("ffd184")
const COPPER=Color("e9a14e")
const PAPER=Color("f7f2e6")
const DARK=Color("081420")
const SLATE=Color("263e4b")
const DIM=Color("abc0cb")
const MINT=Color("86e4d6")
static func path(g,x,y,points,c,width=2.,scale=1.,fill=false):
 var a=PackedVector2Array()
 for j in range(0,points.size(),2):a.append(Vector2(x+points[j]*scale,y+points[j+1]*scale))
 if fill:g.draw_colored_polygon(a,c)
 else:g.draw_polyline(a,c,width,true)
const Pix=preload("res://src/ui/pixel.gd")
static func ring(g,x,y,r,c,w=2.):
 var u=3 if r>=20 else 2
 var edge=roundi(r/u)
 for row in range(-edge,edge+1):
  var half=roundi(sqrt(maxf(0,edge*edge-row*row)))
  var inside=edge-maxi(1,roundi(w/u))
  var mid=roundi(sqrt(maxf(0,inside*inside-row*row))) if abs(row)<=inside else -1
  var y0=roundi(y+row*u-u*.5)
  var left=roundi(x-half*u-u*.5)
  if mid<0:g.box(left,y0,(half*2+1)*u,u,c)
  else:
   g.box(left,y0,(half-mid)*u,u,c)
   g.box(left+(half+mid+1)*u,y0,(half-mid)*u,u,c)
static func icon(g,x,y,id,c,k=1.):
 Pix.icon(g,x,y,id,c,3 if k>=1.22 else 2)
static func plate(g,x,y,w,h,col,u):
 g.box(x+u*2,y,w-4*u,h,col)
 g.box(x+u,y+u,u,h-2*u,col)
 g.box(x+w-2*u,y+u,u,h-2*u,col)
 g.box(x,y+2*u,u,h-4*u,col)
 g.box(x+w-u,y+2*u,u,h-4*u,col)
static func cut(g,x,y,w,h,col,r=8.,edge=null):
 var u=clampi(roundi(r*.38),2,6)
 x=roundi(x)
 y=roundi(y)
 if edge!=null:
  plate(g,x,y,w,h,edge,u)
  plate(g,x+2,y+2,w-4,h-4,col,u)
 else:plate(g,x,y,w,h,col,u)
static func stud(g,x,y):
 g.box(x-4,y-4,8,9,Color("050d16"))
 g.box(x-3,y-3,6,6,Color("48626e"))
 g.box(x-3,y-3,5,2,Color("97a5a2"))
 g.box(x-1,y-1,4,2,Color("1d3040"))
static func hit(g,x,y,w,h,id):
 var rect=Rect2(x,y,w,h)
 g.hits.append([rect,id,g.panel])
 return not g.mobile and not g.pad_active and not g.nav.keyboard and rect.has_point(g.get_local_mouse_position())
static func key(g,x,y,name):
 var width=maxf(30,g.font.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+14)
 cut(g,x-width*.5,y-13,width,26,Color("101d28"),4,Color("83959c"))
 g.mid(x,y+5,name,15,PAPER)
static func button(g,x,y,w,h,label,id,primary=false,symbol="",size=22,lit=null):
 var over=hit(g,x,y,w,h,id)
 var r=minf(h*.2,12)
 var fill=(Color("ffcb6a") if over else Color("f5ae49")) if primary else (Color("324c5b") if over else Color("1c303e"))
 var edge=(GOLD if over else Color("b07034")) if primary else (GOLD if over else Color("526b78"))
 cut(g,x-2,y-2,w+4,h+7,Color("040c14"),r)
 cut(g,x,y,w,h,fill,r,edge)
 var col=Color("281c1b") if primary else PAPER
 var u=maxi(4,roundi(r*.76))
 g.box(x+u,y+2,w-2*u,3,Color("ffe2a2") if primary else Color("455e6b"))
 g.box(x+u,y+h-6,w-2*u,4,Color("a95c27") if primary else Color("0d1d29"))
 if primary:
  g.box(x+5,y+6,3,h-13,Color("ffc96c"))
  for j in range(3):
   for k in range(3):g.box(x+w-u-21+j*6+k*2,y+h-10-k*3,4,3,Color("975327"))
 if w>=178 and h>=58:
  for a in [x+15,x+w-15]:stud(g,a,y+h*.5)
 var center=x+w*.5-(8 if lit!=null else 0)
 var offset=0
 if symbol:
  icon(g,center-g.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2-9,y+h*.5,symbol,col if primary else GOLD,1.05)
  offset=18
 g.mid(center+offset,y+h*.5+size*.345,label,size,col)
 if lit!=null:
  g.draw_circle(Vector2(x+w-15,y+h*.5),6,DARK)
  g.draw_circle(Vector2(x+w-15,y+h*.5),4,lit)
static func link(g,x,y,w,label,id,symbol):
 var over=hit(g,x,y,w,66,id)
 var ink=GOLD if over else PAPER
 if over:g.line(x+12,y+59,x+w-12,y+59,GOLD,2)
 icon(g,x+25,y+33,symbol,ink,1.12)
 g.text(x+50,y+41,label,22,ink)
