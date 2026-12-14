extends Node3D
## Visual replicas only. The server supplies the actors, facing and attack events.
const MODELS := {1: preload("res://arena/ranger_red.glb"), 2: preload("res://arena/ranger_blue.glb")}
const COLORS := {1: Color("ff322b"), 2: Color("28adff")}
const WEAR := preload("res://wear.png")
const ARMOR := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 heraldry : source_color;
uniform int surface;
instance uniform bool cloaked = false;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
void vertex() { local=VERTEX; }
void fragment() {
    vec3 n=FRONT_FACING ? NORMAL : -NORMAL;
    vec3 grain=texture(wear,local.xy*1.35+local.z*vec2(.73,.38)).rgb;
    float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
    vec3 base=COLOR.rgb;
    if(surface==1) {
        float brass=smoothstep(.22,.45,base.r-base.b);
        base=mix(base*.69+heraldry*.19,base,brass);
        METALLIC=.64;
        ROUGHNESS=.23+.30*grain.b;
    } else {
        ROUGHNESS=.8;
        if(surface==2) base=heraldry;
    }
    NORMAL=normalize(n+(grain-.5)*.24);
    ALBEDO=base*(.67+grain.b*.81);
    EMISSION=base*.105+heraldry*rim*.22;
    if(surface==2) EMISSION+=heraldry*.4;
    if(surface==3) EMISSION=heraldry*4.2;
    if(surface==4) EMISSION=vec3(7.,4.7,1.3);
    if(cloaked) EMISSION=vec3(0.);
}
"""

class Fighter:
    var model: Node3D
    var rig: Skeleton3D
    var team: int
    var target: Vector3
    var yaw: float
    var duck := 0.0
    var stance := 0.0
    var stride := 0.0
    var gait := 0.0
    var age := 0.0
    var dying := false
    var attack := false
    var shot := 1.
    var inclination := 0.
    var pitch := 0.
    var direction := Vector3.BACK
    var bone := {}
    var legs := []
    var jumping := 0.
    var opacity := 1.
    var meshes: Array[MeshInstance3D] = []

    func visibility(next:float) -> void:
        if opacity==next:return
        opacity=next
        for mesh in meshes:
            mesh.visible=next>0.
            mesh.transparency=1.-next
            mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if next>=1. else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            mesh.set_instance_shader_parameter("cloaked",next<1.)

    func part(name:String, angle:float, roll:=0.0) -> void:
        rig.set_bone_pose_rotation(bone[name], Quaternion(Vector3.BACK,roll)*Quaternion(Vector3.RIGHT,angle))

    # Position each foot on its own step arc. The two 40 cm leg bones solve
    # the knee angle from the ankle target even during crouched strafing.
    func leg(side: int, joints: Array, height: float) -> void:
        var wave:=float(side)*sin(stride)
        var up:=maxf(0.,cos(stride)*side)
        var reach:=gait*(1.-.48*stance)
        var lift:=(.15*up+.1*up*up)*reach+jumping*(.115+side*.08)
        var ankle:=direction*(wave*.34*reach)
        ankle.z+=side*(.08+.045*stance)*(1.-gait)
        ankle.x+=side*(.048+.073*stance)
        var drop:=maxf(.065,height-.09-lift)
        var dist:=sqrt(ankle.length_squared()+drop*drop)
        var bend:=acos(clampf(dist/.8,.01,1.))
        var lateral:=atan2(ankle.x,drop)
        var swing:=-atan2(ankle.z,sqrt(drop*drop+ankle.x*ankle.x))
        var hip:=Quaternion(Vector3.BACK,lateral)*Quaternion(Vector3.RIGHT,swing-bend)
        var knee:=Quaternion(Vector3.RIGHT,bend*2.)
        var foot:=Quaternion(Vector3.RIGHT,.32*up*reach+.24*jumping)
        rig.set_bone_pose_rotation(joints[0],hip)
        rig.set_bone_pose_rotation(joints[1],knee)
        rig.set_bone_pose_rotation(joints[2],(hip*knee).inverse()*foot)

    func pose(dt: float) -> void:
        age+=dt
        if dying:
            var fall:=smoothstep(.0,.68,age)
            var drop:=smoothstep(.0,.38,age)
            rig.set_bone_pose_scale(bone.flash,Vector3.ONE*.001)
            rig.set_bone_pose_position(bone.hips,Vector3(0,lerpf(.86-.39*stance,.2,fall),-.29*fall))
            part("hips",-fall*1.5,.15*fall)
            part("spine",-.3*drop+.24*fall)
            part("helm",.31*fall)
            part("aim",.45*fall,.64*fall)
            for chain in legs:
                rig.set_bone_pose_rotation(chain[0],Quaternion(Vector3.RIGHT,-.34*fall))
                rig.set_bone_pose_rotation(chain[1],Quaternion(Vector3.RIGHT,.65*fall))
            model.position.y-=maxf(0.,age-.79)*dt*7.
            return
        var alpha:=1.-exp(-dt*42.)
        var velocity:=(target-model.position)*alpha/maxf(dt,.001)
        model.position=model.position.lerp(target,alpha)
        model.rotation.y=lerp_angle(model.rotation.y,yaw,alpha)
        var vertical:=velocity.y
        velocity.y=0.
        var speed:=velocity.length()
        var blend:=1.-exp(-dt*16.)
        if speed>.05:
            direction=direction.lerp(model.basis.inverse()*velocity.normalized(),blend)
        gait=lerpf(gait,minf(1.,speed*.6),blend)
        jumping=lerpf(jumping,clampf((absf(vertical)-1.5)*.48,0.,1.),blend)
        stance=lerpf(stance,duck,1.-exp(-dt*22.))
        pitch=lerpf(pitch,inclination,alpha)
        stride=fmod(stride+minf(speed*.59,2.7)*TAU*dt,TAU)
        shot+=dt
        if attack and shot>=.105:shot=0.
        var kick:=(1.-smoothstep(.0,.104,shot))
        var bob:=.031*gait*absf(cos(stride))+.004*sin(age*3.)
        var height:=.869-.395*stance-.116*gait+bob
        rig.set_bone_pose_position(bone.hips,Vector3(.021*gait*sin(stride),height,-.099*stance))
        leg(-1,legs[0],height)
        leg(1,legs[1],height)
        var lean:=.075+.16*gait+.36*stance+pitch*.28-.07*kick
        var sway:=.046*gait*cos(stride)
        part("spine",lean,sway)
        part("veil",gait*.55+.21*stance)
        part("helm",pitch*.72-lean*.74,-sway*.8)
        part("aim",pitch-lean+.038*gait*sin(stride)-.078*kick,-sway*.72)
        part("upper1",-.068*kick)
        part("upper-1",-.085*kick)
        part("lower1",-.02*kick)
        part("lower-1",-.028*kick)
        rig.set_bone_pose_position(bone.sentinel,Vector3(-.10,.024,.18-.031*kick))
        rig.set_bone_pose_scale(bone.flash,Vector3.ONE*(maxf(.001,1.-smoothstep(.02,.076,shot)) if opacity==1. else .001))

var actors := {}
var _materials := {}
var _shader := Shader.new()

func _init() -> void:
    _shader.code = ARMOR

func _spawn(team: int) -> Fighter:
    var f := Fighter.new()
    f.team = team
    f.model = MODELS[team].instantiate()
    add_child(f.model)
    f.rig = f.model.find_children("*", "Skeleton3D")[0]
    for i in f.rig.get_bone_count():
        f.bone[f.rig.get_bone_name(i)] = i
    for side in ["-1","1"]:
        f.legs.append([f.bone["thigh"+side],f.bone["shin"+side],f.bone["foot"+side]])
    for part in f.model.find_children("*", "MeshInstance3D"):
        f.meshes.append(part)
        for i in part.mesh.get_surface_count():
            var surface: String = part.mesh.surface_get_material(i).resource_name
            var key := str(team) + surface
            if not _materials.has(key):
                var mat := ShaderMaterial.new()
                mat.shader = _shader
                mat.set_shader_parameter("wear", WEAR)
                mat.set_shader_parameter("heraldry", COLORS[team])
                mat.set_shader_parameter("surface", {"M":1,"T":2,"E":3,"F":4}.get(surface.right(1),0))
                _materials[key] = mat
            part.set_surface_override_material(i, _materials[key])
    return f

func sync(players: Array, self_id: int, _my_team: int, _delta: float) -> void:
    var seen := {}
    for row in players:
        if not row is Array or row.size() < 7:
            continue
        var id := int(row[0])
        var team := int(row[1])
        if id == self_id or id < 1 or id > 32 or not MODELS.has(team):
            continue
        seen[id] = true
        var f: Fighter = actors.get(id)
        if f == null or f.team != team:
            if f != null:
                f.model.queue_free()
            f = _spawn(team)
            actors[id] = f
        if f.dying:
            continue
        f.visibility(clampf(row[11],0.,1.) if row.size()>11 else 1.)
        var firing: bool = row.size() > 9 and bool(row[9])
        if firing and not f.attack and f.shot>.064:f.shot=0.
        f.attack=firing
        f.inclination=deg_to_rad(clampf(row[10],-64.,64.)) if row.size()>10 else 0.
        f.duck = 1.0 if row[6] else 0.0
        f.target = Vector3(row[2], row[4] - (18 if f.duck else 36), -row[3]) / 40.0
        # Both GLBs face +Z in their rest pose.
        f.yaw = PI * 0.5 + deg_to_rad(row[5])
        if not f.model.visible or f.age == 0.0 or f.target.distance_to(f.model.position) > 3.5:
            f.model.position = f.target
            f.model.rotation.y = f.yaw
            f.stance = f.duck
            f.pitch=f.inclination
            f.model.show()
            f.pose(0.0)
    # Leaving the server's visible set does not mean death. Keep the rig for reuse.
    for id in actors:
        var f: Fighter = actors[id]
        if not seen.has(id) and not f.dying:
            f.model.hide()

func die(id: int) -> void:
    var f: Fighter = actors.get(id)
    if f != null and f.model.visible and not f.dying:
        f.dying = true
        f.age = 0.0

func _process(delta: float) -> void:
    for id in actors.keys():
        var f: Fighter = actors[id]
        if f.model.visible:
            f.pose(delta)
        if f.dying and f.age > 1.24:
            f.model.queue_free()
            actors.erase(id)

func clear() -> void:
    for f in actors.values():
        f.model.queue_free()
    actors.clear()
