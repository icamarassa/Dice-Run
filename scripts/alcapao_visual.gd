class_name AlcapaoVisual
extends Node2D
# Um alçapão desenhado por código: duas portas de madeira que deslizam para os lados
# e revelam um buraco escuro. Serve para o chão (onde você cai) e para o teto (de onde você despenca).

var abertura := 0.0:
	set(valor):
		abertura = valor
		queue_redraw()

var lado := 64.0


func _draw() -> void:
	var m := lado / 2.0

	# Moldura e buraco
	draw_rect(Rect2(-m - 5.0, -m - 5.0, lado + 10.0, lado + 10.0), Color(0.22, 0.15, 0.08))
	draw_rect(Rect2(-m, -m, lado, lado), Color(0.02, 0.01, 0.04))
	# Profundidade: retângulos cada vez menores e mais escuros
	for i in 3:
		var encolher := 8.0 + i * 9.0
		draw_rect(Rect2(-m + encolher, -m + encolher, lado - encolher * 2.0, lado - encolher * 2.0), Color(0, 0, 0, 0.35))

	# Portas que deslizam
	var desloc := abertura * m
	var madeira := Color(0.5, 0.33, 0.16)
	var tabua := Color(0.32, 0.2, 0.09)
	draw_rect(Rect2(-m - desloc, -m, m, lado), madeira)
	draw_rect(Rect2(desloc, -m, m, lado), madeira)
	for i in 4:
		var y := -m + 8.0 + i * (lado - 16.0) / 3.0
		draw_line(Vector2(-m - desloc, y), Vector2(-desloc, y), tabua, 2.0)
		draw_line(Vector2(desloc, y), Vector2(m + desloc, y), tabua, 2.0)
	# Argola de ferro em cada porta
	draw_arc(Vector2(-m * 0.5 - desloc, 0.0), 5.0, 0.0, TAU, 12, Color(0.7, 0.7, 0.75), 2.0)
	draw_arc(Vector2(m * 0.5 + desloc, 0.0), 5.0, 0.0, TAU, 12, Color(0.7, 0.7, 0.75), 2.0)
