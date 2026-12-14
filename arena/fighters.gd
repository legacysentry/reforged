extends Node3D
## Visual replicas only. The server supplies the actors, facing and attack events.
const MODELS := {1: preload("res://arena/ranger_red.glb"), 2: preload("res://arena/ranger_blue.glb")}
const COLORS := {1: Color("ff322b"), 2: Color("28adff")}
const WEAR := preload("res://wear.png")
const SUIT_REFERENCE := preload("res://arena/suit_reference.png")
const ARMOR := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 heraldry : source_color;
uniform int surface;
uniform sampler2D suit_atlas : source_color, filter_linear_mipmap_anisotropic;
instance uniform bool cloaked = false;
instance uniform vec4 bruise = vec4(0.);
uniform sampler2D wear : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
void vertex() { local=VERTEX; }
void fragment() {
    vec3 n=FRONT_FACING ? NORMAL : -NORMAL;
    vec3 grain=texture(wear,UV*2.7).rgb;
    float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
    vec3 base=COLOR.rgb;
    if(surface==1) {
        if(UV2.x>.1) {
            vec3 paint=texture(suit_atlas,UV2).rgb;
            // Limit the baked highlights to keep steel readable under arena lights.
            base=mix(base,min(paint,vec3(.118)),.54);
            if(UV2.x<.3) {
                float crest=smoothstep(.18,.48,max(paint.r,paint.b));
                base=mix(base,vec3(.38,.32,.25),crest);
            }
        }
        float wear_mask=smoothstep(.66,.93,grain.b);
        base=mix(base,vec3(.32,.29,.26),wear_mask*.34);
        METALLIC=.55;
        ROUGHNESS=.44+.28*grain.b;
    } else {
        ROUGHNESS=.8;
        if(surface==2) base=mix(vec3(.029,.023,.022),heraldry,.085)*COLOR.r;
    }
    NORMAL=normalize(n+(grain-.5)*.24);
    ALBEDO=base*(.67+grain.b*.81);
    EMISSION=base*.48+heraldry*rim*.034+vec3(.026,.025,.025);
    if(surface==2) EMISSION+=heraldry*.048;
    if(surface==3) {
        ALBEDO=heraldry*.12;
        EMISSION=heraldry*1.45;
    }
    if(surface==4) EMISSION=vec3(7.,4.7,1.3);
    if(bruise.w>0.) {
        vec3 delta=local-bruise.xyz;
        float hot=exp(-6.*dot(delta,delta));
        EMISSION+=vec3(1.,.31,.048)*bruise.w*(hot*2.4+.82*rim+.1);
    }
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
    var centered_pose := false
    var grenade := 0
    var throw_age := 0.
    var orb: BoneAttachment3D
    var stride := 0.0
    var gait := 0.0
    var pace := 0.
    var turn := 0.
    var lead := 1.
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

    var burst: MeshInstance3D
    var clock:=Vector2(1.,0.)
    var bruise:=Vector4.ZERO
    var side_hit:=0.
    var bend_hit:=0.
    var helmet_hit:=0.

    func stop_hit() -> void:
        if clock.x>=.32:return
        clock.x=1.
        burst.hide()
        for mesh in meshes:mesh.set_instance_shader_parameter("bruise",Vector4.ZERO)

    func reaction(dt:float) -> float:
        if clock.x>=.32:return 0.
        if dt+clock.x>=.32:
            stop_hit()
            return 0.
        clock.x+=dt
        burst.set_instance_shader_parameter("impact_clock",clock)
        if bruise.w>0.:
            bruise.w=1.-smoothstep(.012,.144,clock.x)
            for mesh in meshes:mesh.set_instance_shader_parameter("bruise",bruise)
        var t:=clock.x
        return smoothstep(0.,.05,t)*(1.-smoothstep(.05,.218,t))-.14*sin(smoothstep(.15,.32,t)*PI)

    func visibility(next:float) -> void:
        if opacity==next:return
        if next<1.:stop_hit()
        opacity=next
        for mesh in meshes:
            mesh.visible=next>0.
            mesh.transparency=1.-next
            mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if next>=1. else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            mesh.set_instance_shader_parameter("cloaked",next<1.)

    func part(name:String, angle:float, roll:=0.0) -> void:
        rig.set_bone_pose_rotation(bone[name], Quaternion(Vector3.BACK,roll)*Quaternion(Vector3.RIGHT,angle))

    # Phase zero is heel strike. The sole travels backwards exactly as far
    # as the actor travels forwards during support. The remaining cycle is
    # a Hermite curve through toe-off, folded heel, knee drive and landing.
    func leg(side:int, joints:Array, pelvis:Quaternion, center:Vector3, heading:Quaternion, cycle:float, run:float) -> void:
        var t:=fmod(stride+(0.5 if side<0 else 0.),1.)
        var reach:=lerpf(.72,.49,stance)
        var support:=reach/cycle
        var u:=clampf((t-support)/(1.-support),0.,1.)
        var along:=.43*reach-t*cycle
        if t>support:
            # Match the speed of the grounded foot at both ends.
            var flight:=cycle-reach
            along=-.57*reach+cycle*smoothstep(0.,1.,u)-flight*u
        var toe:=smoothstep(.59,1.,t/support)*(1.-smoothstep(.0,.48,u))
        var heel:=1.-smoothstep(.0,.24,t/support)+smoothstep(.74,1.,u)
        var recovery:=sin(PI*u)
        var fold:=recovery*(1.+.38*sin(TAU*u))
        var drive:=direction.dot(heading*Vector3.BACK)
        var roll:=(toe*.48-heel*.115)*drive
        var foot_angle:=roll+fold*(.4+.68*run)*drive
        # The boot extends 20 cm ahead and 10 cm behind the ankle pivot.
        var pivot:=maxf(.20*sin(roll),-.10*sin(roll))+.09*cos(roll)
        var lift:=fold*(.11+.185*run)*(1.-.53*stance)
        var spacing:=.126+.062*stance
        var ankle:=direction*along+heading*Vector3(side*spacing,pivot+lift,0.)
        ankle=Vector3(side*(.157+.077*stance),.09,side*(.14+.078*stance)-.18*stance).lerp(ankle,gait)
        ankle=ankle.lerp(Vector3(side*.15,.22+side*.085,side*.17),jumping)
        var thigh_origin:=center+pelvis*Vector3(side*.113,0.,0.)
        var delta:=heading.inverse()*(ankle-thigh_origin)
        var bend:=acos(clampf(delta.length()/.8,.01,1.))
        var lateral:=atan2(delta.x,-delta.y)
        var swing:=-atan2(delta.z,Vector2(delta.x,delta.y).length())
        var hip:=heading*Quaternion(Vector3.BACK,lateral)*Quaternion(Vector3.RIGHT,swing-bend)
        var knee:=Quaternion(Vector3.RIGHT,bend*2.)
        var foot:=heading*Quaternion(Vector3.RIGHT,lerpf(foot_angle*gait,.27,jumping))
        rig.set_bone_pose_rotation(joints[0],pelvis.inverse()*hip)
        rig.set_bone_pose_rotation(joints[1],knee)
        rig.set_bone_pose_rotation(joints[2],(hip*knee).inverse()*foot)

    func pose(dt: float) -> void:
        age+=dt
        var shock:=reaction(dt)
        var rock:=shock*bend_hit
        var roll:=shock*side_hit
        if orb:orb.visible=not dying and opacity>=1. and (grenade==1 or (grenade==2 and throw_age<.10))
        if dying:
            var fall:=smoothstep(.0,.68,age)
            var drop:=smoothstep(.0,.38,age)
            rig.set_bone_pose_scale(bone.flash,Vector3.ONE*.001)
            rig.set_bone_pose_position(bone.hips,Vector3(0,lerpf(.86-.39*stance,.2,fall),-.29*fall))
            part("hips",-fall*1.5,.15*fall)
            part("spine",-.3*drop+.24*fall+rock,roll)
            part("helm",.31*fall+rock*helmet_hit)
            part("aim",.45*fall,.64*fall)
            for chain in legs:
                rig.set_bone_pose_rotation(chain[0],Quaternion(Vector3.RIGHT,-.34*fall))
                rig.set_bone_pose_rotation(chain[1],Quaternion(Vector3.RIGHT,.65*fall))
            model.position.y-=maxf(0.,age-.79)*dt*7.
            return
        var alpha:=1.-exp(-dt*75.)
        var velocity:=(target-model.position)*alpha/maxf(dt,.001)
        model.position=model.position.lerp(target,alpha)
        model.rotation.y=lerp_angle(model.rotation.y,yaw,alpha)
        var vertical:=velocity.y
        velocity.y=0.
        var speed:=velocity.length()
        var blend:=1.-exp(-dt*16.)
        # Filter speed for stable proportions between server snapshots.
        # Integrate actual travelled distance, so FPS does not set cadence.
        pace=lerpf(pace,minf(speed,8.),blend)
        if speed>.05:
            var local:=model.basis.inverse()*velocity.normalized()
            direction=direction.lerp(local,blend if gait>.1 else 1.)
        gait=lerpf(gait,smoothstep(.04,1.6,pace),blend)
        jumping=lerpf(jumping,clampf((absf(vertical)-1.5)*.48,0.,1.),blend)
        stance=lerpf(stance,duck,alpha)
        pitch=lerpf(pitch,inclination,alpha)
        var run:=smoothstep(1.7,5.3,pace)*(1.-stance)
        var cycle:=clampf(.96+.37*pace,1.45,3.55)*(1.-.32*stance)
        stride=fmod(stride+speed*dt/cycle*(1.-jumping),1.)
        shot+=dt
        if attack and shot>=.105:shot=0.
        var kick:=(1.-smoothstep(.0,.104,shot))
        var phase:=stride*TAU
        var weight:=gait*(1.-jumping)
        var plant:=cos(phase-PI*.25)*weight
        var spring:=cos(phase*2.-TAU*.22)*weight
        var bob:=-(.017+.033*run)*spring+.004*sin(age*3.)*(1.-weight)
        # Studio player.mdl, neutral blend. The pelvis moves backwards
        # when crouching, while the head stays ahead of the origin.
        var height:=.825-.31*stance+lerpf(-.064,.09,stance)*weight+bob-.065*jumping
        var center:=Vector3(.026*plant,height-.034*shock,-.04-.226*stance)
        # Lead with the pelvis on a strafe. For backpedalling keep the knees
        # pointing forwards. Hysteresis avoids reversals near a pure strafe.
        if absf(direction.z)>.38:lead=signf(direction.z)
        var axis:=atan2(direction.x*lead,absf(direction.z))
        turn=lerpf(turn,clampf(axis,-1.18,1.18)*weight,blend)
        var heading:=Quaternion(Vector3.UP,turn)
        var twist:=-.175*cos(phase+.42)*weight*direction.z
        var pelvis:=heading*Quaternion(Vector3.UP,twist)*Quaternion(Vector3.BACK,.05*plant)
        rig.set_bone_pose_position(bone.hips,center)
        rig.set_bone_pose_rotation(bone.hips,pelvis)
        leg(-1,legs[0],pelvis,center,heading,cycle,run)
        leg(1,legs[1],pelvis,center,heading,cycle,run)
        # Counter-rotate at the waist. Both hands follow the same shoulder
        # frame as the prop, while the helmet stabilises the line of sight.
        var lean:=.49+(.16 if centered_pose else .34)*stance+pitch*.48-.045*kick+.024*spring
        lean+=rock
        var sway:=(.015-.09*stance if centered_pose else .18+.19*stance)-.054*plant-.09*gait*direction.x+roll
        var chest:=Quaternion(Vector3.UP,turn*.19-twist*.54+roll*.68)*Quaternion(Vector3.BACK,sway)*Quaternion(Vector3.RIGHT,lean)
        rig.set_bone_pose_rotation(bone.spine,pelvis.inverse()*chest)
        part("veil",gait*(.57+.11*sin(phase*2.))+.21*stance,.14*plant)
        var head:=Quaternion(Vector3.BACK,.19*sway+roll*.86)*Quaternion(Vector3.RIGHT,pitch*.78+.12*lean+rock*helmet_hit)
        rig.set_bone_pose_rotation(bone.helm,chest.inverse()*head)
        var aim:=Quaternion(Vector3.UP,-twist*.27)*Quaternion(Vector3.BACK,.33*sway+.58*roll)*Quaternion(Vector3.RIGHT,pitch+.036*spring-.078*kick+rock*.74)
        rig.set_bone_pose_rotation(bone.aim,chest.inverse()*aim)
        part("upper1",-.068*kick)
        part("upper-1",-.085*kick)
        part("lower1",-.02*kick)
        part("lower-1",-.028*kick)
        rig.set_bone_pose_scale(bone.sentinel,Vector3.ONE*(.001 if grenade else 1.))
        if grenade:
            throw_age+=dt
            var windup:=1.-smoothstep(.0,.17,throw_age) if grenade==2 else .65
            var follow:=smoothstep(.08,.38,throw_age) if grenade==2 else 0.
            part("upper-1",-.8*windup+.52*follow,-.31*windup)
            part("lower-1",-.64*windup+.36*follow)
            part("upper1",.43,.22)
        rig.set_bone_pose_position(bone.sentinel,Vector3(-.10,.024,.18-.031*kick))
        rig.set_bone_pose_scale(bone.flash,Vector3.ONE*(maxf(.001,1.-smoothstep(.02,.076,shot)) if opacity==1. else .001))

var actors := {}
var _hit_mesh: ImmediateMesh

func _make_burst(parent:Node3D) -> MeshInstance3D:
    if not _hit_mesh:
        _hit_mesh=ImmediateMesh.new()
        var material:=ShaderMaterial.new()
        material.shader=preload("res://arena/hit.gdshader")
        _hit_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
        for i in 25:
            _hit_mesh.surface_set_uv2(Vector2(i,0))
            for j in [0,1,2,2,1,3]:
                var uv:=Vector2(j>>1,j&1)
                _hit_mesh.surface_set_uv(uv)
                _hit_mesh.surface_add_vertex(Vector3(uv.x-.5,uv.y-.5,0))
        _hit_mesh.surface_end()
    var burst:=MeshInstance3D.new()
    burst.mesh=_hit_mesh
    burst.top_level=true
    burst.extra_cull_margin=2.
    burst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    burst.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
    parent.add_child(burst)
    return burst

func hit(id:int,point:Vector3) -> void:
    var f:Fighter=actors.get(id)
    if not f or f.opacity<1. or not f.model.visible or not point.is_finite():return
    if f.dying and f.age>.1:return
    var local:=f.model.to_local(point)
    if local.y<-.4 or local.y>2.55 or Vector2(local.x,local.z).length()>1.4:return
    if not f.burst:f.burst=_make_burst(f.model)
    f.burst.global_position=point
    f.burst.show()
    f.clock=Vector2(0.,fmod(f.clock.y+2.39996,TAU))
    f.bruise=Vector4(local.x,local.y,local.z,1.)
    f.side_hit=clampf(local.x*.64,-.22,.22)
    f.bend_hit=-.21*clampf(local.z*4.,-1.,1.) if absf(local.z)>.1 else -.16
    f.helmet_hit=.85+.95*smoothstep(1.19,1.37,local.y+.395*f.stance)
    f.reaction(0.)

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
                mat.set_shader_parameter("suit_atlas", SUIT_REFERENCE)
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
        var grenade:=int(row[15]) if row.size()>15 else 0
        if grenade!=f.grenade:
            f.grenade=grenade
            f.throw_age=0.
            if grenade and not f.orb:
                f.orb=BoneAttachment3D.new()
                f.rig.add_child(f.orb)
                f.orb.bone_name="lower-1"
                var orb=get_parent().grenades.template.duplicate()
                f.orb.add_child(orb)
                orb.position=Vector3(.16,.18,.18)-orb.get_aabb().get_center()
                orb.show()
        var firing: bool = not grenade and row.size() > 9 and bool(row[9])
        if firing and not f.attack and f.shot>.064:f.shot=0.
        f.attack=firing
        f.inclination=deg_to_rad(clampf(row[10],-64.,64.)) if row.size()>10 else 0.
        # One-handed and blade poses have a more centred head.
        var sequence:=int(row[7]) if row.size()>7 else 0
        f.centered_pose=(sequence>=16 and sequence<=29) or (sequence>=73 and sequence<=76)
        f.duck = 1.0 if row[6] else 0.0
        f.target = Vector3(row[2], row[4] - (18 if f.duck else 36), -row[3]) / 40.0
        # Both GLBs face +Z in their rest pose.
        f.yaw = PI * 0.5 + deg_to_rad(row[5])
        if not f.model.visible or f.age == 0.0 or f.target.distance_to(f.model.position) > 3.5:
            f.stop_hit()
            f.model.position = f.target
            f.model.rotation.y = f.yaw
            f.gait=0.
            f.pace=0.
            f.turn=0.
            f.jumping=0.
            f.stance = f.duck
            f.pitch=f.inclination
            f.model.show()
            f.pose(0.0)
    # Leaving the server's visible set does not mean death. Keep the rig for reuse.
    for id in actors:
        var f: Fighter = actors[id]
        if not seen.has(id) and not f.dying:
            f.stop_hit()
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
