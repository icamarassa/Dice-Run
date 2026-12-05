class_name AuraMarcador
extends Node2D
# Efeitos visuais em volta do marcador:
#  - anel dourado pulsante = Benção do Rei Arthur (escudo carregado)
#  - hexágono azul = Postura de Ferro ativa
#  - chamas = queimando | bolhas verdes = envenenado | cristais de gelo = congelado
#  - brilho verde = cura
#  - explosões de partículas quando você é atingido por uma armadilha (explodir)

var arthur := false
var postura := false
var queimando := false
var envenenado := false
var congelado := false
var tempo := 0.0
var cura_alpha := 0.0
var particulas: Array = []
var _desenhou := false


func _process(delta: float) -> void:
	tempo += delta
	_atualizar_particulas(delta)
	var ativa := arthur or postura or queimando or envenenado or congelado \
		or cura_alpha > 0.0 or not particulas.is_empty()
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


# Chame quando o jogador recuperar vida
func brilho_cura() -> void:
	cura_alpha = 1.0
	create_tween().tween_property(self, "cura_alpha", 0.0, 0.9).set_trans(Tween.TRANS_SINE)


# Explosão de partículas: "fogo", "veneno", "gelo", "espinhos" ou "poeira"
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
			qtd = 22
			cores = [Color(0.85, 0.97, 1.0), Color(0.5, 0.8, 1.0), Color.WHITE]
			vel_max = 180.0
			gravidade = 90.0
			tam_min = 4.0
			tam_max = 9.0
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

	if postura:
		var pontos := PackedVector2Array()
		for i in 6:
			pontos.append(Vector2.from_angle(-PI / 2.0 + i * TAU / 6.0) * (38.0 + pulso))
		var fechado := pontos.duplicate()
		fechado.append(pontos[0])
		draw_colored_polygon(pontos, Color(0.55, 0.72, 1.0, 0.14))
		draw_polyline(fechado, Color(0.65, 0.8, 1.0, 0.95), 4.0, true)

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
		draw_circle(Vector2.ZERO, 28.0, Color(0.55, 0.85, 1.0, 0.16))
		draw_arc(Vector2.ZERO, 28.0, 0.0, TAU, 40, Color(0.75, 0.93, 1.0, 0.85), 3.0, true)
		for i in 6:
			var ang := i * TAU / 6.0 + 0.3
			var centro := Vector2.from_angle(ang) * 29.0
			var pts := PackedVector2Array([
				centro + Vector2(0, -7).rotated(ang), centro + Vector2(3.5, 0).rotated(ang),
				centro + Vector2(0, 7).rotated(ang), centro + Vector2(-3.5, 0).rotated(ang)])
			draw_colored_polygon(pts, Color(0.85, 0.97, 1.0, 0.95))
		# um brilho que passeia pelo gelo
		var brilho := Vector2.from_angle(tempo * 2.0) * 20.0
		draw_line(brilho + Vector2(-4, 0), brilho + Vector2(4, 0), Color(1, 1, 1, 0.9), 2.0)
		draw_line(brilho + Vector2(0, -4), brilho + Vector2(0, 4), Color(1, 1, 1, 0.9), 2.0)

	# ---- Partículas de impacto ----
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
