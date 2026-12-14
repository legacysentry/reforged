# Blender: -b --factory-startup -P forge.py -- watcher
# Shared procedural mesh helpers from forge.py. Local front -Y maps to Godot +Z.
def part(name):
 global verts,faces,cols,mats
 mesh(name)
 verts=[];faces=[];cols=[];mats={}
def polar(a,d,h):
 return (sin(a)*d,-cos(a)*d,h)
def band(h,d,w,c):
 ring(0,0,h,[(-w,d-.02),(-w*.54,d),(w*.54,d),(w,d-.02)],c,32,.004)
def arc(d,y,w,c):
 pts=[(d*sin(i*tau/48),y,d*cos(i*tau/48)) for i in range(49)]
 for i in range(0,48,8):tube(pts[i:i+9],[w]*9,c,8,.01)
def jewel(x,y,h,w):
 ring(x,y,h,[(-w*1.65,.002),(-w*.3,w),(w*.32,w),(w*1.64,.002)],cyan,6,0)
bronze='946039M'
silver='c4cbd7M'
ring(0,0,0,[(-.05,.365),(.03,.41),(.10,.39),(.19,.28),(.36,.234),(.40,.32),(.46,.29),(.50,.21)],dark,24,.02)
for h,d,w,c in [(.05,.41,.026,bronze),(.12,.36,.018,gold),(.37,.32,.034,iron),(.41,.32,.016,cyan),(.46,.31,.033,gold)]:band(h,d,w,c)
for i in range(8):
 a=i*tau/8
 tube([polar(a,d,h) for d,h in [(.397,.02),(.391,.13),(.31,.22),(.276,.34),(.31,.39)]],[.085,.08,.063,.04,.055],iron,8)
 rod(polar(a,.44,.066),polar(a,.32,.34),.023,gold)
 jewel(*polar(a+pi/8,.295,.25),.049)
part('Plinth')
ring(0,0,0,[(-.29,.085),(-.22,.19),(-.09,.252),(.125,.274),(.212,.218),(.265,.085),(.27,.026)],iron,24,.018)
for i in range(12):
 a=i*tau/12
 tube([polar(a,.13,-.25),polar(a,.263,-.095),polar(a,.284,.118),polar(a,.195,.214)],[.034,.042,.034,.012],bronze,6)
for d,y,w,c in [(.254,-.157,.041,bronze),(.224,-.215,.034,gold),(.211,-.246,.011,cyan),(.184,-.247,.026,iron),(.157,-.27,.018,gold)]:arc(d,y,w,c)
for sign in [-1,1]:
 tube([(sign*.04,-.26,.158),(sign*.173,-.235,.19),(sign*.282,-.155,.24),(sign*.36,-.09,.39)],[.036,.068,.052,.002],gold,10)
 tube([(sign*.02,-.26,-.245),(sign*.163,-.244,-.187),(sign*.235,-.19,-.13)],[.01,.047,.013],silver,8)
jewel(0,-.17,.25,.056)
part('Mask')
tube([(0,-.221,0),(0,-.28,0),(0,-.331,0),(0,-.368,0)],[.135,.153,.104,.018],cyan,12,.02)
tube([(0,-.33,-.105),(0,-.37,0),(0,-.33,.105)],[.002,.036,.002],dark,8)
part('Iris')
for s in [-1,1]:
 for j in range(3):
  x=.32+j*.055
  tube([(s*.20,.015,-.20),(s*x,.015,-.13+j*.075),(s*(x+.045),.065,.05+j*.08),(s*(x+.115),.17,.19+j*.085)],[.06,.079,.049,.001],silver if j==1 else gold,8)
  jewel(s*x,-.061,-.106+j*.08,.03)
part('Wings')
arc(.41,.136,.021,gold)
arc(.366,.136,.01,cyan)
for i in range(16):
 a=tau*i/16
 rod((.376*sin(a),.136,.376*cos(a)),(.478*sin(a),.136,.478*cos(a)),.03,bronze,.09)
 if i%2==0:jewel(.414*sin(a),.104,.414*cos(a),.028)
part('Halo')
for i in [-2,-1,0,1,2]:
 x=.126*i
 tube([(x*.8,.04,.19),(x,.086,.34),(x*1.28,.116,.595-abs(i)*.047)],[.045,.067,.002],gold,8)
 jewel(x,.012,.37-abs(i)*.025,.045)
part('Crown')
save("arena/watcher")
