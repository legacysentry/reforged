"""Generate the shared Veil crystal ornament for two first-person relics."""
from pathlib import Path
exec(Path("hero_asset.py").read_text().split("# Aether body")[0])
along(0,0,[(-.02,.049),(0,.068),(.038,.07),(.071,.061),(.249,.052),(.282,.077),(.302,.074),(.33,.041),(.345,.023)],ink,24)
for d,w,c in [(.008,.075,bronze),(.035,.075,gold),(.068,.066,azure),(.237,.059,gold),(.266,.07,bronze),(.293,.079,gold)]:
 bracelet(0,0,d,w,c)
for i in range(12):
 a=tau*i/12
 def pt(d,w,t=0):return (w*cos(a+t),d,w*sin(a+t))
 tube([pt(.042,.069),pt(.084,.078,.073),pt(.175,.07,.29),pt(.241,.052,.48)],[.01,.021,.014,.001],steel if i%2 else azure,8)
 tube([pt(.062,.076),pt(.089,.096,.073),pt(.17,.082,.29),pt(.222,.065,.431)],[.001,.005,.003,.001],gold if i%2 else rune,8)
 tube([pt(.251,.058),pt(.295,.083),pt(.339,.065),pt(.38,.022)],[.004,.012,.008,.001],bronze,8)
 rock(*pt(.287,.083),.006,.011,rune,6,.01)
mesh("Veil")
save("arena/arsenal/veil")
