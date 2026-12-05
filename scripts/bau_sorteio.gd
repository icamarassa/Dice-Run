class_name BauSorteio
extends Control
# Tela do baú: o baú treme cada vez mais enquanto uma roleta gira mostrando os prêmios possíveis.
# Quando a roleta para, o baú abre. Pode ser cobre, prata, ouro, um item... ou um mímico!

signal terminou

const LARGURA := 640.0
const ALTURA := 500.0
const SLOT_L := 112.0
const SLOT_A := 92.0
const CENTRO_X := 320.0
const TOPO_CORPO := 130.0
const ROLETA_Y := 272.0

var premios: Array = []        # cada um: {"id", "nome", "cor", "chance"}
var fita: Array = []           # prêmios que passam na roleta (o sorteado fica na posição "alvo")
var alvo := 38
var deslocamento := 0.0        # qual posição da fita está sob o ponteiro
var abertura := 0.0            # 0 = fechado, 1 = aberto
var tremor := 0.0
var brilho := 0.0
var mostrar_resultado := 0.0
var mimico := false
var texto_resultado := ""
var cor_resultado := Color.WHITE
var tempo := 0.0
var moedas: Array = []
var _revelado := false
var _terminado := false


func configurar(lista: Array, indice_sorteado: int, texto: String, cor: Color, eh_mimico: bool) -> void:
	premios = lista
	texto_resultado = texto
	cor_resultado = cor
	mimico = eh_mimico
	custom_minimum_size = Vector2(LARGURA, ALTURA)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP

	for i in 46:
		fita.append(_premio_ponderado())
	fita[alvo] = premios[indice_sorteado]


func _premio_ponderado() -> Dictionary:
	var sorteio := randf() * 100.0
	for p in premios:
		sorteio -= float(p["chance"])
		if sorteio <= 0.0:
			return p
	return premios[0]


# Toca a animação inteira. O sinal "terminou" avisa quando acabou (ou ao clicar depois de revelar).
func jogar() -> void:
	# 1) A roleta gira e desacelera; o baú treme cada vez mais
	var gira := create_tween().set_parallel(true)
	gira.tween_property(self, "deslocamento", float(alvo), 3.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	gira.tween_property(self, "tremor", 1.0, 3.2).set_trans(Tween.TRANS_QUAD)
	await gira.finished

	# 2) A roleta para: o baú abre com um clarão
	var abre := create_tween().set_parallel(true)
	abre.tween_property(self, "tremor", 0.0, 0.15)
	abre.tween_property(self, "abertura", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	abre.tween_property(self, "brilho", 1.0, 0.35)
	await abre.finished
	_revelado = true
	if not mimico:
		_jorrar_moedas()

	var revela := create_tween()
	revela.tween_property(self, "mostrar_resultado", 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await revela.finished

	# 3) Espera um pouco (ou um clique) e termina
	await get_tree().create_timer(2.4).timeout
	_terminar()


func _terminar() -> void:
	if _terminado:
		return
	_terminado = true
	terminou.emit()


func _gui_input(event: InputEvent) -> void:
	var clique := event as InputEventMouseButton
	if clique and clique.pressed and clique.button_index == MOUSE_BUTTON_LEFT and _revelado:
		_terminar()


func _jorrar_moedas() -> void:
	for i in 28:
		moedas.append({
			"p": Vector2(CENTRO_X + randf_range(-30.0, 30.0), TOPO_CORPO - 10.0),
			"v": Vector2(randf_range(-170.0, 170.0), randf_range(-470.0, -230.0)),
			"t": 0.0,
			"d": randf_range(1.0, 1.5),
		})


func _process(delta: float) -> void:
	tempo += delta
	var i := moedas.size() - 1
	while i >= 0:
		var m: Dictionary = moedas[i]
		m["t"] += delta
		if m["t"] >= m["d"]:
			moedas.remove_at(i)
		else:
			m["v"] = m["v"] + Vector2(0.0, 950.0 * delta)
			m["p"] = m["p"] + m["v"] * delta
		i -= 1
	queue_redraw()


# ======================================================
#  DESENHO
# ======================================================

func _draw() -> void:
	_desenhar_bau()
	_desenhar_roleta()
	_desenhar_textos()


func _desenhar_bau() -> void:
	var tremida := Vector2(sin(tempo * 55.0), cos(tempo * 47.0)) * tremor * 5.0
	var cx := CENTRO_X + tremida.x
	var topo := TOPO_CORPO + tremida.y
	var largura := 200.0
	var altura := 92.0

	# Clarão dourado (ou vermelho, se for um mímico) quando abre
	if brilho > 0.0:
		var cor_clarao := Color(1.0, 0.85, 0.35) if not mimico else Color(1.0, 0.25, 0.2)
		draw_circle(Vector2(cx, topo), 170.0 * brilho, Color(cor_clarao, 0.12 * brilho))
		draw_circle(Vector2(cx, topo), 105.0 * brilho, Color(cor_clarao, 0.16 * brilho))

	# Corpo do baú
	draw_rect(Rect2(cx - largura / 2.0, topo, largura, altura), Color(0.45, 0.28, 0.12))
	for i in 4:
		var y := topo + 14.0 + i * 20.0
		draw_line(Vector2(cx - largura / 2.0, y), Vector2(cx + largura / 2.0, y), Color(0.3, 0.18, 0.08), 2.0)
	draw_rect(Rect2(cx - largura / 2.0, topo, 16.0, altura), Color(0.82, 0.68, 0.3))
	draw_rect(Rect2(cx + largura / 2.0 - 16.0, topo, 16.0, altura), Color(0.82, 0.68, 0.3))

	# Interior e tampa (a tampa "gira" para trás: fica mais baixa e some)
	var angulo := abertura * PI * 0.55
	var elevacao := 52.0 * sin(angulo)
	var altura_tampa := 52.0 * cos(angulo)
	if abertura > 0.0:
		var interior := Color(0.12, 0.05, 0.03) if mimico else Color(0.95, 0.78, 0.25)
		draw_rect(Rect2(cx - largura / 2.0 + 8.0, topo - elevacao, largura - 16.0, elevacao), interior)
	var topo_tampa := topo - elevacao - altura_tampa
	if altura_tampa > 1.0:
		draw_rect(Rect2(cx - largura / 2.0, topo_tampa, largura, altura_tampa), Color(0.5, 0.31, 0.14))
		draw_rect(Rect2(cx - largura / 2.0, topo_tampa, 16.0, altura_tampa), Color(0.82, 0.68, 0.3))
		draw_rect(Rect2(cx + largura / 2.0 - 16.0, topo_tampa, 16.0, altura_tampa), Color(0.82, 0.68, 0.3))

	# Fechadura
	if abertura < 0.6:
		draw_rect(Rect2(cx - 11.0, topo - 8.0, 22.0, 26.0), Color(0.9, 0.75, 0.3))
		draw_circle(Vector2(cx, topo + 3.0), 3.5, Color(0.2, 0.12, 0.05))

	# Mímico: dentes, olhos e língua
	if mimico and abertura > 0.4:
		var visivel := clampf((abertura - 0.4) / 0.6, 0.0, 1.0)
		for i in 8:
			var x := cx - largura / 2.0 + 14.0 + i * ((largura - 28.0) / 7.0)
			draw_colored_polygon(PackedVector2Array([
				Vector2(x - 8.0, topo), Vector2(x + 8.0, topo), Vector2(x, topo - 20.0 * visivel)]), Color(0.97, 0.95, 0.9))
			draw_colored_polygon(PackedVector2Array([
				Vector2(x - 8.0, topo - elevacao), Vector2(x + 8.0, topo - elevacao), Vector2(x, topo - elevacao + 18.0 * visivel)]), Color(0.97, 0.95, 0.9))
		draw_circle(Vector2(cx - 40.0, topo - elevacao * 0.5), 9.0, Color(1.0, 0.9, 0.2))
		draw_circle(Vector2(cx + 40.0, topo - elevacao * 0.5), 9.0, Color(1.0, 0.9, 0.2))
		draw_circle(Vector2(cx - 40.0, topo - elevacao * 0.5), 4.0, Color(0.7, 0.05, 0.05))
		draw_circle(Vector2(cx + 40.0, topo - elevacao * 0.5), 4.0, Color(0.7, 0.05, 0.05))

	# Moedas que saltam do baú
	for m in moedas:
		var vida: float = 1.0 - m["t"] / m["d"]
		var pos: Vector2 = m["p"]
		draw_circle(pos, 8.0, Color(cor_resultado, clampf(vida * 1.5, 0.0, 1.0)))
		draw_circle(pos + Vector2(-2, -2), 3.0, Color(1, 1, 1, 0.5 * vida))


func _desenhar_roleta() -> void:
	var fonte := ThemeDB.fallback_font
	# Fundo da roleta
	draw_rect(Rect2(14.0, ROLETA_Y - 4.0, LARGURA - 28.0, SLOT_A + 8.0), Color(0.04, 0.03, 0.08, 0.9))

	for i in fita.size():
		var x := CENTRO_X + (i - deslocamento) * SLOT_L - SLOT_L / 2.0
		if x + SLOT_L < 18.0 or x > LARGURA - 18.0:
			continue
		var p: Dictionary = fita[i]
		var cor: Color = p["cor"]
		var vencedor := _revelado and i == alvo

		var caixa := StyleBoxFlat.new()
		caixa.bg_color = Color(0.1, 0.09, 0.16).lerp(cor, 0.25 if vencedor else 0.1)
		caixa.border_color = Color(1.0, 0.9, 0.5) if vencedor else cor.darkened(0.3)
		caixa.set_border_width_all(4 if vencedor else 2)
		caixa.set_corner_radius_all(10)
		draw_style_box(caixa, Rect2(x + 4.0, ROLETA_Y, SLOT_L - 8.0, SLOT_A))

		_desenhar_icone_premio(String(p["id"]), Vector2(x + SLOT_L / 2.0, ROLETA_Y + 36.0), 30.0, cor)
		draw_string(fonte, Vector2(x + 4.0, ROLETA_Y + SLOT_A - 10.0), String(p["nome"]),
			HORIZONTAL_ALIGNMENT_CENTER, SLOT_L - 8.0, 16, Color(0.9, 0.9, 0.95))

	# Ponteiro
	draw_colored_polygon(PackedVector2Array([
		Vector2(CENTRO_X - 13.0, ROLETA_Y - 24.0), Vector2(CENTRO_X + 13.0, ROLETA_Y - 24.0),
		Vector2(CENTRO_X, ROLETA_Y - 2.0)]), Color(1.0, 0.85, 0.3))


func _desenhar_icone_premio(id: String, centro: Vector2, tam: float, cor: Color) -> void:
	match id:
		"mimico":
			draw_circle(centro, tam * 0.6, Color(0.55, 0.1, 0.1))
			draw_circle(centro + Vector2(-9, -6), 4.0, Color(1.0, 0.9, 0.2))
			draw_circle(centro + Vector2(9, -6), 4.0, Color(1.0, 0.9, 0.2))
			for i in 4:
				var x := -12.0 + i * 8.0
				draw_colored_polygon(PackedVector2Array([
					centro + Vector2(x - 4.0, 4.0), centro + Vector2(x + 4.0, 4.0), centro + Vector2(x, 14.0)]), Color.WHITE)
		"item":
			IconesArvore.desenhar(self, "escudo", centro, tam, cor)
		_:
			IconesArvore.desenhar(self, "moeda", centro, tam, cor)


func _desenhar_textos() -> void:
	var fonte := ThemeDB.fallback_font

	# As chances de cada prêmio, bem pequenininhas, embaixo da roleta
	var partes: PackedStringArray = []
	for p in premios:
		partes.append("%s %d%%" % [p["nome"], roundi(float(p["chance"]))])
	draw_string(fonte, Vector2(0.0, ROLETA_Y + SLOT_A + 28.0), "   •   ".join(partes),
		HORIZONTAL_ALIGNMENT_CENTER, LARGURA, 15, Color(0.7, 0.7, 0.82))

	# Resultado
	if mostrar_resultado > 0.0:
		var tamanho := int(26.0 + 14.0 * mostrar_resultado)
		var y := ROLETA_Y + SLOT_A + 78.0
		draw_string_outline(fonte, Vector2(0.0, y), texto_resultado, HORIZONTAL_ALIGNMENT_CENTER, LARGURA, tamanho, 8, Color(0, 0, 0, 0.85))
		draw_string(fonte, Vector2(0.0, y), texto_resultado, HORIZONTAL_ALIGNMENT_CENTER, LARGURA, tamanho, cor_resultado)
		if _revelado:
			draw_string(fonte, Vector2(0.0, y + 32.0), "Clique para continuar", HORIZONTAL_ALIGNMENT_CENTER, LARGURA, 15, Color(1, 1, 1, 0.45))
