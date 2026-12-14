"""Generate the magical Sentinel first-person model from original Blender geometry.
Run Blender in the project directory with -b --factory-startup -P hero_asset.py.
"""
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
# Aether body, carved fluting, braids and articulated luminous inlays.
along(0,0,[(.155,.082),(.18,.087),(.28,.076),(.31,.075),(.49,.075),(.55,.066),(.73,.056),(.91,.047),(.94,.052)],ink,12,1.08)
along(0,0,[(.162,.078),(.214,.083),(.248,.08),(.289,.068)],wood,16)
along(0,0,[(.304,.073),(.351,.08),(.491,.08),(.515,.073)],azure,10)
for d,w,c in [(.179,.086,gold),(.211,.086,bronze),(.27,.081,gold),(.301,.079,bronze),(.335,.085,gold),(.48,.085,gold),(.51,.081,bronze),(.57,.074,steel),(.725,.067,gold),(.816,.064,azure),(.9,.064,bronze),(.922,.067,gold)]:
 bracelet(0,0,d,w,c)
for i in range(10):
 a=tau*i/10
 def arc(d,radius,t):
  return (radius*cos(t),d,radius*sin(t))
 for d,n,w,col,l in [(.217,10,.083,gold,.045),(.346,11,.081,bronze,.128),(.577,16,.061,steel,.14)]:
  tube([arc(d+l*j/(n-1),w,a+j*.049) for j in range(n)],[.004]*n,col)
 tube([arc(.521,.062,a),arc(.625,.068,a),arc(.78,.059,a),arc(.904,.064,a)],[.011,.013,.008,.003],gold if i%2 else steel)
 tube([arc(.53,.073,a),arc(.66,.069,a),arc(.775,.063,a)],[.003,.005,.002],rune)
 for d,w in [(.195,.082),(.358,.079),(.469,.079),(.915,.059)]:
  rock(*arc(d,w,a),.006,.009,bright,6,.01)
for side in [-1,1]:
 for j in range(4):
  y=.281+.045*j
  tube([(side*.061,y,.043),(side*.082,y+.046,.016),(side*.084,y+.012,-.025)],[.01,.021,.005],steel)
  tube([(side*.067,y,.046),(side*.084,y+.042,.023),(side*.088,y+.025,-.009)],[.003,.005,.003],gold)
 tube([(side*.069,.262,.015),(side*.1,.37,.014),(side*.087,.483,.01),(side*.051,.536,.007)],[.007,.019,.012,.001],bronze)
 tube([(side*.076,.262,.019),(side*.109,.37,.02),(side*.096,.483,.016)],[.003,.006,.003],rune)
# Inlaid diamond on the upper surface
for dx,y,w,h,col in [(0,.255,.035,.057,bronze),(0,.255,.027,.049,ink),(0,.255,.018,.036,rune)]:
 z=.102-w*.5
 tube([(dx,y-h,z),(dx,y,z+.006),(dx,y+h,z)],[.001,w,.001],col,6,.01,.34)
# Hollow halo sight and engraved bezel
cy=.431
cz=.16
for d,R,w,col in [(cy,.084,.013,ink),(cy-.01,.083,.005,gold),(cy+.012,.083,.006,bronze),(cy-.008,.072,.0023,rune)]:
 for j in range(40):
  a=tau*j/40
  rod((R*cos(a),d,cz+R*sin(a)),(R*cos(a+.159),d,cz+R*sin(a+.159)),w,col,1)
for j in range(12):
 a=tau*j/12
 rod((.076*cos(a),cy-.017,cz+.076*sin(a)),(.09*cos(a),cy-.017,cz+.09*sin(a)),.0025,bright,1)
for s in [-1,1]:
 tube([(s*.063,.399,.034),(s*.058,.428,.093),(s*.091,.434,.164),(s*.102,.436,.205)],[.016,.021,.013,.001],gold)
 ring(s*.065,.432,.083,[(0,.013),(.016,.017),(.036,.001)],rune,6)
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
mesh("Sentinel")
save("sentinel")
