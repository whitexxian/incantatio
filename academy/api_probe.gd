extends SceneTree
func _initialize():
 for entry in ClassDB.class_get_method_list("GLTFDocument"):
  if "write" in entry.name or "append" in entry.name or "generate" in entry.name:print(entry.name)
 quit()
