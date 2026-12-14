"""From the project directory: Blender -b --factory-startup -P arena/portal.py"""
from pathlib import Path
exec(Path("forge.py").read_text().split('if "watcher"')[0])
# The plate faces Godot +Z, with the origin at the lower edge of the opening.
w,h=23/40,37.5/40
copper='995229M'; obsidian='282537M'; electrum='f6d388M'; jewel='ffffffE'
def pt(a,d=0,y=0):
 return ((w+d)*sin(a),-y,h+(h+d)*cos(a))
def profile(points,colors):
 n=120
 start=len(verts)
 for i in range(n):
  a=tau*i/n
  for d,y in points: verts.append(pt(a,d,y))
 count=len(points)
 for i in range(n):
  for j in range(count-1):
   k=start+i*count+j
   b2=start+((i+1)%n)*count+j
   face([k,b2,b2+1,k+1],colors[j],1)
profile([(-.027,.001),(-.019,.044),(-.012,.051),(.002,.059),(.012,.062),(.017,.051),(.055,.041),(.063,.047),(.075,.035),(.079,.001),(-.027,.001)],
 [copper,electrum,jewel,gold,copper,obsidian,gold,copper,iron,iron])
# Twisted running filigree. Every knot is riveted to a bronze leaf.
for i in range(32):
 a=tau*i/32
 for s in [-1,1]:
  path=[pt(a+j*tau/256,.036+s*.016*sin(pi*j/8),.053+.005*s*cos(pi*j/8)) for j in range(9)]
  tube(path,[.005]*9,electrum if s==1 else copper,5,0)
 if i%4:
  tube([pt(a,.008,.052),pt(a,.036,.055),pt(a,.064,.035)],[.005,.014,.004],gold,5,.01)
for i in range(8):
 a=tau*i/8
 d=.21 if i%2==0 else .125
 if i==4:d=.068
 tube([pt(a,-.045,.055),pt(a,.012,.073),pt(a,.055,.062),pt(a,d,.018)],[.001,.042,.063,.001],copper,6,.01)
 tube([pt(a,-.026,.061),pt(a,.032,.119),pt(a,d*.78,.042)],[.002,.029,.001],jewel,5,.005)
 for s in [-1,1]:
  tube([pt(a+s*.17,.066,.032),pt(a+s*.064,.09,.04),pt(a+s*.04,.043,.095),pt(a+s*.018,-.033,.072)],[.003,.022,.015,.001],gold,6,.01)
  if i%2==0 and i!=4:
   tube([pt(a+s*.16,.046,.006),pt(a+s*.113,.077,.029),pt(a+s*.055,.125,.024),pt(a+s*.06,.186,.012)],[.004,.016,.018,.001],copper,6,.01)
mesh("Arch")
faces=[];cols=[];verts=[];mats={}
verts.append((0,-.013,h))
for i in range(128):
 verts.append(pt(i*tau/128,-.012,.013))
 face([0,1+(i+1)%128,i+1],'ffffff',1)
mesh("Veil")
save("arena/portal")
