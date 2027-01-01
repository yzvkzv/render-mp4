extends Node3D
# Uji mesin Godot 4.8: dunia 3D low-poly + kamera bergerak + subtitle.
# Semua adegan dibangun dari kode supaya mudah dipakai ulang untuk film berikutnya.

const DURASI := 10.0
var t := 0.0
var kamera: Camera3D
var karakter: Node3D
var lengan_kanan: Node3D
var lengan_kiri: Node3D
var kaki_kanan: Node3D
var kaki_kiri: Node3D
var label_sub: Label
var label_judul: Label

const SUBTITLE := [
	[0.0, 2.5, "Halo! Ini mesin Godot kita."],
	[2.5, 5.0, "Dunia 3D low-poly, kamera bergerak."],
	[5.0, 7.5, "Bayangannya bersih, tanpa bayang-bayang."],
	[7.5, 10.0, "Siap untuk film berikutnya!"],
]

func bahan(warna: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = warna
	m.roughness = 0.9
	return m

func kotak(induk: Node3D, pos: Vector3, ukuran: Vector3, warna: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = ukuran
	mesh.material = bahan(warna)
	mi.mesh = mesh
	mi.position = pos
	induk.add_child(mi)
	return mi

func bola(induk: Node3D, pos: Vector3, r: float, warna: Color, skala := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 18
	mesh.rings = 12
	mesh.material = bahan(warna)
	mi.mesh = mesh
	mi.position = pos
	mi.scale = skala
	induk.add_child(mi)
	return mi

func silinder(induk: Node3D, pos: Vector3, r_atas: float, r_bawah: float, tinggi: float, warna: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_atas
	mesh.bottom_radius = r_bawah
	mesh.height = tinggi
	mesh.radial_segments = 14
	mesh.material = bahan(warna)
	mi.mesh = mesh
	mi.position = pos
	induk.add_child(mi)
	return mi

func pohon(pos: Vector3, skala: float, kerucut: bool) -> void:
	var p := Node3D.new()
	p.position = pos
	add_child(p)
	silinder(p, Vector3(0, 0.5 * skala, 0), 0.14 * skala, 0.2 * skala, 1.0 * skala, Color(0.45, 0.3, 0.18))
	if kerucut:
		silinder(p, Vector3(0, 1.7 * skala, 0), 0.02, 0.95 * skala, 1.8 * skala, Color(0.16, 0.5, 0.25))
		silinder(p, Vector3(0, 2.5 * skala, 0), 0.02, 0.65 * skala, 1.3 * skala, Color(0.2, 0.58, 0.28))
	else:
		bola(p, Vector3(0, 1.9 * skala, 0), 0.95 * skala, Color(0.3, 0.68, 0.3))
		bola(p, Vector3(0.55 * skala, 1.5 * skala, 0.2), 0.6 * skala, Color(0.36, 0.74, 0.32))

func rumah(pos: Vector3) -> void:
	var r := Node3D.new()
	r.position = pos
	add_child(r)
	kotak(r, Vector3(0, 1.1, 0), Vector3(3.4, 2.2, 2.8), Color(0.98, 0.9, 0.75))
	# Atap prisma segitiga
	var atap := MeshInstance3D.new()
	var prisma := PrismMesh.new()
	prisma.size = Vector3(4.0, 1.5, 3.4)
	prisma.left_to_right = 0.5
	prisma.material = bahan(Color(0.82, 0.32, 0.24))
	atap.mesh = prisma
	atap.position = Vector3(0, 2.95, 0)
	r.add_child(atap)
	kotak(r, Vector3(-0.8, 0.75, 1.43), Vector3(0.8, 1.5, 0.08), Color(0.45, 0.28, 0.16)) # pintu
	kotak(r, Vector3(0.9, 1.35, 1.43), Vector3(0.9, 0.9, 0.08), Color(0.65, 0.85, 0.95)) # jendela
	kotak(r, Vector3(0.9, 1.35, 1.48), Vector3(0.08, 0.9, 0.04), Color(0.98, 0.98, 0.98))
	kotak(r, Vector3(0.9, 1.35, 1.48), Vector3(0.9, 0.08, 0.04), Color(0.98, 0.98, 0.98))
	kotak(r, Vector3(0, 0.12, 1.9), Vector3(3.8, 0.24, 1.0), Color(0.75, 0.62, 0.45)) # teras

func buat_karakter() -> void:
	karakter = Node3D.new()
	add_child(karakter)
	var biru := Color(0.15, 0.4, 0.9)
	var kulit := Color(0.95, 0.76, 0.58)
	kotak(karakter, Vector3(0, 1.15, 0), Vector3(0.72, 0.85, 0.45), biru) # badan
	bola(karakter, Vector3(0, 1.95, 0), 0.42, kulit) # kepala
	bola(karakter, Vector3(0, 2.12, -0.06), 0.44, Color(0.16, 0.1, 0.08), Vector3(1, 0.72, 1)) # rambut
	bola(karakter, Vector3(-0.15, 1.98, 0.38), 0.055, Color(0.1, 0.08, 0.08)) # mata
	bola(karakter, Vector3(0.15, 1.98, 0.38), 0.055, Color(0.1, 0.08, 0.08))
	for sisi in [-1.0, 1.0]:
		var lengan := Node3D.new()
		lengan.position = Vector3(0.46 * sisi, 1.45, 0)
		karakter.add_child(lengan)
		kotak(lengan, Vector3(0, -0.32, 0), Vector3(0.2, 0.68, 0.22), biru)
		bola(lengan, Vector3(0, -0.72, 0), 0.13, kulit)
		var kaki := Node3D.new()
		kaki.position = Vector3(0.2 * sisi, 0.75, 0)
		karakter.add_child(kaki)
		kotak(kaki, Vector3(0, -0.34, 0), Vector3(0.26, 0.7, 0.3), Color(0.2, 0.22, 0.35))
		kotak(kaki, Vector3(0, -0.72, 0.08), Vector3(0.28, 0.14, 0.46), Color(0.25, 0.16, 0.1))
		if sisi > 0:
			lengan_kanan = lengan
			kaki_kanan = kaki
		else:
			lengan_kiri = lengan
			kaki_kiri = kaki

func _ready() -> void:
	# Lingkungan: langit biru + cahaya ambient lembut
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.53, 0.78, 0.95)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.85, 1.0)
	e.ambient_light_energy = 0.55
	env.environment = e
	add_child(env)

	# Matahari dengan bayangan bersih (bias diatur supaya tidak ada bayang-bayang ganda)
	var matahari := DirectionalLight3D.new()
	matahari.rotation_degrees = Vector3(-52, -38, 0)
	matahari.light_energy = 1.15
	matahari.shadow_enabled = true
	matahari.shadow_bias = 0.06
	matahari.shadow_normal_bias = 0.06
	matahari.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	matahari.directional_shadow_max_distance = 60.0
	add_child(matahari)

	# Tanah pulau diorama + jalan
	kotak(self, Vector3(0, -0.55, 0), Vector3(18, 1.1, 15), Color(0.42, 0.75, 0.35))
	kotak(self, Vector3(0, -1.6, 0), Vector3(15.5, 1.2, 12.5), Color(0.55, 0.4, 0.26))
	kotak(self, Vector3(0.4, 0.03, 2.6), Vector3(2.2, 0.06, 9.5), Color(0.88, 0.78, 0.58))
	for i in range(7):
		kotak(self, Vector3(0.4, 0.07, -1.2 + i * 1.35), Vector3(0.28, 0.03, 0.7), Color(0.98, 0.98, 0.98))

	rumah(Vector3(-3.4, 0, -2.6))
	pohon(Vector3(4.6, 0, -3.4), 1.25, true)
	pohon(Vector3(-6.2, 0, 1.8), 1.0, false)
	pohon(Vector3(6.0, 0, 0.8), 0.9, false)
	pohon(Vector3(3.2, 0, -5.2), 0.85, true)
	pohon(Vector3(-1.8, 0, -5.6), 0.75, false)
	# Pagar + bunga + awan
	for i in range(9):
		kotak(self, Vector3(-6.4 + i * 0.85, 0.4, 4.6), Vector3(0.14, 0.8, 0.14), Color(0.72, 0.55, 0.36))
	kotak(self, Vector3(-3.0, 0.58, 4.6), Vector3(7.0, 0.12, 0.1), Color(0.78, 0.62, 0.42))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(26):
		var x := rng.randf_range(-8.0, 8.0)
		var z := rng.randf_range(-6.5, 6.5)
		if absf(x - 0.4) < 1.4:
			continue
		bola(self, Vector3(x, 0.14, z), 0.11, [Color(0.95, 0.4, 0.5), Color(0.98, 0.85, 0.3), Color(0.98, 0.98, 0.98)][i % 3])
	for pos in [Vector3(-6, 7.5, -8), Vector3(4, 8.5, -10), Vector3(8, 6.8, -6)]:
		bola(self, pos, 1.1, Color(1, 1, 1), Vector3(1.6, 0.55, 1))
		bola(self, pos + Vector3(1.2, -0.15, 0), 0.8, Color(1, 1, 1), Vector3(1.5, 0.5, 1))

	buat_karakter()

	kamera = Camera3D.new()
	kamera.fov = 55.0
	add_child(kamera)

	# Subtitle + judul (CanvasLayer 2D di atas dunia 3D)
	var lapisan := CanvasLayer.new()
	add_child(lapisan)
	label_judul = Label.new()
	label_judul.text = "MESIN GODOT"
	label_judul.add_theme_font_size_override("font_size", 54)
	label_judul.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	label_judul.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label_judul.add_theme_constant_override("shadow_offset_x", 3)
	label_judul.add_theme_constant_override("shadow_offset_y", 3)
	label_judul.position = Vector2(0, 70)
	label_judul.size = Vector2(720, 80)
	label_judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lapisan.add_child(label_judul)

	label_sub = Label.new()
	label_sub.add_theme_font_size_override("font_size", 42)
	label_sub.add_theme_color_override("font_color", Color.WHITE)
	label_sub.add_theme_color_override("font_outline_color", Color.BLACK)
	label_sub.add_theme_constant_override("outline_size", 12)
	label_sub.position = Vector2(30, 1080)
	label_sub.size = Vector2(660, 140)
	label_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lapisan.add_child(label_sub)

func _process(delta: float) -> void:
	t += delta
	if t >= DURASI:
		get_tree().quit()
		return
	# Karakter berjalan di jalan menuju kamera, lalu melambai di akhir
	var maju := clampf(t / 7.0, 0.0, 1.0)
	var z := lerpf(-1.6, 3.4, maju)
	var ayun := sin(t * 7.0) * (1.0 - clampf((t - 7.0) / 0.6, 0.0, 1.0))
	karakter.position = Vector3(0.4, absf(sin(t * 7.0)) * 0.07 * (1.0 - maju * 0.0) * clampf(7.0 - t, 0.0, 1.0), z)
	kaki_kanan.rotation.x = ayun * 0.55
	kaki_kiri.rotation.x = -ayun * 0.55
	lengan_kiri.rotation.x = -ayun * 0.45
	if t < 7.0:
		lengan_kanan.rotation.x = ayun * 0.45
		lengan_kanan.rotation.z = 0.0
	else:
		# Melambai
		lengan_kanan.rotation.z = -2.5 + sin(t * 9.0) * 0.35
		lengan_kanan.rotation.x = 0.0
	# Kamera: orbit halus sambil mendekat (shot sedang, bukan lebar)
	var sudut := lerpf(-0.55, 0.35, t / DURASI)
	var jarak := lerpf(16.5, 11.5, t / DURASI)
	var target := Vector3(0.2, 1.6, 0.6)
	kamera.position = target + Vector3(sin(sudut) * jarak, 6.2 - t * 0.18, cos(sudut) * jarak)
	kamera.look_at(target, Vector3.UP)
	# Subtitle karaoke sederhana: teks berganti per kalimat
	for s in SUBTITLE:
		if t >= s[0] and t < s[1]:
			label_sub.text = s[2]
	label_judul.visible = t < 2.5
