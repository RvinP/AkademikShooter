extends SurfaceTool

var _count := 0

func _init(faceted := false) -> void:
	begin(Mesh.PRIMITIVE_TRIANGLES)
	if faceted:
		set_smooth_group(-1)

func point(p: Vector3, tint: Color, uv := Vector2.ZERO) -> void:
	set_color(tint)
	set_uv(uv)
	add_vertex(p)
	_count += 1

func join_rows(width: int, closed := true) -> void:
	var start := _count - width * 2
	for i in (width if closed else width - 1):
		var a := start + i
		var b := start + (i + 1) % width
		add_index(a)
		add_index(a + width)
		add_index(b)
		add_index(b)
		add_index(a + width)
		add_index(b + width)

func cap(width: int, hub: Vector3, tint: Color, reverse := false, uv := Vector2.ZERO) -> void:
	for i in width:
		var a := _count - width + i
		var b := _count - width + (i + 1) % width
		add_index(_count)
		add_index(b if reverse else a)
		add_index(a if reverse else b)
	point(hub, tint, uv)

func show_on(host: Node3D, shader: Shader, solid := false) -> void:
	generate_normals()
	var surface := MeshInstance3D.new()
	var material := ShaderMaterial.new()
	material.shader = shader
	surface.mesh = commit()
	surface.material_override = material
	host.add_child(surface)
	if solid:
		surface.create_trimesh_collision()
