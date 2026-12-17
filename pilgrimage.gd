extends RefCounted

const Hamlets = preload("res://hamlets.gd")
const Tarns = preload("res://tarns.gd")
const Mouth = preload("res://forest_mouth.gd")
const TOWNS = Hamlets.CENTERS
const LAKES = Tarns.CENTERS
const BORDER := 144
const SOUTH := 80
const NORTH := int(Mouth.EXIT.z) - 16
const BENDS := [
	Vector2(0,-212), Vector2(-38,-296), Vector2(-38,-384),
	Vector2(36,-545), Vector2(36,-685), Vector2(-38,-840),
	Vector2(-38,-920), Vector2(40,-1086), Vector2(40,-1174),
	Vector2(-36,-1340), Vector2(-36,-1480), Vector2(38,-1650),
	Vector2(38,-1730), Vector2(-36,-1896), Vector2(-36,-1984),
	Vector2(36,-2150), Vector2(36,-2230), Vector2(0,-2340),
	Vector2(0,Mouth.EXIT.z + 12)
]
const PLACES := ["Bór Popielny", "Ród Kła", "Jezioro Szeptów", "Rogaty Dzwonnik", "Ognisko Kości", "Martwa Woda", "Ćma Rozlewisk", "Obóz Popiołu", "Pątnik Zaćmienia", "Próg Jaskini"]

static func turn(z: float) -> int:
	for i in BENDS.size():
		if z >= BENDS[i].y:
			return i
	return BENDS.size() - 1

static func road(z: float) -> float:
	var i := turn(z)
	if not i:
		return 0.0
	var a: Vector2 = BENDS[i-1]
	var b: Vector2 = BENDS[i]
	return remap(z,a.y,b.y,a.x,b.x)

static func signposts() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for z in range(-19, int(Mouth.EXIT.z)+63, -32):
		var side := 2.8 if points.size() % 2 else -2.8
		points.append(Vector2(road(z)+side, z-Mouth.EXIT.z))
	return points

static func clear_land(p: Vector3) -> bool:
	for site: Vector3 in TOWNS:
		if absf(p.z - site.z) < 41 and absf(p.x - site.x) < 46:
			return true
	for site: Vector3 in LAKES:
		if absf(p.z - site.z) < 69 and Vector2((p.x-site.x)/54.0,(p.z-site.z)/69.0).length_squared() < 1:
			return true
	return false

static func darkness(z: float) -> float:
	return smoothstep(0,2450,-z)
