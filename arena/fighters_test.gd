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
    print("Arena fighters OK")
    quit()
