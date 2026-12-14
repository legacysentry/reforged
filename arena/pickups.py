"""Run Blender -b --factory-startup -P arena/pickups.py in the project root."""
from pathlib import Path
# Only the shared modelling primitives; no world generation.
exec(Path("forge.py").read_text().split('if "watcher"')[0])
fine=True
steel="8ba5c1M"; brass="ac642aM"; bonewhite="ffe5ac"; leather="50232b"
def emit(name):
 global faces,cols,verts,mats
 mesh(name)
 faces=[];cols=[];verts=[];mats={}
def trim(h,w,c=gold,t=.013):
 ring(0,0,h,[(-t,w-.012),(-t*.65,w),(t*.65,w),(t,w-.012)],c,24,0)
def polar(i,n,d,h):
 return (sin(i*tau/n)*d,-cos(i*tau/n)*d,h)
def gem(x,y,z,w,c):
 ring(x,y,z,[(-1.5*w,.001),(-.28*w,w),(.25*w,w),(1.6*w,.001)],c,6,.01)
def strand(coords,w,c):
 tube(coords,[w]*len(coords),c,6,.006)
def cross(y,z,w,c):
 for x,h in [(0,w),(w,0)]:
  rod((-x,y,z-h),(x,y,z+h),w*.26,c,1,8)
# Ruby healing phial, crowned stopper, enamel cross.
ring(0,0,0,[(0,.11),(.07,.175),(.19,.178),(.235,.15),(.28,.071),(.36,.064)],"bd122fE",24,.005)
for h,w in [(.02,.15),(.071,.181),(.25,.136),(.286,.09),(.337,.091)]:trim(h,w)
for i in range(6):
 strand([polar(i+.5,6,d,h) for d,h in [(.152,.028),(.184,.088),(.186,.187),(.16,.23),(.071,.293)]],.013,brass)
for s in [-1,1]:
 cross(s*.182,.156,.085,gold);cross(s*.204,.156,.078,"fffde0E")
ring(0,0,.346,[(0,.072),(.043,.08),(.055,.058)],leather,12)
gem(0,0,.404,.038,"ff4158E")
emit("Remedy")
# Energy cell with a suspended azure shard.
ring(0,0,0,[(0,.116),(.056,.16),(.12,.115)],iron,10)
trim(.035,.163);trim(.108,.13,steel)
gem(0,0,.244,.124,cyan)
for i in range(6):
 tube([polar(i,6,d,h) for d,h in [(.13,.04),(.159,.154),(.126,.265),(.1,.392)]],[.029,.041,.018,.002],gold,6)
emit("Cell")
# Empty enchanted cuirass.
ring(0,0,0,[(0,.151),(.082,.154),(.213,.231),(.312,.219),(.337,.092)],steel,16,.005,.65)
for h in [.036,.08,.113]:
 ring(0,0,h,[(0,.15+h*.52),(.028,.138+h*.52)],leather if h==.08 else brass,16,.01,.68)
for s in [-1,1]:
 ring(s*.207,0,.241,[(0,.108),(.054,.113),(.092,.077),(.102,.039)],iron,12,.006,.88)
 for z in [.248,.304]:ring(s*.207,0,z,[(0,.113),(.021,.11)],gold,12,.006,.88)
 for side in [-1,1]:
  for j in range(3):
   strand([(0,side*.145,.111+.043*j),(s*.122,side*.137,.176+.042*j),(s*.173,side*.075,.209+.046*j)],.012,gold)
 gem(0,s*.16,.209,.052,"4f9bffE")
trim(.345,.117)
emit("Mantle")
# Volatile fruit in a ribbed obsidian shell.
ring(0,0,0,[(0,.078),(.062,.134),(.172,.143),(.227,.103),(.245,.062)],"ff8817E",16)
for i in range(9):
 tube([polar(i,9,d,h) for d,h in [(.081,.012),(.136,.072),(.148,.149),(.127,.2),(.045,.253)]],[.022,.042,.044,.035,.01],iron,8)
trim(.042,.122,brass);trim(.232,.111,brass)
for i in range(4):tube([(0,0,.228),polar(i,4,.059,.279),polar(i,4,.067,.37)],[.039,.032,.001],gold,6)
gem(0,0,.307,.041,"ff6117E")
emit("Ember")
# Double-sided reliquaries, a different rune for every power.
def rune(path,w=.016):
 for side in [-1,1]:
  for a,bp in zip(path,path[1:]):
   rod((a[0],side*.064,a[1]+.259),(bp[0],side*.064,bp[1]+.259),w*1.6,gold,1)
   rod((a[0],side*.096,a[1]+.259),(bp[0],side*.096,bp[1]+.259),w,glow,1)
for k,(name,glow) in enumerate(zip(["Pierce","Vampire","Haste","Renewal","Veil"],["ff3121E","c43effE","24beffE","30ff6bE","c3deffE"])):
 tube([(0,-.045,.259),(0,-.036,.259),(0,.036,.259),(0,.045,.259)],[.166,.187,.187,.166],dark,24,.01)
 for d,y,w,c in [(.173,-.045,.012,glow),(.173,.045,.012,glow),(.208,0,.022,gold)]:
  for i in range(4):
   strand([(d*sin(a*pi/16),y,.259+d*cos(a*pi/16)) for a in range(i*8,(i+1)*8+1)],w,c)
 for j in range(8):
  a=tau*j/8
  x,h=sin(a),cos(a)
  rod((.166*x,0,.259+.166*h),(.266*x,0,.259+.266*h),.039,brass,.05)
  gem(.21*x,0,.259+.21*h,.031,glow)
 if k==0:
  rune([(-.093,-.035),(0,.115),(.093,-.035)])
  rune([(-.07,-.108),(0,-.012),(.07,-.108)])
 if k==1:
  rune([(0,.121),(-.079,-.027),(-.054,-.082),(0,-.106),(.054,-.082),(.079,-.027),(0,.121)])
  gem(0,0,.223,.053,glow)
 if k==2:rune([(.077,.109),(-.067,.006),(.071,.006),(-.067,-.12)],.022)
 if k==3:
  for s in [-1,1]:cross(s*.079,.26,.108,glow)
 if k==4:
  for s in [-1,1]:
   rune([(-.126,0),(-.046,.058*s),(.046,.058*s),(.126,0)],.011)
   gem(0,s*.088,.259,.025,glow)
 emit(name)
# Rare phoenix heart and the bounty chalice.
ring(0,0,0,[(0,.182),(.062,.212),(.1,.128),(.154,.101)],iron,16)
trim(.043,.217);trim(.111,.145)
gem(0,0,.293,.128,"ff890aE")
for s in [-1,1]:
 for j in range(5):
  tube([(s*.083,0,.094),(s*(.169+j*.021),0,.153+j*.031),(s*(.321-.014*j),.052,.237+.057*j)],[.037,.04,.001],gold if j%2 else "ff9513E",7)
emit("Phoenix")
ring(0,0,0,[(0,.16),(.053,.151),(.126,.059),(.18,.062),(.24,.175),(.326,.186)],gold,24)
trim(.027,.181,brass);trim(.288,.194,iron);trim(.337,.203)
for i in range(8):
 tube([polar(i,8,d,h) for d,h in [(.16,.25),(.2,.339),(.22,.456)]],[.036,.046,.001],gold,8)
 gem(*polar(i,8,.219,.324),.027,"f82536E")
gem(0,0,.388,.092,"ffdd4eE")
emit("Bounty")
save("arena/pickups")
