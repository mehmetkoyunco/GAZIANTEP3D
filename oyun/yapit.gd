class_name Yapit
extends Node3D
## Fotograflardan olculup ayrica modellenmis tek yapi (araclar/9_cami.py). Yakindan da uzaktan da hep bu model gorunur.
## Carpismasi sehir parcasinin duvar cizgilerindedir.

var _d: PackedByteArray
var _yer: Dictionary


func kur(d: Dunya, ad: String) -> void:
	name = ad
	_d = FileAccess.get_file_as_bytes(Dunya.V + ad + ".bin")
	var J: Dictionary = d._json(ad + ".json")
	_yer = J.yer
	_ag("tas", d.kale.tas_mat, 0.0)
	_ag("yakin", d.kale.tas_mat, 140.0) # parmaklik ve dogramalar
	_ag("cati", d.malz.cati, 0.0)
	_d = PackedByteArray()
	if J.has("agac"):
		d.kale._bitkiler(d, J.agac)


func _al(ad: String) -> PackedByteArray:
	return _d.slice(int(_yer[ad][0]), int(_yer[ad][0] + _yer[ad][1]))


func _ag(ad: String, m: Material, uzak: float) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _al(ad + "_p").to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = _al(ad + "_n").to_vector3_array()
	a[Mesh.ARRAY_TEX_UV] = _al(ad + "_u").to_vector2_array()
	a[Mesh.ARRAY_CUSTOM1] = _al(ad + "_c")
	a[Mesh.ARRAY_INDEX] = _al(ad + "_t").to_int32_array()
	var f := Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	if _yer.has(ad + "_k"):
		a[Mesh.ARRAY_CUSTOM0] = _al(ad + "_k")
		f |= Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, f)
	me.surface_set_material(0, m)
	var o := MeshInstance3D.new()
	o.mesh = me
	o.visibility_range_end = uzak
	add_child(o)
