"""Shared Blender geometry and glove poses for the client."""
from pathlib import Path
import math
exec(Path("forge.py").read_text())
fine=True
steel="44526cM"
bright="bbc3bcM"
ink="232238M"
azure="1c737dM"
leather="512f39"
wood="782d36"
rune="5dfbffE"
gold="e4ac52M"
bronze="936540M"
def along(x,z,rows,color,n=16,fl=1):
 tube([(x,d,z) for d,w in rows],[w for d,w in rows],color,n,.012,fl,math.pi/n)
def bracelet(x,z,d,radius,color):
 along(x,z,[(d-.012,radius-.006),(d-.008,radius),(d+.008,radius),(d+.012,radius-.006)],color)
# Aether body boundary for the asset generators.
# Leather-gloved hands and gilded forearm armour
for side in [-1,1]:
 start=V((side*.43,.065,-.318))
 wrist=V((-.133,.594,-.099) if side<0 else (.067,.278,-.149))
 palm=V((-.069,.625,-.059) if side<0 else (.029,.332,-.097))
 tube([start,start.lerp(wrist,.45),wrist,palm],[.113,.1,.064,.061],leather,15,.07)
 for idx in range(5):
  k=.13+idx*.132
  w=.122-.007*idx
  tube([start.lerp(wrist,k),start.lerp(wrist,k+.04),start.lerp(wrist,k+.151)],[w*.97,w,w*.89],steel if idx%2 else ink,14)
  rod(start.lerp(wrist,k+.026),start.lerp(wrist,k+.051),w*1.018,gold,.985,14)
 for t in [.81,.895,.947]:
  rod(start.lerp(wrist,t),start.lerp(wrist,t+.042),.08,gold if t!=.895 else azure,.97,14)
 tube([wrist,palm,palm+V((.022,.025,.014))],[.067,.07,.054],leather,14)
 if side<0:
  for j in range(4):
   y=.564+j*.03
   tube([(-.094,y,-.089),(-.052,y,-.099),(.028,y,-.082),(.062,y,-.048)],[.016,.017,.016,.012],leather)
   rod((-.084,y,-.087),(-.058,y,-.092),.017,steel,.96)
  tube([(-.106,.565,-.074),(-.086,.558,-.018),(-.067,.584,.016),(-.048,.593,.043)],[.026,.026,.023,.013],leather)
  rod((-.082,.558,-.015),(-.071,.573,.005),.025,bronze,.96)
 else:
  for j in range(4):
   z=-.084-j*.024
   tube([(.053,.302,z),(.041,.359,z),(-.017,.362,z),(-.038,.329,z)],[.016,.017,.016,.013],leather)
  tube([(.047,.285,-.13),(.057,.289,-.046),(.065,.359,-.02)],[.024,.027,.014],leather)
# mesh("Sentinel")
