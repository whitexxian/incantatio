extends RefCounted
const SCALE := 80.0
const WIDTH := 16.0
const DEPTH := 6.5

static func rooms(first_three: bool = false) -> Array:
	var out: Array = []
	var order := Levels.order()
	if first_three:order=order.slice(0,3)
	for i in order.size():
		var id: String = order[i]
		var row := int(i/2)
		var x := -18.0 if i%2 == 0 else 2.0
		var front := -11.0*row
		if id=="l1":out.append({"id":id,"origin":Vector3(-12,0,-8),"front":front,"row":row,"index":i,"width":10.0,"depth":8.0})
		elif id in ["l2","l3"]:out.append({"id":id,"origin":Vector3(-14 if i%2==0 else 2,0,front-8),"front":front,"row":row,"index":i,"width":12.0,"depth":8.0})
		elif id in ["l4","l5","l6","l7","l8","l9","l10","l11","l12","d1","d2","d3"]:
			var w: float={"l4":12.0,"l5":10.0,"l6":14.0,"l7":12.0,"l8":14.0,"l9":12.0,"l10":12.0,"l11":12.0,"l12":12.0,"d1":14.0,"d2":14.0,"d3":14.0}[id]
			out.append({"id":id,"origin":Vector3(-2-w if i%2==0 else 2,0,front-8),"front":front,"row":row,"index":i,"width":w,"depth":8.0})
		else:out.append({"id":id,"origin":Vector3(x,0,front-DEPTH),"front":front,"row":row,"index":i,"width":WIDTH,"depth":DEPTH})
	out.append({"id":"lab","origin":Vector3(-18,0,3),"front":9.5,"row":-1,"index":-1,"width":16.0,"depth":6.5})
	return out

static func hall_regions(count: int) -> Array[Rect2]:
	var regions: Array[Rect2] = []
	var rows := int(ceil(count/2.0))
	regions.append(pixels(Rect2(-2,-11.0*maxi(0,rows-1),4,11.0*maxi(0,rows-1)+13)))
	regions.append(pixels(Rect2(-2,3,20,10)))
	regions.append(pixels(Rect2(-18,9.5,16,3.5)))
	regions.append(pixels(Rect2(-4,13,8,4)))
	for row in rows:regions.append(pixels(Rect2(-18,-11.0*row,36,3)))
	return regions

static func pixels(rect: Rect2) -> Rect2:
	return Rect2(rect.position*SCALE,rect.size*SCALE)

static func entry_column(data: Dictionary) -> int:
	# l2 has a lateral teaching partition between the original spawn and south wall.
	# Its entrance uses the existing open western aisle, without cutting that partition.
	for row in data.rows:
		if row.contains("P"):return row.find("P")-2 if data.id=="l2" else row.find("P")
	return 5
