extends RefCounted
## Exact union of walkable corridor rectangles. All paving meshes come from Crossing.
const FloorInstances=preload("res://academy/multimesh_floor.gd")
static func build(parent: Node3D, bank: RefCounted, regions: Array[Rect2]) -> void:
	var cells:={}
	for pixel_rect in regions:
		var rect:=Rect2(pixel_rect.position/80,pixel_rect.size/80)
		for y in range(roundi(rect.position.y*2),roundi(rect.end.y*2)):
			for x in range(roundi(rect.position.x*2),roundi(rect.end.x*2)):cells[Vector2i(x,y)]=true
	var used:={};var transforms: Array[Transform3D]=[]
	for cell: Vector2i in cells:
		if used.has(cell):continue
		var width:=1
		while width<4 and cells.has(cell+Vector2i(width,0)) and not used.has(cell+Vector2i(width,0)):width+=1
		var depth:=1
		while depth<4:
			var clear:=true
			for dx in width:
				if not cells.has(cell+Vector2i(dx,depth)) or used.has(cell+Vector2i(dx,depth)):clear=false;break
			if not clear:break
			depth+=1
		for dy in depth:
			for dx in width:used[cell+Vector2i(dx,dy)]=true
		transforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(width/8.0,1,depth/8.0)),Vector3((cell.x+width/2.0)/2,0,(cell.y+depth/2.0)/2)))
	# Keep bounds local to 12m chunks. One world-wide MultiMesh defeats frustum culling.
	var chunks:={}
	for transform_ in transforms:
		var key:=Vector2i(floori(transform_.origin.x/12),floori(transform_.origin.z/12))
		if not chunks.has(key):chunks[key]=[]
		chunks[key].append(transform_)
	var source: Node3D=bank.instance("modules","Crossing")
	for mesh: MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		if not str(mesh.name).contains("_Floor_"):continue
		for key in chunks:
			var multi:=MultiMesh.new();multi.transform_format=MultiMesh.TRANSFORM_3D;multi.mesh=mesh.mesh
			multi.custom_aabb=AABB(Vector3(key.x*12-1.1,-.2,key.y*12-1.1),Vector3(14.2,.5,14.2))
			var instance:=FloorInstances.new();instance.name="ClippedCorridorPaving";instance.multimesh=multi
			for transform_ in chunks[key]:instance.authored_transforms.append(transform_*mesh.transform)
			parent.add_child(instance)
	parent.set_meta("paving_chunks",chunks.size())

	parent.set_meta("paving_half_cells",cells.size());parent.set_meta("paving_blocks",transforms.size())
	source.free()
