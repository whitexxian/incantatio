# Academy HD-2D / production contract

Independent project. Do not modify asset-archive. Meters, Blender Z up, front=-Y,
10m X by 8m Y, floor top Z=0, north wall Y=4. Export glTF performs axis conversion.
No transformed export roots. Godot X=Blender X, Godot Y=Blender Z, Godot Z=-Blender Y.

Visual language: warm limestone, dark walnut joinery, aged brass, restrained teal
textile and twilight stained glass. Rounded bevels / modeled mouldings, no plastic.
Stone medium matte, timber satin, brass metal. Texture maps are real exported PNGs.
Use common.py palette/material helpers so Blender and GLB share a material system.

North wall 3.6m; windows centers X=-2.7,0,2.7. Keep objects below window sill or
between windows. High library west side. East alchemy bench. South walls cutaway.
Central crystal pedestal at (0,0,0), footprint radius .65. Keep .9m circulation.
Student desks southwest. Teacher lectern (-1.6,2.5), NPC(-1.1,1.8).
Furniture surface .78m; chair seat .45m; bookshelf 2.5m; cat visible height 1.25m.

Architecture owns build_architecture.py + architecture.blend/glb only.
Furniture owns build_furniture.py + furniture.blend/glb only.
Props owns build_props.py + props.blend/glb only.
Root owns common.py, assemble.py, Godot integration and review.
Assets use descriptive semantic object names, collisions in JSON alongside export.
All output within this project. No external assets without explicit license record.
