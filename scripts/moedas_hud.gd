class_name MoedasHud
extends HBoxContainer
# Mostra o dinheiro em três moedas (ouro, prata e cobre), com contagem animada.
# Quando o cobre completa 10 ele "vira" uma de prata, e 10 de prata viram uma de ouro:
# a moeda que ganhou uma unidade dá um pulinho para você ver a conversão acontecendo.

signal hover(mostrar: bool)

var valor_exibido := 0
var valor_alvo := 0
var tamanho_icone := 30.0
var tamanho_fonte := 22
var _icones: Array[BotaoIcone] = []
var _rotulos: Array[Label] = []
var _tween: Tween


func _init() -> void:
	add_theme_constant_override("separation", 6)
	var cores := [Moedas.COR_OURO, Moedas.COR_PRATA, Moedas.COR_COBRE]
	for i in 3:
		var icone := BotaoIcone.new()
		icone.configurar("moeda", cores[i], tamanho_icone)
		icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icone.pivot_offset = Vector2(tamanho_icone, tamanho_icone) / 2.0
		add_child(icone)
		_icones.append(icone)

		var rotulo := Estilo.novo_label("0", tamanho_fonte, cores[i], false)
		rotulo.add_theme_constant_override("outline_size", 5)
		rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rotulo.custom_minimum_size = Vector2(36, 0)
		add_child(rotulo)
		_rotulos.append(rotulo)

		if i < 2:
			var espaco := Control.new()
			espaco.custom_minimum_size = Vector2(6, 0)
			espaco.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(espaco)


func _ready() -> void:
	# Os ícones são só enfeite: o mouse "enxerga" o conjunto todo (para a dica)
	for icone in _icones:
		icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func(): hover.emit(true))
	mouse_exited.connect(func(): hover.emit(false))


# Atualiza o valor (em PEÇAS DE COBRE). Com "animar", conta de um valor ao outro.
func definir(novo: int, animar := true) -> void:
	valor_alvo = novo
	if _tween:
		_tween.kill()
	if not animar or novo == valor_exibido:
		valor_exibido = novo
		_mostrar(novo, false)
		return
	var duracao := clampf(0.5 + absf(float(novo - valor_exibido)) / 400.0, 0.5, 1.6)
	_tween = create_tween()
	_tween.tween_method(_passo, float(valor_exibido), float(novo), duracao) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _passo(v: float) -> void:
	var inteiro := roundi(v)
	if inteiro == valor_exibido:
		return
	valor_exibido = inteiro
	_mostrar(inteiro, true)


func _mostrar(valor: int, destacar: bool) -> void:
	var p := Moedas.partes(valor)
	var novos := [p.x, p.y, p.z]
	for i in 3:
		var texto := str(novos[i])
		if _rotulos[i].text != texto:
			_rotulos[i].text = texto
			# O cobre muda a cada passo; só ouro e prata dão o pulinho de "conversão"
			if destacar and i < 2:
				_pulsar(i)


func _pulsar(i: int) -> void:
	var icone := _icones[i]
	icone.scale = Vector2(1.4, 1.4)
	create_tween().tween_property(icone, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var rotulo := _rotulos[i]
	rotulo.pivot_offset = rotulo.size / 2.0
	rotulo.scale = Vector2(1.3, 1.3)
	create_tween().tween_property(rotulo, "scale", Vector2.ONE, 0.22)
