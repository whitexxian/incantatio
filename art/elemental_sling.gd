extends Node3D
## Presentation-only sling. It disappears with the original rope/held relation.
var view: Node3D
var rope
var crate
var strands: Array[MeshInstance3D]=[]

func bind(room: Node3D) -> void:
	view=room
	for object in view.model.objects:
		if object.kind=="funis":rope=object;crate=object.holds;break
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color(.39,.27,.13);material.roughness=.92
	for i in 3:
		var strand:=MeshInstance3D.new();var mesh:=CylinderMesh.new()
		mesh.top_radius=.009;mesh.bottom_radius=.009;mesh.height=1;mesh.radial_segments=8
		strand.mesh=mesh;strand.material_override=material;add_child(strand);strands.append(strand)
	_process(0)

func _process(_delta: float) -> void:
	visible=is_instance_valid(rope) and is_instance_valid(crate) and rope.alive and crate.alive and crate.held_by==rope
	if not visible:return
	var anchor:=Vector3(rope.position.x/80,rope.height/80,rope.position.y/80)
	var load_top:=Vector3(crate.position.x/80,(crate.height+18)/80,crate.position.y/80)
	for i in 3:
		var end: Vector3=load_top+Vector3((i-1)*.17,0,0)
		var diff: Vector3=anchor-end
		strands[i].position=(anchor+end)/2
		strands[i].quaternion=Quaternion(Vector3.UP,diff.normalized())
		strands[i].scale=Vector3(1,diff.length(),1)
