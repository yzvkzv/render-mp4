extends Node3D
# Pantai Raka dan Sinta — eksperimen Godot 1 menit, visual only.
# Semua gerakan fungsi waktu absolut t, jadi render per segmen menyambung mulus.
# Segmen: -- --mulai=0 --akhir=10  (tanpa argumen: 0..60)

const DURASI := 60.0
var t := 0.0
var akhir := DURASI

var kamera: Camera3D
var matahari_cahaya: DirectionalLight3D
var lingkungan: Environment
var bola_matahari: MeshInstance3D
var buih: Array = []
var ombak_baris: Array = []
var daun_kelapa: Array = []
var burung: Array = []
var perahu: Node3D
var kilau: Array = []
var raka: Dictionary
var sinta: Dictionary

func bahan(warna: Color, emisi := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = warna
	m.roughness = 0.92
	if warna.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emisi > 0.0:
		m.emission_enabled = true
		m.emission = warna
		m.emission_energy_multiplier = emisi
	return m

func kotak(induk: Node3D, pos: Vector3, ukuran: Vector3, warna: Color, rot := Vector3.ZERO, emisi := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = ukuran
	mesh.material = bahan(warna, emisi)
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	induk.add_child(mi)
	return mi

func bola(induk: Node3D, pos: Vector3, r: float, warna: Color, skala := Vector3.ONE, emisi := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 20
	mesh.rings = 14
	mesh.material = bahan(warna, emisi)
	mi.mesh = mesh
	mi.position = pos
	mi.scale = skala
	induk.add_child(mi)
	return mi

func silinder(induk: Node3D, pos: Vector3, r_atas: float, r_bawah: float, tinggi: float, warna: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_atas
	mesh.bottom_radius = r_bawah
	mesh.height = tinggi
	mesh.radial_segments = 16
	mesh.material = bahan(warna)
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	induk.add_child(mi)
	return mi

func kerucut(induk: Node3D, pos: Vector3, r: float, tinggi: float, warna: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	return silinder(induk, pos, 0.02, r, tinggi, warna, rot)

func halus(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

func antara(a: float, b: float, x: float) -> float:
	return lerpf(a, b, halus(x))

# ---------- pemandangan ----------
func kelapa(pos: Vector3, skala: float, miring: float) -> void:
	var p := Node3D.new()
	p.position = pos
	add_child(p)
	# Batang mengikuti kurva kuadrat halus: banyak segmen pendek yang
	# berpusat tepat di garis kurva dan searah garis singgungnya, jadi
	# lengkungannya wajar dan tidak terlihat patah/zigzag.
	var tinggi_batang := 6.1 * skala
	var lengkung := 1.05 * skala
	var jumlah_segmen := 18
	var titik_sebelum := Vector3.ZERO
	for i in range(1, jumlah_segmen + 1):
		var u := float(i) / float(jumlah_segmen)
		var titik := Vector3(miring * lengkung * u * u, tinggi_batang * u, 0)
		var arah := titik - titik_sebelum
		var u_tengah := (float(i) - 0.5) / float(jumlah_segmen)
		var r_bawah := lerpf(0.19, 0.125, u_tengah) * skala
		var r_atas := lerpf(0.19, 0.125, u) * skala
		var seg := silinder(p, (titik + titik_sebelum) * 0.5, r_atas, r_bawah, arah.length() * 1.35, Color(0.52, 0.38, 0.24))
		seg.rotation.z = -atan2(arah.x, arah.y)
		titik_sebelum = titik
	var mahkota := Node3D.new()
	mahkota.position = titik_sebelum + Vector3(0, 0.25 * skala, 0)
	p.add_child(mahkota)
	for i in range(9):
		var sudut := TAU * float(i) / 9.0
		var daun := Node3D.new()
		daun.rotation.y = sudut
		mahkota.add_child(daun)
		var helai := kotak(daun, Vector3(1.05 * skala, 0.3 * skala, 0), Vector3(2.2 * skala, 0.09 * skala, 0.58 * skala), Color(0.2, 0.62, 0.32) if i % 2 == 0 else Color(0.28, 0.72, 0.36))
		helai.rotation.z = -0.3
		var ujung := kotak(daun, Vector3(1.95 * skala, -0.12 * skala, 0), Vector3(1.0 * skala, 0.08 * skala, 0.42 * skala), Color(0.24, 0.68, 0.34))
		ujung.rotation.z = -0.72
		daun_kelapa.append([daun, sudut])
	for d in [Vector3(0.22, -0.22, 0.12), Vector3(-0.2, -0.26, -0.08), Vector3(0.02, -0.3, 0.26)]:
		bola(mahkota, d * skala, 0.21 * skala, Color(0.42, 0.62, 0.22))

func awan(pos: Vector3, skala: float, warna: Color) -> void:
	var a := Node3D.new()
	a.position = pos
	add_child(a)
	bola(a, Vector3.ZERO, 1.0 * skala, warna, Vector3(1.7, 0.5, 0.8), 0.45)
	bola(a, Vector3(1.1 * skala, 0.18 * skala, 0), 0.75 * skala, warna, Vector3(1.5, 0.55, 0.8), 0.45)
	bola(a, Vector3(-1.15 * skala, 0.1 * skala, 0), 0.7 * skala, warna, Vector3(1.4, 0.5, 0.8), 0.45)

func buat_perahu() -> void:
	perahu = Node3D.new()
	perahu.position = Vector3(-7.5, 0.18, -17.0)
	add_child(perahu)
	kotak(perahu, Vector3(0, 0.25, 0), Vector3(2.6, 0.55, 0.8), Color(0.55, 0.3, 0.18))
	kotak(perahu, Vector3(1.45, 0.45, 0), Vector3(0.7, 0.4, 0.65), Color(0.62, 0.35, 0.2), Vector3(0, 0, 0.5))
	silinder(perahu, Vector3(-0.1, 1.7, 0), 0.05, 0.07, 2.9, Color(0.4, 0.27, 0.16))
	var layar := MeshInstance3D.new()
	var prisma := PrismMesh.new()
	prisma.size = Vector3(1.7, 2.3, 0.08)
	prisma.left_to_right = 0.06
	prisma.material = bahan(Color(1.0, 0.97, 0.9))
	layar.mesh = prisma
	layar.position = Vector3(0.72, 1.75, 0)
	perahu.add_child(layar)
	kotak(perahu, Vector3(-0.75, 1.45, 0), Vector3(1.0, 1.5, 0.06), Color(0.95, 0.55, 0.4), Vector3(0, 0, 0.28))

func buat_karakter(perempuan: bool, warna_baju: Color, warna_bawah: Color) -> Dictionary:
	var akar := Node3D.new()
	add_child(akar)
	var kulit := Color(0.96, 0.76, 0.57)
	var rambut_warna := Color(0.13, 0.08, 0.06)
	var badan := Node3D.new()
	akar.add_child(badan)
	if perempuan:
		# Gaun kerucut lembut + dada
		kerucut(badan, Vector3(0, 0.92, 0), 0.52, 1.05, warna_baju)
		silinder(badan, Vector3(0, 1.42, 0), 0.3, 0.36, 0.55, warna_baju)
		kotak(badan, Vector3(0, 1.18, 0), Vector3(0.66, 0.12, 0.5), Color(1, 0.9, 0.55))
	else:
		kotak(badan, Vector3(0, 1.22, 0), Vector3(0.74, 0.9, 0.46), warna_baju)
		kotak(badan, Vector3(0, 1.28, 0.24), Vector3(0.5, 0.55, 0.03), Color(1, 1, 1, 0.85))
	var kepala := Node3D.new()
	kepala.position = Vector3(0, 1.92, 0)
	badan.add_child(kepala)
	bola(kepala, Vector3.ZERO, 0.42, kulit)
	bola(kepala, Vector3(0, 0.17, -0.07), 0.44, rambut_warna, Vector3(1.02, 0.72, 1.02))
	if perempuan:
		bola(kepala, Vector3(0, -0.42, -0.3), 0.4, rambut_warna, Vector3(0.92, 1.55, 0.62))
		bola(kepala, Vector3(0.34, 0.34, 0.18), 0.13, Color(1, 0.55, 0.65)) # bunga rambut
		bola(kepala, Vector3(0.34, 0.34, 0.3), 0.06, Color(1, 0.9, 0.4))
	bola(kepala, Vector3(-0.15, 0.02, 0.39), 0.055, Color(0.08, 0.06, 0.06))
	bola(kepala, Vector3(0.15, 0.02, 0.39), 0.055, Color(0.08, 0.06, 0.06))
	bola(kepala, Vector3(-0.26, -0.13, 0.34), 0.09, Color(1, 0.62, 0.6, 0.75), Vector3(1, 0.6, 0.4))
	bola(kepala, Vector3(0.26, -0.13, 0.34), 0.09, Color(1, 0.62, 0.6, 0.75), Vector3(1, 0.6, 0.4))
	bola(kepala, Vector3(0, -0.16, 0.4), 0.07, Color(0.72, 0.3, 0.28), Vector3(1.5, 0.45, 0.35))
	var hasil := {"akar": akar, "badan": badan, "kepala": kepala}
	for sisi in [-1.0, 1.0]:
		var lengan := Node3D.new()
		lengan.position = Vector3(0.47 * sisi, 1.52, 0)
		badan.add_child(lengan)
		kotak(lengan, Vector3(0, -0.3, 0), Vector3(0.2, 0.62, 0.22), warna_baju)
		bola(lengan, Vector3(0, -0.68, 0), 0.13, kulit)
		var kaki := Node3D.new()
		kaki.position = Vector3(0.2 * sisi, 0.78, 0)
		akar.add_child(kaki)
		kotak(kaki, Vector3(0, -0.33, 0), Vector3(0.25, 0.68, 0.29), warna_bawah if not perempuan else kulit)
		kotak(kaki, Vector3(0, -0.72, 0.1), Vector3(0.27, 0.13, 0.46), kulit) # kaki telanjang di pasir
		var nama := "kanan" if sisi > 0 else "kiri"
		hasil["lengan_" + nama] = lengan
		hasil["kaki_" + nama] = kaki
	return hasil

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mulai="):
			t = arg.trim_prefix("--mulai=").to_float()
		elif arg.begins_with("--akhir="):
			akhir = arg.trim_prefix("--akhir=").to_float()

	lingkungan = Environment.new()
	lingkungan.background_mode = Environment.BG_COLOR
	lingkungan.background_color = Color(0.98, 0.72, 0.52)
	lingkungan.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lingkungan.ambient_light_color = Color(1.0, 0.82, 0.68)
	lingkungan.ambient_light_energy = 0.88
	var env := WorldEnvironment.new()
	env.environment = lingkungan
	add_child(env)

	matahari_cahaya = DirectionalLight3D.new()
	matahari_cahaya.rotation_degrees = Vector3(-34, 168, 0)
	matahari_cahaya.light_color = Color(1.0, 0.78, 0.55)
	matahari_cahaya.light_energy = 1.25
	matahari_cahaya.shadow_enabled = true
	matahari_cahaya.shadow_bias = 0.06
	matahari_cahaya.shadow_normal_bias = 0.06
	matahari_cahaya.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	matahari_cahaya.directional_shadow_max_distance = 70.0
	add_child(matahari_cahaya)

	# Langit berlapis + matahari sore di atas laut
	kotak(self, Vector3(0, 13.5, -34), Vector3(90, 15, 0.5), Color(0.62, 0.8, 0.97), Vector3.ZERO, 0.55)
	kotak(self, Vector3(0, 7.2, -33.8), Vector3(90, 7.5, 0.5), Color(1.0, 0.8, 0.6), Vector3.ZERO, 0.5)
	kotak(self, Vector3(0, 3.4, -33.6), Vector3(90, 3.2, 0.5), Color(1.0, 0.66, 0.48), Vector3.ZERO, 0.5)
	bola_matahari = bola(self, Vector3(2.5, 4.6, -32.5), 2.1, Color(1.0, 0.82, 0.42), Vector3.ONE, 1.6)
	bola(self, Vector3(2.5, 4.6, -32.8), 2.9, Color(1.0, 0.72, 0.4, 0.35), Vector3.ONE, 0.8)
	awan(Vector3(-10, 10.5, -30), 1.5, Color(1, 0.9, 0.86))
	awan(Vector3(9, 12, -31), 1.9, Color(1, 0.86, 0.82))
	awan(Vector3(-3, 14, -32), 1.3, Color(1, 0.94, 0.9))
	awan(Vector3(15, 8.6, -29), 1.1, Color(1, 0.82, 0.78))

	# Pulau jauh + bukit
	bola(self, Vector3(-17, -0.4, -29), 4.2, Color(0.32, 0.55, 0.48), Vector3(1.7, 0.55, 0.7))
	bola(self, Vector3(18, -0.6, -30), 4.8, Color(0.38, 0.58, 0.5), Vector3(1.8, 0.5, 0.7))

	# Laut berlapis warna + kilau matahari
	kotak(self, Vector3(0, -0.32, -17), Vector3(80, 0.5, 30), Color(0.1, 0.62, 0.72))
	kotak(self, Vector3(0, -0.24, -9.5), Vector3(80, 0.42, 7), Color(0.16, 0.74, 0.78))
	kotak(self, Vector3(0, -0.18, -4.6), Vector3(80, 0.36, 4.2), Color(0.35, 0.85, 0.84))
	for i in range(26):
		var rng := RandomNumberGenerator.new()
		rng.seed = 100 + i
		var k := kotak(self, Vector3(2.5 + rng.randf_range(-2.6, 2.6), 0.02, -6.0 - i * 0.85), Vector3(rng.randf_range(0.7, 1.9), 0.03, 0.12), Color(1, 0.82, 0.45, 0.8))
		kilau.append([k, k.position.x, rng.randf_range(0.0, TAU)])
	# Baris ombak jauh + buih tepi yang datang-pergi
	for i in range(5):
		for j in range(7):
			var b := kotak(self, Vector3(-15.0 + j * 5.0 + (i % 2) * 2.2, 0.03, -8.5 - i * 3.4), Vector3(3.1, 0.05, 0.3), Color(1, 1, 1, 0.42))
			ombak_baris.append([b, -8.5 - i * 3.4, float(i) * 1.3 + j * 0.7, b.position.x])
	for i in range(3):
		var f := kotak(self, Vector3(0, 0.06, -2.6), Vector3(70, 0.06, 0.55 - i * 0.12), Color(1, 1, 1, 0.88 - i * 0.22))
		buih.append([f, float(i) / 3.0])

	# Pasir + pasir basah + gundukan
	kotak(self, Vector3(0, -0.28, 5.5), Vector3(80, 0.55, 17), Color(0.97, 0.85, 0.62))
	kotak(self, Vector3(0, -0.16, -1.7), Vector3(80, 0.34, 3.4), Color(0.93, 0.76, 0.55))
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 42
	for i in range(34):
		var x := rng2.randf_range(-13.0, 13.0)
		var z := rng2.randf_range(0.5, 10.0)
		if absf(x) < 2.6 and z < 6.0:
			continue
		bola(self, Vector3(x, -0.08, z), rng2.randf_range(0.35, 0.9), Color(0.98, 0.87, 0.66), Vector3(1.6, 0.32, 1.1))
	# Kerang, bintang laut, batu, rumput pantai
	for i in range(22):
		var x := rng2.randf_range(-8.0, 8.0)
		var z := rng2.randf_range(-0.6, 7.5)
		bola(self, Vector3(x, 0.05, z), 0.11, [Color(1, 0.85, 0.8), Color(1, 0.95, 0.88), Color(0.95, 0.7, 0.62)][i % 3], Vector3(1.2, 0.45, 1))
	for pos in [Vector3(-2.9, 0.06, 1.4), Vector3(3.4, 0.06, 3.1), Vector3(-4.6, 0.06, 4.8)]:
		for i in range(5):
			var a := TAU * float(i) / 5.0
			kotak(self, pos + Vector3(cos(a) * 0.2, 0, sin(a) * 0.2), Vector3(0.42, 0.07, 0.16), Color(0.98, 0.55, 0.32), Vector3(0, -a, 0))
	for pos in [Vector3(-6.4, 0.15, -0.8), Vector3(6.8, 0.2, 0.6), Vector3(8.2, 0.12, 3.6), Vector3(-8.0, 0.18, 3.2)]:
		bola(self, pos, 0.75, Color(0.62, 0.6, 0.58), Vector3(1.3, 0.62, 1))
	for i in range(18):
		var x := rng2.randf_range(-11.0, 11.0)
		var z := rng2.randf_range(7.5, 11.0)
		if absf(x) < 4.5:
			continue
		for j in range(3):
			kerucut(self, Vector3(x + j * 0.14 - 0.14, 0.32, z), 0.07, 0.7, Color(0.35, 0.68, 0.36), Vector3(rng2.randf_range(-0.25, 0.25), 0, rng2.randf_range(-0.3, 0.3)))

	kelapa(Vector3(-4.7, 0, 2.6), 0.88, 1.0)
	kelapa(Vector3(5.0, 0, 1.8), 0.8, -1.0)
	kelapa(Vector3(-7.6, 0, 7.5), 1.05, 1.0)
	kelapa(Vector3(8.0, 0, 8.0), 0.98, -1.0)
	kelapa(Vector3(-11.5, 0, -0.5), 0.85, 1.0)

	# Tikar + payung + keranjang piknik
	var tikar := Node3D.new()
	tikar.position = Vector3(0, 0.04, 3.6)
	add_child(tikar)
	for i in range(6):
		kotak(tikar, Vector3(-1.25 + i * 0.5, 0, 0), Vector3(0.48, 0.05, 2.3), Color(0.95, 0.45, 0.42) if i % 2 == 0 else Color(1, 0.95, 0.86))
	silinder(self, Vector3(-2.75, 1.25, 4.7), 0.045, 0.055, 2.7, Color(0.75, 0.6, 0.42), Vector3(0.1, 0, 0.16))
	kerucut(self, Vector3(-2.98, 2.72, 4.84), 1.5, 0.72, Color(0.96, 0.5, 0.44))
	kerucut(self, Vector3(-2.98, 2.86, 4.84), 1.06, 0.55, Color(1, 0.94, 0.85))
	bola(self, Vector3(-2.98, 3.18, 4.84), 0.11, Color(0.96, 0.42, 0.4))
	kotak(self, Vector3(2.95, 0.24, 5.3), Vector3(0.68, 0.44, 0.5), Color(0.78, 0.58, 0.36))
	kotak(self, Vector3(2.95, 0.5, 5.3), Vector3(0.72, 0.1, 0.54), Color(0.66, 0.47, 0.28))
	bola(self, Vector3(1.95, 0.15, 4.0), 0.16, Color(0.98, 0.55, 0.2))
	bola(self, Vector3(2.6, 0.15, 4.1), 0.16, Color(0.55, 0.78, 0.3))

	buat_perahu()
	# Burung camar: dua sayap melengkung
	for i in range(5):
		var b := Node3D.new()
		add_child(b)
		var sayap_k := kotak(b, Vector3(-0.42, 0, 0), Vector3(0.85, 0.05, 0.2), Color(0.25, 0.28, 0.38))
		var sayap_ka := kotak(b, Vector3(0.42, 0, 0), Vector3(0.85, 0.05, 0.2), Color(0.25, 0.28, 0.38))
		burung.append([b, sayap_k, sayap_ka, float(i) * 7.3, 8.6 + i * 0.9])

	raka = buat_karakter(false, Color(0.16, 0.45, 0.88), Color(0.22, 0.26, 0.42))
	sinta = buat_karakter(true, Color(0.97, 0.45, 0.58), Color(0.97, 0.45, 0.58))

	kamera = Camera3D.new()
	kamera.fov = 52.0
	add_child(kamera)
	_perbarui()

# Pose: [y akar, miring badan x, kepala z, lengan kiri xyz, lengan kanan xyz, kaki kiri x, kaki kanan x]
func terapkan_pose(k: Dictionary, p: Array) -> void:
	(k["akar"] as Node3D).position.y = p[0]
	(k["badan"] as Node3D).rotation.x = p[1]
	(k["kepala"] as Node3D).rotation.z = p[2]
	(k["lengan_kiri"] as Node3D).rotation = p[3]
	(k["lengan_kanan"] as Node3D).rotation = p[4]
	(k["kaki_kiri"] as Node3D).rotation.x = p[5]
	(k["kaki_kanan"] as Node3D).rotation.x = p[6]

func campur_pose(a: Array, b: Array, x: float) -> Array:
	var s := halus(x)
	return [lerpf(a[0], b[0], s), lerpf(a[1], b[1], s), lerpf(a[2], b[2], s),
		(a[3] as Vector3).lerp(b[3], s), (a[4] as Vector3).lerp(b[4], s),
		lerpf(a[5], b[5], s), lerpf(a[6], b[6], s)]

func pose_jalan(fase: float, sisi_dalam: float) -> Array:
	var ayun := sin(fase)
	# Lengan dalam bergandengan (diam miring ke tengah), lengan luar berayun
	var dalam := Vector3(0.12, 0, sisi_dalam * 0.55)
	var luar := Vector3(-ayun * 0.5, 0, -sisi_dalam * 0.12)
	var kiri := dalam if sisi_dalam < 0 else luar
	var kanan := dalam if sisi_dalam > 0 else luar
	return [absf(cos(fase)) * 0.07, 0.05, sin(fase * 0.5) * 0.04, kiri, kanan, ayun * 0.6, -ayun * 0.6]

func pose_duduk(lean: float, sisi_dalam: float, tunjuk: float) -> Array:
	var dalam := Vector3(0.25, 0, sisi_dalam * 0.5)
	var luar := Vector3(-2.5 * tunjuk + 0.55 * (1.0 - tunjuk), 0, -sisi_dalam * (0.35 + 0.5 * tunjuk))
	var kiri := dalam if sisi_dalam < 0 else luar
	var kanan := dalam if sisi_dalam > 0 else luar
	return [-0.6, -0.08, lean, kiri, kanan, -1.45, -1.38]

func pose_berdiri(sisi_dalam: float, lompat: float, fase: float) -> Array:
	var dalam := Vector3(0.1, 0, sisi_dalam * (0.55 + lompat * 0.5))
	var luar := Vector3(sin(fase) * 0.25 - lompat * 1.9, 0, -sisi_dalam * (0.15 + lompat * 0.9))
	var kiri := dalam if sisi_dalam < 0 else luar
	var kanan := dalam if sisi_dalam > 0 else luar
	return [lompat * 0.42, -0.04, sin(fase * 0.7) * 0.05, kiri, kanan, lompat * 0.5, -lompat * 0.35]

func _process(delta: float) -> void:
	t += delta
	if t >= akhir:
		get_tree().quit()
		return
	_perbarui()

func _perbarui() -> void:
	# --- lingkungan hidup ---
	var sore := halus(t / DURASI)
	bola_matahari.position.y = lerpf(4.9, 2.7, sore)
	lingkungan.background_color = Color(0.98, 0.74, 0.54).lerp(Color(0.96, 0.58, 0.46), sore)
	matahari_cahaya.light_energy = lerpf(1.3, 1.05, sore)
	for item in buih:
		var f: MeshInstance3D = item[0]
		var siklus: float = fmod(t / 5.2 + item[1], 1.0)
		f.position.z = lerpf(-3.4, -0.55, halus(siklus))
		f.scale.x = 1.0
		var m := (f.mesh as BoxMesh).material as StandardMaterial3D
		var alfa := sin(siklus * PI) * 0.9
		m.albedo_color.a = alfa
	for item in ombak_baris:
		(item[0] as MeshInstance3D).position.z = item[1] + sin(t * 0.55 + item[2]) * 0.55
		(item[0] as MeshInstance3D).position.x = item[3] + sin(t * 0.22 + item[2]) * 0.8
	for item in kilau:
		var k: MeshInstance3D = item[0]
		k.position.x = item[1] + sin(t * 1.7 + item[2]) * 0.35
		k.scale.x = 0.75 + 0.45 * sin(t * 2.6 + item[2])
	for item in daun_kelapa:
		(item[0] as Node3D).rotation.z = sin(t * 1.15 + item[1] * 2.0) * 0.055
	perahu.position.x = lerpf(-8.5, 6.5, t / DURASI)
	perahu.position.y = 0.18 + sin(t * 0.9) * 0.13
	perahu.rotation.z = sin(t * 0.75) * 0.045
	perahu.rotation.x = sin(t * 0.6 + 1.0) * 0.03
	for item in burung:
		var b: Node3D = item[0]
		var lintas: float = fmod(t * 0.55 + item[3], 34.0) - 17.0
		b.position = Vector3(lintas, item[4] + sin(t * 1.3 + item[3]) * 0.35, -19.0 - fmod(item[3], 5.0))
		var kepak := sin(t * 7.0 + item[3]) * 0.55
		(item[1] as MeshInstance3D).rotation.z = kepak
		(item[2] as MeshInstance3D).rotation.z = -kepak

	# --- koreografi Raka & Sinta ---
	# Babak 1 (0-15) berjalan bergandengan di tepi air menuju tikar
	# Babak 2 (15-30) duduk di tikar, Raka menunjuk perahu/burung
	# Babak 3 (30-45) berdiri di buih, tertawa melompat kecil
	# Babak 4 (45-60) duduk lagi menatap matahari terbenam, kepala bersandar
	var fase := t * 5.6
	var pos_r: Vector3
	var pos_s: Vector3
	var hadap_r: float
	var hadap_s: float
	var pose_r: Array
	var pose_s: Array
	if t < 15.0:
		var x := halus(t / 15.0)
		pos_r = Vector3(lerpf(-4.6, -0.62, x), 0, lerpf(-0.4, 3.55, x))
		pos_s = Vector3(lerpf(-3.35, 0.62, x), 0, lerpf(-0.55, 3.55, x))
		hadap_r = lerpf(0.9, PI, halus((t - 11.0) / 4.0))
		hadap_s = hadap_r
		pose_r = pose_jalan(fase, 1.0)
		pose_s = pose_jalan(fase + 0.25, -1.0)
		if t > 13.2:
			var d := (t - 13.2) / 1.8
			pose_r = campur_pose(pose_r, pose_duduk(0.1, 1.0, 0.0), d)
			pose_s = campur_pose(pose_s, pose_duduk(-0.12, -1.0, 0.0), d)
	elif t < 30.0:
		pos_r = Vector3(-0.62, 0, 3.55)
		pos_s = Vector3(0.62, 0, 3.55)
		hadap_r = PI + sin(t * 0.5) * 0.14
		hadap_s = PI - 0.1 + sin(t * 0.42 + 1.0) * 0.12
		var tunjuk := halus((t - 18.0) / 1.2) * (1.0 - halus((t - 23.0) / 1.2))
		pose_r = pose_duduk(0.1 + sin(t * 0.8) * 0.03, 1.0, tunjuk)
		pose_s = pose_duduk(-0.16 - tunjuk * 0.08, -1.0, 0.0)
		if t > 28.2:
			var d := (t - 28.2) / 1.8
			pose_r = campur_pose(pose_r, pose_berdiri(1.0, 0.0, fase), d)
			pose_s = campur_pose(pose_s, pose_berdiri(-1.0, 0.0, fase), d)
			pos_r.z = lerpf(3.55, -0.35, halus(d))
			pos_s.z = lerpf(3.55, -0.35, halus(d))
			hadap_r = lerpf(PI, PI * 0.92, halus(d))
			hadap_s = hadap_r
	elif t < 45.0:
		var masuk := halus((t - 30.0) / 2.0)
		pos_r = Vector3(-0.62, 0, lerpf(-0.35, -0.75, masuk))
		pos_s = Vector3(0.62, 0, lerpf(-0.35, -0.75, masuk))
		hadap_r = PI * 0.92 + sin(t * 0.6) * 0.1
		hadap_s = PI * 0.92 - 0.08 + sin(t * 0.55 + 2.0) * 0.1
		var lompat := 0.0
		for awal in [33.0, 37.5, 42.0]:
			var u: float = (t - awal) / 1.15
			if u >= 0.0 and u <= 1.0:
				lompat = maxf(lompat, sin(u * PI))
		pose_r = pose_berdiri(1.0, lompat, fase)
		pose_s = pose_berdiri(-1.0, lompat, fase + 0.4)
		if t > 43.4:
			var d := (t - 43.4) / 1.6
			pos_r.z = lerpf(-0.75, 3.55, halus(d))
			pos_s.z = lerpf(-0.75, 3.55, halus(d))
			pose_r = campur_pose(pose_r, pose_jalan(fase, 1.0), d)
			pose_s = campur_pose(pose_s, pose_jalan(fase, -1.0), d)
	else:
		var x := halus((t - 45.0) / 3.2)
		pos_r = Vector3(-0.62, 0, lerpf(3.55, 3.55, x))
		pos_s = Vector3(0.62, 0, 3.55)
		hadap_r = PI
		hadap_s = PI
		var sandar := halus((t - 50.0) / 3.0)
		pose_r = pose_duduk(lerpf(0.05, 0.3, sandar), 1.0, 0.0)
		pose_s = pose_duduk(lerpf(-0.05, -0.34, sandar), -1.0, 0.0)
		if t < 48.2:
			var d := (t - 45.0) / 3.2
			pose_r = campur_pose(pose_jalan(fase, 1.0), pose_r, d)
			pose_s = campur_pose(pose_jalan(fase, -1.0), pose_s, d)
		pos_r.x = lerpf(-0.62, -0.55, sandar)
		pos_s.x = lerpf(0.62, 0.55, sandar)

	(raka["akar"] as Node3D).position = pos_r
	(sinta["akar"] as Node3D).position = pos_s
	(raka["akar"] as Node3D).rotation.y = hadap_r
	(sinta["akar"] as Node3D).rotation.y = hadap_s
	terapkan_pose(raka, pose_r)
	terapkan_pose(sinta, pose_s)
	# terapkan_pose menulis y akar; kembalikan posisi xz
	(raka["akar"] as Node3D).position.x = pos_r.x
	(raka["akar"] as Node3D).position.z = pos_r.z
	(sinta["akar"] as Node3D).position.x = pos_s.x
	(sinta["akar"] as Node3D).position.z = pos_s.z

	# --- kamera: empat gerakan halus menyambung ---
	var kunci_pos := [
		Vector3(6.4, 3.9, 12.6), Vector3(-5.6, 3.1, 12.4), Vector3(-4.6, 2.7, 10.6),
		Vector3(5.4, 2.9, 9.6), Vector3(4.2, 2.5, 10.8), Vector3(0.0, 3.0, 13.2),
	]
	var kunci_target := [
		Vector3(-3.4, 1.4, 0.4), Vector3(0, 1.3, 3.2), Vector3(0, 1.2, 3.4),
		Vector3(0, 1.4, -0.4), Vector3(0, 1.3, 2.6), Vector3(0.6, 1.7, -2.0),
	]
	var seg := clampf(t / 12.0, 0.0, 4.999)
	var idx := int(seg)
	var fr := halus(seg - idx)
	kamera.position = (kunci_pos[idx] as Vector3).lerp(kunci_pos[idx + 1], fr)
	var target: Vector3 = (kunci_target[idx] as Vector3).lerp(kunci_target[idx + 1], fr)
	kamera.look_at(target, Vector3.UP)
