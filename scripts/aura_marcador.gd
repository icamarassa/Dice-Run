class_name AuraMarcador
extends Node2D
# Efeitos visuais em volta do marcador:
#  - anel dourado pulsante = Benção do Rei Arthur (escudo carregado)
#  - escudo azul na frente do marcador = Postura de Ferro ativa
#  - chamas = queimando | bolhas verdes = envenenado | bloco de gelo = congelado
#  - brilho verde = cura | clarão = uma proteção bloqueou um golpe
#  - explosões de partículas quando você é atingido por uma armadilha (explodir)

var arthur := false
var postura := false
var queimando := false
var envenenado := false
var congelado := false
var tempo := 0.0
var cura_alpha := 0.0
var flash_bloqueio := 0.0
var particulas: Array = []
var _desenhou := false


func _process(delta: float) -> void:
	tempo += delta
	_atualizar_particulas(delta)
	# Enquanto congelado, flocos de neve cristalizados sobem devagar
	if congelado and randf() < delta * 14.0:
		_gerar_floco()
	var ativa := arthur or postura or queimando or envenenado or congelado \
		or cura_alpha > 0.0 or flash_bloqueio > 0.0 or not particulas.is_empty()
	if ativa or _desenhou:
		queue_redraw()
	_desenhou = ativa


func _atualizar_particulas(delta: float) -> void:
	var i := particulas.size() - 1
	while i >= 0:
		var p: Dictionary = particulas[i]
		p["t"] += delta
		if p["t"] >= p["d"]:
			particulas.remove_at(i)
		else:
			p["v"] = p["v"] + Vector2(0.0, p["g"] * delta)
			p["p"] = p["p"] + p["v"] * delta
			p["r"] = p["r"] + p["w"] * delta
		i -= 1


func _gerar_floco() -> void:
	particulas.append({
		"p": Vector2(randf_range(-26.0, 26.0), randf_range(-6.0, 26.0)),
		"v": Vector2(randf_range(-10.0, 10.0), randf_range(-48.0, -16.0)),
		"g": 0.0, "t": 0.0, "d": randf_range(0.9, 1.5),
		"c": [Color(0.85, 0.97, 1.0), Color.WHITE, Color(0.6, 0.85, 1.0)][randi() % 3],
		"s": randf_range(3.0, 6.0), "f": "cristal", "r": randf() * TAU, "w": randf_range(-3.0, 3.0),
	})


# Chame quando o jogador recuperar vida
func brilho_cura() -> void:
	cura_alpha = 1.0
	create_tween().tween_property(self, "cura_alpha", 0.0, 0.9).set_trans(Tween.TRANS_SINE)


# Chame quando o escudo (Postura de Ferro ou Benção do Arthur) bloquear um golpe
func bloqueio() -> void:
	flash_bloqueio = 1.0
	create_tween().tween_property(self, "flash_bloqueio", 0.0, 0.5).set_trans(Tween.TRANS_QUAD)
	explodir("escudo")


# Explosão de partículas: "fogo", "veneno", "gelo", "espinhos", "escudo" ou "poeira"
func explodir(tipo: String) -> void:
	var qtd := 18
	var cores: Array = [Color.WHITE]
	var vel_min := 50.0
	var vel_max := 160.0
	var gravidade := 0.0
	var vida_min := 0.5
	var vida_max := 0.9
	var tam_min := 3.0
	var tam_max := 7.0
	var forma := "circulo"

	match tipo:
		"fogo":
			qtd = 30
			cores = [Color(1.0, 0.55, 0.1), Color(1.0, 0.85, 0.25), Color(0.9, 0.25, 0.1)]
			vel_max = 210.0
			gravidade = -110.0
			tam_max = 11.0
		"veneno":
			qtd = 24
			cores = [Color(0.5, 0.9, 0.2), Color(0.35, 0.75, 0.15), Color(0.72, 1.0, 0.4)]
			vel_max = 150.0
			gravidade = 150.0
			vida_max = 1.1
		"gelo":
			qtd = 46
			cores = [Color(0.85, 0.97, 1.0), Color(0.5, 0.8, 1.0), Color.WHITE, Color(0.7, 0.9, 1.0)]
			vel_min = 60.0
			vel_max = 230.0
			gravidade = 80.0
			vida_min = 0.7
			vida_max = 1.3
			tam_min = 4.0
			tam_max = 12.0
			forma = "cristal"
		"espinhos":
			qtd = 14
			cores = [Color(0.85, 0.85, 0.9), Color(0.95, 0.3, 0.3)]
			vel_min = 90.0
			vel_max = 230.0
			gravidade = 320.0
			vida_min = 0.3
			vida_max = 0.5
			forma = "faisca"
		"escudo":
			qtd = 18
			cores = [Color(0.75, 0.88, 1.0), Color.WHITE, Color(1.0, 0.9, 0.5)]
			vel_min = 90.0
			vel_max = 240.0
			gravidade = 180.0
			vida_min = 0.3
			vida_max = 0.6
			forma = "faisca"
		"poeira":
			qtd = 20
			cores = [Color(0.6, 0.5, 0.4), Color(0.5, 0.42, 0.34), Color(0.72, 0.64, 0.55)]
			vel_min = 40.0
			vel_max = 170.0
			gravidade = 260.0
			vida_min = 0.4
			vida_max = 0.7
			tam_min = 4.0
			tam_max = 9.0

	for i in qtd:
		var angulo := randf() * TAU
		if tipo == "poeira":
			angulo = randf_range(-0.5, 0.5) + (0.0 if randf() < 0.5 else PI)
		particulas.append({
			"p": Vector2(randf_range(-6.0, 6.0), randf_range(-4.0, 8.0)),
			"v": Vector2.from_angle(angulo) * randf_range(vel_min, vel_max),
			"g": gravidade,
			"t": 0.0,
			"d": randf_range(vida_min, vida_max),
			"c": cores[randi() % cores.size()],
			"s": randf_range(tam_min, tam_max),
			"f": forma,
			"r": randf() * TAU,
			"w": randf_range(-8.0, 8.0),
		})


func _draw() -> void:
	var pulso := 0.5 + 0.5 * sin(tempo * 4.0)

	if cura_alpha > 0.0:
		draw_circle(Vector2.ZERO, 34.0, Color(0.4, 1.0, 0.5, 0.28 * cura_alpha))
		draw_arc(Vector2.ZERO, 30.0 + 10.0 * (1.0 - cura_alpha), 0.0, TAU, 40, Color(0.5, 1.0, 0.6, 0.7 * cura_alpha), 3.0, true)

	if arthur:
		draw_circle(Vector2.ZERO, 30.0, Color(1.0, 0.85, 0.3, 0.10 + 0.08 * pulso))
		draw_arc(Vector2.ZERO, 30.0 + 2.0 * pulso, 0.0, TAU, 48, Color(1.0, 0.85, 0.3, 0.95), 3.0, true)
		if flash_bloqueio > 0.0:
			draw_arc(Vector2.ZERO, 30.0 + 12.0 * (1.0 - flash_bloqueio), 0.0, TAU, 48, Color(1, 1, 0.8, flash_bloqueio), 6.0, true)

	if postura:
		_desenhar_escudo(pulso)

	# ---- Efeitos que duram enquanto o status durar ----
	if queimando:
		draw_circle(Vector2.ZERO, 28.0, Color(1.0, 0.4, 0.1, 0.10 + 0.06 * pulso))
		for i in 8:
			var fase := fmod(tempo * 1.4 + i / 8.0, 1.0)
			var x := sin(i * 2.3 + tempo * 3.0) * 15.0
			var y := 16.0 - fase * 48.0
			var raio := (1.0 - fase) * 8.0 + 2.0
			draw_circle(Vector2(x, y), raio, Color(1.0, 0.4 + 0.45 * fase, 0.1, 1.0 - fase))

	if envenenado:
		draw_circle(Vector2.ZERO, 27.0, Color(0.5, 0.85, 0.2, 0.12 + 0.04 * pulso))
		for i in 6:
			var fase := fmod(tempo * 0.7 + i / 6.0, 1.0)
			var x := sin(i * 1.9 + tempo * 1.5) * 17.0
			var y := 18.0 - fase * 46.0
			var raio := 3.0 + absf(sin(i * 3.1)) * 3.5
			draw_circle(Vector2(x, y), raio, Color(0.55, 0.9, 0.25, 0.45 * (1.0 - fase)))
			draw_arc(Vector2(x, y), raio, 0.0, TAU, 12, Color(0.8, 1.0, 0.5, 0.85 * (1.0 - fase)), 1.5)

	if congelado:
		_desenhar_gelo(pulso)

	# ---- Partículas ----
	for p in particulas:
		var vida: float = 1.0 - p["t"] / p["d"]
		var cor: Color = p["c"]
		cor.a = vida
		var pos: Vector2 = p["p"]
		var tam: float = p["s"]
		match p["f"]:
			"cristal":
				var r: float = p["r"]
				draw_colored_polygon(PackedVector2Array([
					pos + Vector2(0, -tam).rotated(r), pos + Vector2(tam * 0.6, 0).rotated(r),
					pos + Vector2(0, tam).rotated(r), pos + Vector2(-tam * 0.6, 0).rotated(r)]), cor)
			"faisca":
				var dir: Vector2 = (p["v"] as Vector2).normalized()
				draw_line(pos, pos - dir * 7.0, cor, 2.0)
			_:
				draw_circle(pos, tam * (0.4 + 0.6 * vida), cor)


# Um escudo de verdade (heráldico) na frente do marcador
func _desenhar_escudo(pulso: float) -> void:
	draw_circle(Vector2.ZERO, 31.0, Color(0.55, 0.72, 1.0, 0.09 + 0.04 * pulso))

	var escala := 25.0 + 1.5 * pulso
	var centro := Vector2(15.0, 1.0)
	var forma := [[-0.95, -0.85], [0.95, -0.85], [0.95, 0.05], [0.0, 1.0], [-0.95, 0.05]]
	var pontos := PackedVector2Array()
	var miolo := PackedVector2Array()
	for p in forma:
		pontos.append(centro + Vector2(p[0], p[1]) * escala)
		miolo.append(centro + Vector2(p[0], p[1] + 0.02) * escala * 0.7)

	draw_colored_polygon(pontos, Color(0.28, 0.47, 0.82, 0.78))
	draw_colored_polygon(miolo, Color(0.5, 0.72, 1.0, 0.7))

	# Emblema: uma cruz clara no meio
	var cruz := Color(0.95, 0.98, 1.0, 0.95)
	draw_line(centro + Vector2(0.0, -0.5) * escala, centro + Vector2(0.0, 0.62) * escala, cruz, 2.8)
	draw_line(centro + Vector2(-0.46, -0.08) * escala, centro + Vector2(0.46, -0.08) * escala, cruz, 2.8)

	# Brilho metálico que passeia pelo escudo
	var varrer := fmod(tempo * 0.8, 1.7) - 0.35
	var bx := centro.x + (varrer * 2.0 - 1.0) * escala * 0.9
	if absf(bx - centro.x) < escala * 0.8:
		draw_line(Vector2(bx - 4.0, centro.y - escala * 0.7), Vector2(bx + 4.0, centro.y + escala * 0.6), Color(1, 1, 1, 0.35), 5.0)

	# Borda grossa
	var borda := pontos.duplicate()
	borda.append(pontos[0])
	draw_polyline(borda, Color(0.88, 0.95, 1.0, 0.98), 3.5, true)

	if flash_bloqueio > 0.0:
		draw_colored_polygon(pontos, Color(1, 1, 1, 0.65 * flash_bloqueio))


# Um bloco de gelo em volta do marcador, com facetas, rachaduras e brilhos
func _desenhar_gelo(pulso: float) -> void:
	var m := 28.0
	var bloco := PackedVector2Array([
		Vector2(-m, -m + 5.0), Vector2(-m + 5.0, -m), Vector2(m - 5.0, -m), Vector2(m, -m + 5.0),
		Vector2(m, m - 5.0), Vector2(m - 5.0, m), Vector2(-m + 5.0, m), Vector2(-m, m - 5.0)])

	draw_colored_polygon(bloco, Color(0.55, 0.82, 1.0, 0.42))
	# Faceta clara (canto superior esquerdo) e faceta escura (canto inferior direito)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-m, -m + 5.0), Vector2(-m + 5.0, -m), Vector2(m - 16.0, -m), Vector2(-m, m - 18.0)]), Color(1, 1, 1, 0.26))
	draw_colored_polygon(PackedVector2Array([
		Vector2(m, -m + 18.0), Vector2(m, m - 5.0), Vector2(m - 5.0, m), Vector2(-m + 18.0, m)]), Color(0.2, 0.45, 0.8, 0.22))

	# Rachaduras
	var rachadura := Color(1, 1, 1, 0.6)
	draw_polyline(PackedVector2Array([Vector2(-10, -m + 2.0), Vector2(-4, -9), Vector2(5, -2), Vector2(2, 10), Vector2(11, m - 3.0)]), rachadura, 1.6)
	draw_polyline(PackedVector2Array([Vector2(5, -2), Vector2(16, -6), Vector2(m - 2.0, -10)]), rachadura, 1.4)

	# Pontas de gelo penduradas no topo
	for i in 4:
		var x := -18.0 + i * 12.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 4.0, -m), Vector2(x + 4.0, -m), Vector2(x, -m - 8.0 - 3.0 * (i % 2))]), Color(0.85, 0.97, 1.0, 0.95))

	var borda := bloco.duplicate()
	borda.append(bloco[0])
	draw_polyline(borda, Color(0.88, 0.98, 1.0, 0.98), 3.0, true)

	# Brilho que passeia e cintilações
	var brilho := Vector2.from_angle(tempo * 2.0) * 19.0
	draw_line(brilho + Vector2(-5, 0), brilho + Vector2(5, 0), Color(1, 1, 1, 0.95), 2.0)
	draw_line(brilho + Vector2(0, -5), brilho + Vector2(0, 5), Color(1, 1, 1, 0.95), 2.0)
	var outro := Vector2.from_angle(tempo * 1.3 + 2.0) * 22.0
	draw_circle(outro, 2.0 + 1.5 * pulso, Color(1, 1, 1, 0.8))
