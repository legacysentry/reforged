extends RefCounted

const ON_ME=1
const KILL=8
const GRENADE=16
const GRENADE_KEY=0x10000
const MAX_PER_HALF=4
const SIZE=21
const RADIUS=58.
const HOLD=.7
const FADE=.35
const FADE_IN=.08
const SPEED=70.
const MIN_ANGLE=25.
const MAX_ANGLE=100.
const PREFERRED_ANGLE=50.
const MIN_SPACING=2.3*SIZE
const RANDOM_ANGLES=40
const GRID_STEP=2.5
const GRID_ANGLES=(int((MAX_ANGLE-MIN_ANGLE)/GRID_STEP)+1)*2

class Number:
 var key:int
 var down:bool
 var is_grenade:bool
 var total:int
 var count:int
 var dead:bool
 var angle:float
 var born:float
 var last:float
 var evicted_at=-1.

 func settled(now:float)->bool:
  return evicted_at<0. and now<last+HOLD

 func fade_start()->float:
  return minf(last+HOLD,evicted_at) if evicted_at>=0. else last+HOLD

 func fade_duration()->float:
  return FADE*.5 if evicted_at>=0. and evicted_at<last+HOLD else FADE

var numbers:Array[Number]=[]
var rng=RandomNumberGenerator.new()

func clear():
 numbers.clear()

func expire(now:float):
 for i in range(numbers.size()-1,-1,-1):
  var number=numbers[i]
  if now>=number.fade_start()+number.fade_duration():numbers.remove_at(i)

func hit(flags:int,target:int,amount:int,now:float):
 expire(now)
 var down=bool(flags&ON_ME)
 var grenade=not down and bool(flags&GRENADE)
 var key=target|GRENADE_KEY if grenade else target
 var number:Number
 var settled_count=0
 for existing in numbers:
  if existing.key==key and existing.down==down and not existing.dead:number=existing
  if existing.down==down and existing.settled(now):settled_count+=1

 if not number or not number.settled(now):
  if settled_count>=MAX_PER_HALF:evict_oldest(down,now)
 if not number:
  number=Number.new()
  number.key=key
  number.down=down
  number.is_grenade=grenade
  number.angle=pick_angle(down,now)
  number.born=now
  numbers.append(number)
 elif number.evicted_at>=0.:
  for existing in numbers:
   if existing!=number and existing.evicted_at<0. and distance(number.angle,down,existing)<MIN_SPACING:
    number.angle=pick_angle(down,now)
    break

 number.total+=amount
 if grenade:number.count+=1
 number.evicted_at=-1.
 number.last=now
 number.dead=not down and not grenade and bool(flags&KILL)

func evict_oldest(down:bool,now:float):
 var oldest:Number
 for number in numbers:
  if number.down==down and number.settled(now) and (not oldest or number.last<oldest.last):
   oldest=number
 if oldest:oldest.evicted_at=now

func pick_angle(down:bool,now:float)->float:
 var best_angle=PREFERRED_ANGLE
 for attempt in 2:
  var best_score=-INF
  var fits=false
  for i in RANDOM_ANGLES+GRID_ANGLES:
   var angle:float
   if i<RANDOM_ANGLES:
    angle=rng.randf_range(MIN_ANGLE,MAX_ANGLE)
    if rng.randf()<.5:angle=-angle
   else:
    var grid=i-RANDOM_ANGLES
    angle=MIN_ANGLE+floorf(grid*.5)*GRID_STEP
    if grid%2:angle=-angle
   var nearest=INF
   for number in numbers:
    if number.evicted_at<0.:nearest=minf(nearest,distance(angle,down,number))
   var valid=nearest>=MIN_SPACING
   var score=(1000. if valid else 0.)+minf(nearest,200.)*.15-absf(absf(angle)-PREFERRED_ANGLE)*.35+rng.randf()*8.
   if score>best_score:
    best_score=score
    best_angle=angle
    fits=valid
  if fits:break
  evict_oldest(down,now)
 return best_angle

static func direction(angle:float,down:bool)->Vector2:
 var radians=deg_to_rad(angle)
 return Vector2(sin(radians),cos(radians)*(1. if down else -1.))

static func distance(angle:float,down:bool,number:Number)->float:
 return RADIUS*direction(angle,down).distance_to(direction(number.angle,number.down))

static func place(number:Number,now:float)->Vector3:
 var fade_age=maxf(0.,now-number.fade_start())
 var fade_fraction=minf(1.,fade_age/number.fade_duration())
 var eased=1.-pow(1.-fade_fraction,2.)
 var offset=direction(number.angle,number.down)*(RADIUS+SPEED*fade_age*(.6+.4*eased))
 var alpha=(1.-fade_fraction)*clampf((now-number.born)/FADE_IN,0.,1.)
 return Vector3(offset.x,offset.y,alpha)
