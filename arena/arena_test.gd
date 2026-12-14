extends SceneTree
# Load the production BSP without opening a network connection.
func _initialize():call_deferred("run")

func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 assert(g.valid and g.menu and not g.mode)
 assert(g.level.spawns_ct.size()==20)
 var citadel=g.level.get_node("Citadel")
 assert(citadel.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED)
 var tags=citadel.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 assert(tags.has(Vector2(g.level.STRAP,0)) and tags.has(Vector2(g.level.STRAP_EDGE,0)))
 var mat=citadel.mesh.surface_get_material(0)
 var roads=g.level.get_node("Cobbles")
 assert(roads.get_child_count()>0)
 var paving=roads.get_child(0).multimesh.mesh.surface_get_material(0)
 assert(paving.get_shader_parameter("embedded"))
 var shelter=g.level.shelter
 assert(mat.get_shader_parameter("shelter_map")==shelter.texture)
 assert(paving.get_shader_parameter("shelter_map")==shelter.texture)
 # CT spawn, the walkway above it, and the tunnel by the stacked crates.
 assert(shelter.covered(Vector3(4,-1.55,-54)))
 assert(not shelter.covered(Vector3(4,3,-54)))
 assert(shelter.covered(Vector3(-11,1.55,7)))
 assert(not shelter.covered(Vector3(-11,5,7)))
 for section in roads.get_children():
  assert(section is MultiMeshInstance3D and section.multimesh.instance_count>0)
 for key in preload("res://arena/keep_materials.gd").MAPS:
  var surface=paving if key.begins_with("road_") else mat
  assert(surface.get_shader_parameter(key) is Texture2D)
 assert(g.level.get_node("Masonry").mesh.surface_get_material(0)==mat)
 var masonry=g.level.get_node("Masonry").mesh
 assert(masonry.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2].has(Vector2(g.level.STONE,1)))
 var city=g.level.get_node("Skyline")
 assert(city.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
 assert(city.mesh.get_aabb().end.y>45.)
 for name in ["Skyline","Masonry","grass_medium_01","fern_02"]:
  var model=g.level.get_node(name)
  assert(model.mesh.get_surface_count()==1 and model.get_child_count()==0)
 var bodies=g.level.find_children("*","StaticBody3D",true,false)
 assert(bodies.size()==1)
 var solid=bodies[0].get_child(0).shape
 assert(solid is ConcavePolygonShape3D and solid.get_faces().size()==26151)
 assert(g.get_node("WorldGrade").layer < g.hud.get_parent().layer)
 for quality in [0,1,2]:
  g.settings.values.quality=quality
  g.apply_settings()
  assert(g.cam.environment.ssr_enabled==(quality==2))
  assert(g.dust.visible==(quality>0))
 print("BSP geometry, PBR, decoration and quality settings OK")
 quit()
