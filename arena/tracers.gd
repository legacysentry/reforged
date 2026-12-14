extends Node3D
## Short-lived lights drawn from visible attack events. The ray only clips the
## artwork to local scenery. Damage and hit markers never originate here.
const MAX_ACTIVE := 56
const MAX_PENDING := 40
const PALETTE := [Color("68edff"),Color("ff6934"),Color("45b6ff")]
const ENHANCED := Color("ff9c27")
const TRAIL := preload("res://arena/tracer.gdshader")
signal wall_contact(point:Vector3,normal:Vector3)
var _pending: Array = []
var _active: Array = []
var _firing := {}
var _mesh := ImmediateMesh.new()
var _mat := ShaderMaterial.new()
var _view := MeshInstance3D.new()
var _rng := RandomNumberGenerator.new()
var _left := false
var _drawing := false

func _ready() -> void:
    _mat.shader=TRAIL
    _view.mesh=_mesh
    _view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _view.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
    add_child(_view)

func clear() -> void:
    _active.clear()
    _pending.clear()
    _firing.clear()
    _mesh.clear_surfaces()
    _left=false

func _first_person(cam:Camera3D,weapon:int,end:Vector3,tint:Color) -> void:
    var zoom := clampf((69.-cam.fov)/22.,0.,1.)
    var x := .083
    if weapon==10:
        _left=not _left
        x=-.128 if _left else .128
    else:
        x*=1.-zoom
    var tip := cam.global_transform*Vector3(x,-.074+.023*zoom,-.425)
    _enqueue(cam.global_position,tip,end,tint,false,weapon==20)

func local_shot(cam:Camera3D,weapon:int,enhanced:bool) -> void:
    if weapon in [0,4,29]:return
    _first_person(cam,weapon,cam.global_position-cam.global_basis.z*150.,ENHANCED if enhanced else PALETTE[0])

func turret_shot(pivot:Vector3,tip:Vector3,end:Vector3,tint:Color) -> void:
    _enqueue(pivot,tip,end,tint,true,true)

func sync(players:Array,self_id:int) -> void:
    var now := Time.get_ticks_msec()
    var next := {}
    for row in players:
        if not row is Array or row.size()<10:continue
        var id := int(row[0])
        var team := int(row[1])
        if id==self_id or id<1 or id>32 or team not in [1,2]:continue
        if row.size()>15 and row[15]:continue
        if not row[9] or (row.size()>11 and row[11]<1.):continue
        if now-_firing.get(id,-1000)<105:
            next[id]=_firing[id]
            continue
        next[id]=now
        var yaw := deg_to_rad(row[5])
        var pitch := deg_to_rad(row[10]) if row.size()>10 else 0.
        var dir := Vector3(cos(yaw)*cos(pitch),-sin(pitch),-sin(yaw)*cos(pitch))
        var shoulder := Vector3(row[2],row[4],-row[3])/40.+Vector3.UP*(.45 if row[6] else .53)
        var tip := shoulder+dir*.92
        # The rig follows interpolated movement, including crouch and recoil.
        var fighters=get_parent().get("fighters")
        if fighters:
            var f=fighters.actors.get(id)
            if f:
                if f.dying or not f.model.visible or f.opacity<1.:continue
                tip=f.rig.global_transform*f.rig.get_bone_global_pose(f.bone.flash).origin
        var boosted:bool= row.size()>14 and bool(row[14])
        _enqueue(shoulder,tip,tip+dir*100.,ENHANCED if boosted else PALETTE[team],false,boosted)
    _firing=next

func _enqueue(start:Vector3,tip:Vector3,end:Vector3,tint:Color,known:bool,flare:bool=false) -> void:
    if _pending.size()>=MAX_PENDING or not start.is_finite() or not tip.is_finite() or not end.is_finite():return
    _pending.append([start,tip,end,tint,known,flare])

func _physics_process(_dt:float) -> void:
    if _pending.is_empty():return
    var world := get_world_3d().direct_space_state
    for request in _pending:
        var start:Vector3=request[0]
        var tip:Vector3=request[1]
        var end:Vector3=request[2]
        var contact:bool=request[4] and start.distance_to(end)<149.9
        if start.distance_squared_to(end)<.04:continue
        var ray := PhysicsRayQueryParameters3D.create(start,end,1)
        var wall := world.intersect_ray(ray)
        var normal := Vector3.ZERO
        if wall:
            end=wall.position
            normal=wall.normal
            contact=true
        # A nearby corner can cross the offset between camera and model.
        ray.to=tip
        if world.intersect_ray(ray) or (tip-start).dot(end-tip)<=0.:continue
        ray.from=tip
        ray.to=end
        wall=world.intersect_ray(ray)
        if wall:
            end=wall.position
            normal=wall.normal
            contact=true
        var d := tip.distance_to(end)
        if d<.08:continue
        var dir := (end-tip)/d
        var sparks: Array[Vector3]=[]
        if contact:
            for i in 6:
                var v := Vector3(_rng.randf_range(-1.,1.),_rng.randf_range(-1.,1.),_rng.randf_range(-1.,1.))
                sparks.append((v-dir*.7)*_rng.randf_range(1.1,2.4))
        if _active.size()>=MAX_ACTIVE:_active.pop_front()
        _active.append({"a":tip,"b":end-dir*.026,"normal":normal,"dir":dir,"tint":request[3],"age":0.,
            "flight":clampf(.029+d*.003,.036,.16),"sparks":sparks,"flare":request[5]})
    _pending.clear()

func _quad(a:Vector3,b:Vector3,side:Vector3,c:Color,kind:float,energy:float) -> void:
    if not _drawing:
        _mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_mat)
        _drawing=true
    _mesh.surface_set_color(c)
    _mesh.surface_set_uv2(Vector2(kind,energy))
    for corner in [0,1,2,2,1,3]:
        _mesh.surface_set_uv(Vector2(corner>>1,corner&1))
        _mesh.surface_add_vertex((a if corner<2 else b)+(side if corner&1 else -side))

func _line(a:Vector3,b:Vector3,cam:Camera3D,tint:Color,kind:float,energy:float,weight:float=1.) -> void:
    var side := (b-a).cross(cam.global_position-a)
    if side.length_squared()<1e-12:return
    var width := clampf(a.distance_to(cam.global_position)*.006,.010,.13)
    if kind==1.:width*=.56
    _quad(a,b,side.normalized()*width*weight,tint,kind,energy)

func _process(dt:float) -> void:
    if _mesh.get_surface_count():_mesh.clear_surfaces()
    var cam := get_viewport().get_camera_3d()
    if not cam or _active.is_empty():return
    _drawing=false
    for i in range(_active.size()-1,-1,-1):
        var s=_active[i]
        var t:float=s.age/s.flight
        var a:Vector3=s.a
        var b:Vector3=s.b
        if s.flare and s.age<.06:
            var size := (.055 if cam.global_position.distance_squared_to(a)<.75 else .26)*(1.-smoothstep(.0,.06,s.age))
            _quad(a-cam.global_basis.y*size,a+cam.global_basis.y*size,cam.global_basis.x*size,s.tint,2.,4.)
        if t<1.6:
            # First frame always gets a luminous streak, even on a slow client.
            var head := minf(1.,.28+t)
            var back := clampf((t-.3)*.74,0.,.96)
            if cam.global_position.distance_squared_to(a)<.75:
                back=pow(back,4.)
            if s.flare and s.tint==ENHANCED:
                var point := a.lerp(b,head)
                var radius := clampf(cam.global_position.distance_to(point)*.013,.025,.21)
                _quad(point-cam.global_basis.y*radius,point+cam.global_basis.y*radius,cam.global_basis.x*radius,s.tint,2.,5.*(1.-smoothstep(.72,1.3,t)))
                _line(a.lerp(b,back),point,cam,Color("ff5217"),1.,1.-smoothstep(.5,1.6,t),4.)
            var power := 4.8 if s.flare else 2.8
            _line(a.lerp(b,back),a.lerp(b,head),cam,s.tint,0.,power*(1.-smoothstep(.7,1.6,t)),2. if s.flare else 1.)
        var after:float=s.age-s.flight*.72
        if after>=0 and s.normal!=Vector3.ZERO:
            wall_contact.emit(b+s.dir*.026,s.normal)
            s.normal=Vector3.ZERO
        if after>=0 and after<.134 and not s.sparks.is_empty():
            var gain := 1.-after/.134
            var radius := .08+after*1.6
            _quad(b-cam.global_basis.y*radius,b+cam.global_basis.y*radius,cam.global_basis.x*radius,s.tint,2.,gain*gain*3.)
            for v in s.sparks:
                var particle:Vector3=b+v*after+Vector3.DOWN*4.*after*after
                _line(particle-v*.031,particle,cam,s.tint,1.,gain*3.)
        s.age+=dt
        if s.age>s.flight*1.6 and (s.sparks.is_empty() or s.age>s.flight*.72+.134):_active.remove_at(i)
    if _drawing:_mesh.surface_end()
