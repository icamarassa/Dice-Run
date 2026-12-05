class_name Salvamento
extends RefCounted
# Guarda o progresso permanente (ouro, melhorias, classes) e as opções.
# Tudo é "static": fica disponível em qualquer cena sem precisar criar um objeto.

const ARQUIVO := "user://salvamento.cfg"
const PASTA_CLASSES := "res://dados/classes/"
const PASTA_MELHORIAS := "res://dados/melhorias/"
const RESOLUCOES: Array[Vector2i] = [
	Vector2i(1152, 648), Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900), Vector2i(1920, 1080)
]

static var ouro := 0                           # em PEÇAS DE COBRE (veja moedas.gd)
static var melhorias := {}                       # id da melhoria -> nível comprado
static var classes_desbloqueadas := ["cavaleiro"]
static var classe_atual := "cavaleiro"
static var melhor_nivel := 0
static var vitorias := 0
static var estat_tentativas := {}              # nível -> quantas vezes você chegou nele
static var estat_passou := {}                  # nível -> quantas vezes você passou dele
static var mult_dificuldade := 1.0             # ferramenta de teste (Opções)

static var tela_cheia := false
static var indice_resolucao := 0
static var volume := 0.8

static var _carregado := false
static var _classes: Array[ClasseJogador] = []
static var _melhorias: Array[Melhoria] = []


# ---------- Salvar e carregar ----------

static func carregar() -> void:
	if _carregado:
		return
	_carregado = true

	var cfg := ConfigFile.new()
	if cfg.load(ARQUIVO) == OK:
		ouro = int(cfg.get_value("progresso", "ouro", 0))
		var versao := int(cfg.get_value("progresso", "versao_dados", 1))
		if versao < 2:
			ouro *= Moedas.COBRE_POR_OURO      # saves antigos guardavam peças de ouro
		melhorias = cfg.get_value("progresso", "melhorias", {})
		classes_desbloqueadas = cfg.get_value("progresso", "classes", ["cavaleiro"])
		classe_atual = str(cfg.get_value("progresso", "classe_atual", "cavaleiro"))
		melhor_nivel = int(cfg.get_value("progresso", "melhor_nivel", 0))
		vitorias = int(cfg.get_value("progresso", "vitorias", 0))
		estat_tentativas = cfg.get_value("progresso", "estat_tentativas", {})
		estat_passou = cfg.get_value("progresso", "estat_passou", {})
		mult_dificuldade = float(cfg.get_value("opcoes", "mult_dificuldade", 1.0))
		tela_cheia = bool(cfg.get_value("opcoes", "tela_cheia", false))
		indice_resolucao = clampi(int(cfg.get_value("opcoes", "indice_resolucao", 0)), 0, RESOLUCOES.size() - 1)
		volume = float(cfg.get_value("opcoes", "volume", 0.8))
	aplicar_opcoes()


static func salvar() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progresso", "ouro", ouro)
	cfg.set_value("progresso", "versao_dados", 2)
	cfg.set_value("progresso", "melhorias", melhorias)
	cfg.set_value("progresso", "classes", classes_desbloqueadas)
	cfg.set_value("progresso", "classe_atual", classe_atual)
	cfg.set_value("progresso", "melhor_nivel", melhor_nivel)
	cfg.set_value("progresso", "vitorias", vitorias)
	cfg.set_value("progresso", "estat_tentativas", estat_tentativas)
	cfg.set_value("progresso", "estat_passou", estat_passou)
	cfg.set_value("opcoes", "mult_dificuldade", mult_dificuldade)
	cfg.set_value("opcoes", "tela_cheia", tela_cheia)
	cfg.set_value("opcoes", "indice_resolucao", indice_resolucao)
	cfg.set_value("opcoes", "volume", volume)
	cfg.save(ARQUIVO)


static func resetar_progresso() -> void:
	ouro = 0
	melhorias = {}
	classes_desbloqueadas = ["cavaleiro"]
	classe_atual = "cavaleiro"
	melhor_nivel = 0
	vitorias = 0
	estat_tentativas = {}
	estat_passou = {}
	salvar()


static func aplicar_opcoes() -> void:
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore == null:
		return
	var janela := arvore.root

	# O jogo é desenhado numa área de 1152x648; o Godot escala para qualquer janela
	janela.content_scale_size = Vector2i(1152, 648)
	janela.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	janela.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP

	if tela_cheia:
		janela.mode = Window.MODE_FULLSCREEN
	else:
		janela.mode = Window.MODE_WINDOWED
		# A janela nunca passa da área útil da tela (sem a barra de tarefas e o título)
		var util := DisplayServer.screen_get_usable_rect()
		var tamanho: Vector2i = RESOLUCOES[indice_resolucao]
		tamanho = Vector2i(mini(tamanho.x, util.size.x - 16), mini(tamanho.y, util.size.y - 60))
		var posicao := util.position + ((util.size - tamanho) / 2).max(Vector2i.ZERO)
		# O tamanho é aplicado no quadro seguinte, depois que o modo de janela termina de trocar
		janela.call_deferred("set_size", tamanho)
		janela.call_deferred("set_position", posicao)

	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))


# ---------- Carregar os Resources ----------

static func _carregar_pasta(pasta: String) -> Array:
	var resultado: Array = []
	var arquivos := Array(DirAccess.get_files_at(pasta))
	arquivos.sort()    # por isso os arquivos têm prefixo numérico (01_, 02_...)
	for arquivo in arquivos:
		var nome: String = arquivo.trim_suffix(".remap")
		if nome.ends_with(".tres"):
			var recurso = load(pasta + nome)
			if recurso != null:
				resultado.append(recurso)
	return resultado


static func todas_classes() -> Array[ClasseJogador]:
	if _classes.is_empty():
		for r in _carregar_pasta(PASTA_CLASSES):
			if r is ClasseJogador:
				_classes.append(r)
	return _classes


static func todas_melhorias() -> Array[Melhoria]:
	if _melhorias.is_empty():
		for r in _carregar_pasta(PASTA_MELHORIAS):
			if r is Melhoria:
				_melhorias.append(r)
	return _melhorias


static func classe(id: String) -> ClasseJogador:
	for c in todas_classes():
		if c.id == id:
			return c
	return null


static func melhoria_por_id(id: String) -> Melhoria:
	for m in todas_melhorias():
		if m.id == id:
			return m
	return null


# ---------- Classes ----------

static func classe_desbloqueada(id: String) -> bool:
	return id in classes_desbloqueadas


static func desbloquear_classe(c: ClasseJogador) -> bool:
	if classe_desbloqueada(c.id) or ouro < Moedas.em_cobre(c.custo_desbloqueio):
		return false
	ouro -= Moedas.em_cobre(c.custo_desbloqueio)
	classes_desbloqueadas.append(c.id)
	salvar()
	return true


# ---------- Melhorias ----------

static func nivel_melhoria(id: String) -> int:
	return int(melhorias.get(id, 0))


static func custo_melhoria(m: Melhoria) -> int:
	return Moedas.em_cobre(m.custo_base + m.custo_por_nivel * nivel_melhoria(m.id))


# A melhoria "pai" precisa estar no nível exigido (a árvore vem de arvore_layout.gd)
static func requisito_cumprido(m: Melhoria) -> bool:
	var pai := ArvoreLayout.pai(m)
	return pai == "" or nivel_melhoria(pai) >= ArvoreLayout.nivel_pai(m)


# Devolve "" se pode comprar; senão, o motivo
static func motivo_bloqueio(m: Melhoria) -> String:
	if nivel_melhoria(m.id) >= m.nivel_max:
		return "Nível máximo"
	if not requisito_cumprido(m):
		var pai := ArvoreLayout.pai(m)
		var req := melhoria_por_id(pai)
		var nome := req.nome if req else pai
		return "Requer %s (nível %d)" % [nome, ArvoreLayout.nivel_pai(m)]
	if ouro < custo_melhoria(m):
		return "Ouro insuficiente"
	return ""


static func comprar_melhoria(m: Melhoria) -> bool:
	if motivo_bloqueio(m) != "":
		return false
	ouro -= custo_melhoria(m)
	melhorias[m.id] = nivel_melhoria(m.id) + 1
	salvar()
	return true


# Soma o efeito de todas as melhorias compradas que valem para esta classe
static func efeito_total(id_efeito: String, id_classe: String) -> float:
	var total := 0.0
	for m in todas_melhorias():
		if m.id_efeito == id_efeito and (m.classe == "" or m.classe == id_classe):
			total += m.valor * nivel_melhoria(m.id)
	return total


# ---------- Fim da partida ----------

static func registrar_run(nivel: int, ouro_ganho: int, venceu := false, contar_estatisticas := true) -> void:
	ouro += ouro_ganho
	melhor_nivel = maxi(melhor_nivel, nivel)
	# Estatísticas: em cada nível, quantas vezes chegou e quantas vezes passou
	# (abandonar uma partida não conta como derrota)
	for n in range(1, (nivel + 1) if contar_estatisticas else 1):
		estat_tentativas[n] = int(estat_tentativas.get(n, 0)) + 1
		if n < nivel or venceu:
			estat_passou[n] = int(estat_passou.get(n, 0)) + 1
	if venceu:
		vitorias += 1
	salvar()
