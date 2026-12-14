extends SceneTree
var events=[]
func hit(id,position):events.append([id,position])
func _initialize():
 var fx=preload("res://arena/impacts.gd").new()
 var player=[3,1,80,40,36,0,0,0,0,false,0,1.,0,0]
 var f={"id":1,"team":2,"players":[player],"turrets":[[60,2,0,0,0,0,1,0,0,1,0,3,0,0,14,83,42,38]],"impacts":[]}
 fx.sync(f,.02,self,0)
 assert(events.is_empty())
 f.turrets=[]
 player[12]=1
 player[13]=10
 fx.sync(f,.02,self,0)
 assert(events.size()==1 and events[0][1].is_equal_approx(Vector3(83,38,-42)/40.))
 fx.sync(f,.2,self,0)
 assert(events.size()==1)
 f.impacts=[[80,41,52]]
 fx.sync(f,.04,self,0)
 assert(events.size()==2)
 player[11]=.1
 fx.sync(f,.2,self,0)
 assert(events.size()==2)
 player[11]=1.
 player[1]=2
 fx.sync(f,.2,self,0)
 assert(events.size()==2)
 print("Server impact routing and deduplication OK")
 quit()
