extends RefCounted
## Combine the server's damage particles, flinch animation and death notice.
## A tracer alone can be a miss, even if its endpoint is close to a character.
var previous={}
var shown={}
var recent=[]
var elapsed=0.

func clear():
 previous.clear()
 shown.clear()
 recent.clear()
 elapsed=0.

func point(row,offset=0):
 return Vector3(row[offset],row[offset+2],-row[offset+1])/40.

func sync(frame,dt,fighters,death_id):
 elapsed+=dt
 while recent and recent.front()[0]<elapsed-.12:recent.pop_front()
 for t in frame.get("turrets",[]):
  if t.size()>=18:recent.append([elapsed,point(t,15)])
 var now={}
 var contacts={}
 for r in frame.players:
  var id=int(r[0])
  if id==int(frame.id) or r[1]==frame.team or (r.size()>11 and r[11]<1.):continue
  var center=point(r,2)
  var duck=bool(r[6])
  var anim=int(r[12]) if r.size()>=14 else 0
  var stamp=r[13] if anim else 0
  now[id]=[center,duck,anim,stamp]
  var last=previous.get(id,[])
  if anim and (not last or last[2]!=anim or last[3]!=stamp):
   var height=(.41 if anim==2 else .12)*(.6 if duck else 1.)
   contacts[id]=center+Vector3.UP*height
 if death_id and previous.has(death_id):
  contacts[death_id]=previous[death_id][0]+Vector3.UP*.19
 # A confirmed reaction may arrive a few snapshots after the sentry trail.
 for id in contacts:
  var center=now.get(id,previous.get(id))[0]
  for i in range(recent.size()-1,-1,-1):
   if recent[i][1].distance_squared_to(center)<.6:
    contacts[id]=recent[i][1]
    break
 for hit in frame.get("impacts",[]):
  var p=point(hit)
  var best=.58*.58
  var target=0
  for id in now:
   var delta=p-now[id][0]
   var h=.35 if now[id][1] else .68
   delta.y-=clampf(delta.y,-h,h)
   if delta.length_squared()<best:
    best=delta.length_squared()
    target=id
  if target:contacts[target]=p
 for id in contacts:
  if elapsed-shown.get(id,-1.)<.065:continue
  fighters.hit(id,contacts[id])
  shown[id]=elapsed
 previous=now
