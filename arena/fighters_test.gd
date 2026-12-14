extends SceneTree

func _initialize():
    call_deferred("_test")

func _test():
    var fighters := preload("res://arena/fighters.gd").new()
    root.add_child(fighters)
    var rows := [[1, 1, 0, 0, 36, 0, 0], [2, 1, 40, 120, 36, 0, 0], [3, 2, 0, 0, 18, 90, 1]]
    fighters.sync(rows, 1, 1, 0.05)
    fighters._process(0.02)
    assert(fighters.actors.size() == 2)
    var red: Node3D = fighters.actors[2].model
    var blue: Node3D = fighters.actors[3].model
    assert(red.position.is_equal_approx(Vector3(1, 0, -3)))
    assert(red.basis.z.normalized().is_equal_approx(Vector3.RIGHT))
    assert(blue.basis.z.normalized().is_equal_approx(Vector3.FORWARD))
    assert(blue.position == Vector3.ZERO and blue.scale==red.scale)
    var a = fighters.actors[2]
    var b = fighters.actors[3]
    assert(a.rig.get_bone_count()==17)
    assert(b.rig.get_bone_pose_position(b.bone.hips).y<a.rig.get_bone_pose_position(a.bone.hips).y-.3)
    rows[1].append_array([1,0,true,-15])
    fighters.sync(rows,1,1,.05)
    fighters._process(.01)
    assert(a.rig.get_bone_pose_scale(a.bone.flash).x>.6)
    assert(a.rig.get_bone_pose_position(a.bone.sentinel).z<.16)
    rows[1][9]=false
    fighters.sync(rows,1,1,.05)
    fighters._process(.12)
    assert(a.rig.get_bone_pose_scale(a.bone.flash).x<.01)
    rows[1].append(.22)
    fighters.sync(rows,1,1,.05)
    assert(is_equal_approx(a.meshes[0].transparency,.78))
    assert(a.meshes[0].get_instance_shader_parameter("cloaked"))
    assert(a.meshes[0].cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
    rows[1][11]=0.
    fighters.sync(rows,1,1,.05)
    assert(not a.meshes[0].visible)
    rows[1][11]=1.
    fighters.sync(rows,1,1,.05)
    assert(a.meshes[0].visible and is_zero_approx(a.meshes[0].transparency))
    assert(not a.meshes[0].get_instance_shader_parameter("cloaked"))
    rows[1][2] = 50
    fighters.sync(rows, 1, 1, 0.05)
    fighters._process(0.01)
    assert(red.position.x > 1 and red.position.x < 1.25)
    fighters.die(3)
    fighters.sync([], 1, 1, 0.05)
    assert(not red.visible and blue.visible)
    for i in 80:
        fighters._process(0.016)
    assert(not fighters.actors.has(3))
    fighters.sync(rows, 1, 1, 0.05)
    assert(red.visible and is_equal_approx(red.position.x, 1.25))
    fighters.clear()
    await process_frame
    assert(fighters.get_child_count() == 0)
    check_run(fighters,Vector3.BACK,6.25)
    check_run(fighters,Vector3.RIGHT,6.25)
    check_run(fighters,Vector3.FORWARD,3.55)
    check_silhouette(fighters)
    print("Arena fighters OK")
    quit()

# Drive through the real snapshot and interpolation path. In the middle
# of stance the foot should stay in place as the body moves past it.
func check_run(fighters, direction:Vector3, speed:float):
    var dt:=1./120.
    var step:=Vector3.ZERO
    var prev:=Vector3.ZERO
    var planted:=0
    var airborne:=false
    var deepest:=0.
    var actor
    for frame in 200:
        step+=direction*speed*dt
        fighters.sync([[4,1,step.x*40,-step.z*40,36,-90,0]],1,1,dt)
        fighters._process(dt)
        actor=fighters.actors[4]
        var rig:Skeleton3D=actor.rig
        var right:Vector3=actor.model.position+rig.get_bone_global_pose(actor.bone.foot1).origin
        var left:Vector3=actor.model.position+rig.get_bone_global_pose(actor.bone["foot-1"]).origin
        if frame>80:
            assert(minf(left.y,right.y)>.087)
            if actor.stride>.04 and actor.stride<.12:
                assert(Vector2(right.x-prev.x,right.z-prev.z).length()<.002)
                planted+=1
            if minf(left.y,right.y)>.16:airborne=true
            deepest=maxf(deepest,rig.get_bone_pose_rotation(actor.bone.shin1).get_angle())
            assert(rig.get_bone_global_pose(actor.bone.aim).basis.z.dot(Vector3.BACK)>.98)
        prev=right
    assert(planted>=5 and airborne and deepest>1.8)
    if direction==Vector3.RIGHT:assert(actor.turn>1.)
    fighters._process(dt)
    assert(actor.gait>.9)
    for frame in 70:fighters._process(dt)
    assert(actor.gait<.01 and absf(actor.turn)<.01)
    fighters.clear()

# Frame zero, centre blend of cstrike/models/player.mdl. Combine the
# gait pelvis with the upper sequence as in ReGameDLL SV_StudioSetupBones.
# Coordinates below are forward, left, up relative to the network origin.
func check_silhouette(fighters):
    for team in [1,2]:
        for sample in [
            [13,0,Vector3(10.03,-2.50,19.40),Vector3(2.71,-2.11,9.46)],
            [10,1,Vector3(3.33,-5.12,20.52),Vector3(-3.99,-.54,12.01)],
            [19,0,Vector3(10.,-.24,19.54),Vector3(2.46,.23,9.96)],
            [16,1,Vector3(2.33,.41,24.26),Vector3(-4.35,2.93,13.70)],
        ]:
            fighters.sync([[2,team,0,0,0,0,sample[1],sample[0]]],1,1,.016)
            var actor=fighters.actors[2]
            if sample[0]==13:check_atlas(actor.meshes[0])
            var helm:=bone_bounds(actor,"helm")
            var head:=studio_point(actor,helm.get_center())
            var chest:=studio_point(actor,actor.rig.get_bone_global_pose(actor.bone.spine)*Vector3(0,.23,0))
            assert(head.distance_to(sample[2])<3.,str(head))
            assert(chest.distance_to(sample[3])<3.,str(chest))
            assert(helm.size.x*40.<9. and helm.size.y*40.<11.,str(helm))
            fighters.clear()

func studio_point(actor, point:Vector3) -> Vector3:
    var p:Vector3=actor.rig.to_global(point)*40.
    return Vector3(p.x,-p.z,p.y)

# Ranger plates are rigidly weighted. Measure the exported geometry so
# oversized helmet ornaments cannot pass just by preserving the pivot.
func bone_bounds(actor, key:String) -> AABB:
    var part:MeshInstance3D=actor.meshes[0]
    var skin:=part.skin
    var bounds:=AABB()
    var found:=false
    for bind in skin.get_bind_count():
        if skin.get_bind_name(bind)!=key and skin.get_bind_bone(bind)!=actor.bone[key]:continue
        var transform:Transform3D=actor.rig.get_bone_global_pose(actor.bone[key])*skin.get_bind_pose(bind)
        for surface in part.mesh.get_surface_count():
            var arrays:=part.mesh.surface_get_arrays(surface)
            for i in arrays[Mesh.ARRAY_VERTEX].size():
                if arrays[Mesh.ARRAY_BONES][i*4]!=bind:continue
                var point:Vector3=transform*arrays[Mesh.ARRAY_VERTEX][i]
                bounds=bounds.expand(point) if found else AABB(point,Vector3.ZERO)
                found=true
    assert(found)
    return bounds

# Reject Blender's default full-image UVs on unmapped faces.
func check_atlas(part:MeshInstance3D):
    var shoulders:=0
    var plates:=0
    for surface in part.mesh.get_surface_count():
        var arrays:=part.mesh.surface_get_arrays(surface)
        if not part.mesh.surface_get_material(surface).resource_name.ends_with("M"):continue
        var atlas:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
        assert(atlas.size()==arrays[Mesh.ARRAY_VERTEX].size())
        for uv in atlas:
            if uv.is_equal_approx(Vector2.DOWN):continue # glTF flips the V coordinate.
            assert(uv.y>.04 and uv.y<.92,str(uv))
            if uv.x>.19 and uv.x<.25:
                shoulders+=1
            else:
                assert(uv.x>.43 and uv.x<.82)
                plates+=1
    assert(shoulders>0 and plates>0)
