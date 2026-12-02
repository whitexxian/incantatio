@tool
extends MultiMeshInstance3D
## CPU-authored transforms survive headless/dummy renderer serialization.
@export var authored_transforms: Array[Transform3D]=[]
func _ready() -> void:restore_instances()
func restore_instances() -> void:
	if multimesh==null:return
	multimesh.instance_count=authored_transforms.size()
	for i in authored_transforms.size():multimesh.set_instance_transform(i,authored_transforms[i])
