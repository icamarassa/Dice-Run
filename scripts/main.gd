extends Node2D

signal escolha_feita

enum TipoCasa { NEUTRA, BUFF, ESPINHOS, VENENO, FOGO, ALCAPAO, GELO, BAU }

const CENA_MENU := "res://scenes/menu.tscn"

var total_casas := 15
const TAMANHO_CASA := 64
const ESPACO := 8
const ORIGEM := Vector2(36, 380)

# Metade da janela (1152x648)
const METADE_LARGURA := 576.0
const METADE_ALTURA := 324.0

const VIDA_INICIAL := 10
const DANO_BASE := 5                 # golpe mínimo
const DANO_PCT_BASE := 0.31          # os golpes também tiram uma % da vida máxima...
const DANO_PCT_POR_NIVEL := 0.028    # ...que sobe 2,8 pontos percentuais por nível
const CURA_POR_NIVEL := 0.5          # o curativo melhora 0,5 PV por nível

const CASAS_PARA_REGEN := 5
const REGEN_MAX := 2                 # a regeneração nunca passa de +2
const REGEN_BASE_POR_NIVEL := 3.0    # e cura no máximo isto (+0,3 por nível) a cada nível
const REGEN_EXTRA_POR_NIVEL := 0.3
const DESCANSO_PCT := 0.4            # ao subir de nível, você recupera 40% da vida máxima
const PENALIDADE_ABANDONO := 0.5     # quem abandona a partida perde metade do ouro

# ---------- Ouro ----------
const OURO_BAU_BASE := 8
const OURO_BAU_POR_NIVEL := 3
const OURO_POR_NIVEL_FINAL := 6      # bônus ao fim da partida, por nível alcançado
const OURO_VITORIA := 150            # bônus por zerar o jogo

# ---------- Baú ----------
const PESO_BAU := {"cobre": 40.0, "prata": 30.0, "ouro": 12.0, "item": 12.0}
const CHANCE_DESARMAR_MIMICO := 0.6   # quem detecta mímicos pode desarmá-los
const PESO_MIMICO_BASE := 4.0         # a chance de mímico sobe com o nível
const PESO_MIMICO_POR_NIVEL := 0.25
# Quanto vale, em peças de ouro (por enquanto), cada raridade de item
const VALOR_ITEM_GP := {"Comum": 1.0, "Rara": 2.5, "Epica": 6.0, "Lendaria": 15.0}

# ---------- Fim do jogo ----------
const NIVEL_MAXIMO := 30
# O tamanho do tabuleiro acompanha o seu dado: sempre cerca de "TURNOS" jogadas por nível,
# então dado grande não encurta a fase (as últimas fases continuam tensas).
const TURNOS_BASE_NIVEL := 7
const TOTAL_CASAS_MIN := 15
const TOTAL_CASAS_MAX := 140

# ---------- Geração do tabuleiro ----------
# O número de casas de cada tipo é FIXO por nível (em vez de sorteado casa a casa),
# o que evita fases impossíveis e fases fáceis demais. No nível 1: 4 perigos e 4 buffs.
const DENSIDADE_PERIGO_BASE := 0.28   # menos perigos, mas cada um pesa mais
const DENSIDADE_PERIGO_POR_NIVEL := 0.008
const DENSIDADE_PERIGO_MAX := 0.38
const DENSIDADE_BUFF_INICIAL := 0.30   # buffs ficam mais raros conforme você avança
const DENSIDADE_BUFF_FINAL := 0.20
const NIVEL_BUFF_FINAL := 15
const DENSIDADE_BAU := 0.08

# ---------- Armadilhas ----------
const MULT_FOGO := 1.5               # o fogo bate mais forte que os espinhos
const FOGO_PISO := 0.20              # ...e nunca tira menos que 20% da vida máxima
const PASSAGEM_ESPINHOS := 0.35      # passando por espinhos: 35% do dano normal
const VENENO_TURNOS := 4
const VENENO_TURNOS_MAX := 8
const VENENO_FRACAO := 0.4           # dano do veneno por turno = 40% do dano do nível
const VENENO_PISO := 0.03            # ...e nunca menos que 3% da vida máxima
const VENENO_NIVEL_FORTE := 10       # a partir deste nível o veneno pesa mais
const VENENO_MULT_FORTE := 1.5
const VENENO_PILHAS_MAX := 10        # cada acúmulo soma +1 de dano por turno
const QUEIMADURA_TURNOS := 2         # o fogo continua queimando depois do golpe
const QUEIMADURA_FRACAO := 0.25      # dano da queimadura = 25% do golpe de fogo
const POSTURA_CASAS_RECARGA := 14    # a Postura de Ferro recarrega a cada 14 casas
const POSTURA_DURACAO := 2           # e dura 2 jogadas
const REDUCAO_QUEDA_MAX := 2

# nivel_min: nível em que a armadilha aparece pela primeira vez
# peso_ini -> peso_fim: a chance dela ser sorteada muda até o nivel_pleno
const ARMADILHAS := {
	TipoCasa.ESPINHOS: {"nome": "Espinhos", "sigla": "ESP", "cor": Color(0.75, 0.25, 0.25),
		"nivel_min": 1, "nivel_pleno": 15, "peso_ini": 100.0, "peso_fim": 30.0},
	TipoCasa.VENENO: {"nome": "Veneno", "sigla": "VEN", "cor": Color(0.55, 0.72, 0.12),
		"nivel_min": 3, "nivel_pleno": 12, "peso_ini": 25.0, "peso_fim": 60.0},
	TipoCasa.FOGO: {"nome": "Fogo", "sigla": "FOGO", "cor": Color(0.95, 0.5, 0.1),
		"nivel_min": 3, "nivel_pleno": 15, "peso_ini": 20.0, "peso_fim": 55.0},
	TipoCasa.ALCAPAO: {"nome": "Alçapão", "sigla": "QUEDA", "cor": Color(0.22, 0.22, 0.28),
		"nivel_min": 3, "nivel_pleno": 15, "peso_ini": 15.0, "peso_fim": 30.0},
	TipoCasa.GELO: {"nome": "Gelo", "sigla": "GELO", "cor": Color(0.45, 0.78, 0.95),
		"nivel_min": 5, "nivel_pleno": 18, "peso_ini": 15.0, "peso_fim": 40.0},
}

# Casas que não são armadilhas nem buffs
const CASAS_ESPECIAIS := {
	TipoCasa.BAU: {"nome": "Baú", "sigla": "BAÚ", "cor": Color(0.85, 0.62, 0.12)},
}

# ---------- Defesa ----------
# Armadura: quanto mais você acumula, menos ela rende (nunca chega a 100%)
const ARMADURA_K := 6.0
const ARMADURA_K_POR_NIVEL := 0.6
const REDUCAO_MAX := 0.6
const RESIST_MAX := 0.6

# O dado só pode evoluir para o tamanho X a partir do nível Y
const NIVEL_MIN_DADO := {4: 3, 6: 6, 8: 10, 10: 14, 12: 18, 20: 24}

const PASTA_BUFFS := "res://dados/buffs/"

# ---------- Interface ----------
const MESA_POS := Vector2(376, 76)    # mesa do dado, centralizada na tela de 1152
const DICA_POS := Vector2(0, 576)
const BARRA_POS := Vector2(74, 18)
const BARRA_TAM := Vector2(250, 28)
const SEGUNDOS_PARA_DICA := 7.0

const COR_AVISO := Color(1.0, 0.9, 0.4)
const COR_AVISO_MAL := Color(1.0, 0.5, 0.45)
const COR_AVISO_BOM := Color(0.5, 1.0, 0.6)
const COR_OURO := Color(1.0, 0.85, 0.3)
const COR_PLIM := Color(1.0, 0.9, 0.4)
const DURACAO_AVISO := 2.8

const COR_VIDA_BOA := Color(0.25, 0.8, 0.35)
const COR_VIDA_MEDIA := Color(0.95, 0.8, 0.2)
const COR_VIDA_BAIXA := Color(0.9, 0.2, 0.2)

const CORES := {
	TipoCasa.NEUTRA: Color(0.319, 0.267, 0.45, 1.0),
	TipoCasa.BUFF: Color(0.2, 0.65, 0.3),
}

# Nome e cor do "tema" mostrado no topo da tela, conforme o nível (depois serão os mundos)
const TEMAS_NIVEL := [
	{"ate": 5, "nome": "Campo de Treinamento", "cor": Color(0.6, 0.95, 0.6)},
	{"ate": 10, "nome": "Catacumbas", "cor": Color(0.95, 0.9, 0.5)},
	{"ate": 15, "nome": "Vulcão", "cor": Color(1.0, 0.6, 0.3)},
	{"ate": 20, "nome": "Tundra Congelante", "cor": Color(0.6, 0.85, 1.0)},
	{"ate": 25, "nome": "Abismo", "cor": Color(0.75, 0.5, 0.95)},
	{"ate": 999, "nome": "Trono do Dragão", "cor": Color(0.95, 0.3, 0.3)},
]

# ---------- Raridades ----------
const RARIDADES := {
	"Comum": {"nome": "Comum", "cor": Color(0.72, 0.72, 0.78)},
	"Rara": {"nome": "Rara", "cor": Color(0.3, 0.6, 1.0)},
	"Epica": {"nome": "Épica", "cor": Color(0.72, 0.38, 0.95)},
	"Lendaria": {"nome": "Lendária", "cor": Color(1.0, 0.72, 0.15)},
}

# Chances (pesos) no nível 1 e no nível NIVEL_TETO. Entre os dois, o jogo faz a média.
const NIVEL_TETO := 30
const PESOS_INICIAIS := {"Comum": 87.0, "Rara": 10.0, "Epica": 2.0, "Lendaria": 1.0}
const PESOS_NIVEL_MAX := {"Comum": 45.0, "Rara": 30.0, "Epica": 18.0, "Lendaria": 7.0}

# A frase mostrada é a do maior nível que já foi alcançado
const FRASES_NIVEL := {
	2: "Os perigos aumentaram...",
	3: "A batalha não é mais uma escolha, é uma obrigação.",
	5: "Não há lugar seguro",
	10: "As trevas surgem",
	15: "Tem certeza que quer continuar?",
	20: "Quando se olha para o abismo, ele te olha de volta",
	25: "Cada passo pode ser o último",
}
const COR_FRASE_INICIAL := Color(0.85, 0.85, 0.9)
const COR_FRASE_FINAL := Color(0.9, 0.15, 0.15)

# ---------- Estado do jogo ----------
var dado := Dado.new()
var classe_jogador: ClasseJogador
var cor_marcador := Color.RED
var nivel := 1
var posicao_atual := 0
var vida := VIDA_INICIAL
var vida_maxima := VIDA_INICIAL
var armadura := 0
var resist_veneno := 0.0
var resist_fogo := 0.0
var regen_valor := 0
var regen_orcamento := 0.0           # quanto a regeneração ainda pode curar neste nível
var escudo_max := 0
var escudo_cargas := 0
var postura_cargas := 0              # Postura de Ferro (Cavaleiro)
var postura_max := 0
var postura_progresso := 0           # casas andadas desde a última recarga
var postura_recarga := POSTURA_CASAS_RECARGA
var postura_duracao := POSTURA_DURACAO
var postura_turnos := 0              # jogadas que ainda faltam com a Postura ativa
var postura_armadura := 0
var veneno_turnos := 0
var veneno_dano := 0
var lentidao := 0                    # casas a menos na próxima jogada (gelo)
var bonus_movimento := 0             # casas a mais na próxima jogada (Impulso)
var ignora_passagem := false
var esquiva := 0.0                   # chance de evitar dano físico e de fogo (Ladino)
var bonus_cura := 0                  # Medicina
var veneno_menos := 0                # Sobrevivência
var descanso_pct_bonus := 0.0        # Dados de Vida
var hp_a_cada_3 := 0                 # Robustez Anã
var folego_pct := 0.0                # Retomar o Fôlego (Cavaleiro)
var folego_usado := false
var uncanny := 0.0                   # Esquiva Sobrenatural (Ladino)
var uncanny_usado := false
var meio_escudo := 0                 # próximo golpe causa metade do dano
var meio_escudo_prece := 0           # Escudo da Fé (Sacerdote)
var ignora_gelo := false
var reducao_queda := 0
var renascimentos := 0
var bonus_rara := 0.0                # pontos extras de chance de carta Rara
var bonus_epica := 0.0
var bonus_lendaria := 0.0
var passagem_mult := 1.0             # Ladino: espinhos causam menos dano ao passar
var veneno_pilhas := 0
var queimadura_turnos := 0
var queimadura_dano := 0
var casa_hover := -1
var aura: AuraMarcador
var bonus_descanso := 0
var opcoes_extra := 0
var bonus_ouro := 0.0
var ouro_run := 0
var hab_usos := 0
var hab_usos_max := 0
var hab_forca := 0
var passos_totais := 0
var passos_para_escudo := 0
var tipos_casas: Array[int] = []
var todos_buffs: Array[Buff] = []
var unicos_pegos: Array[String] = []
var ocupado := false
var jogo_terminou := false
var escolha_ativa := false
var buffs_pegos := 0

# ---------- Nós criados por código ----------
var overlay_atual: ColorRect
var dado_fisico: DadoFisico
var botao_habilidade: BotaoIcone
var botao_status: BotaoIcone
var dica_ui: PainelDica
var label_hp: Label
var label_nivel: Label
var hud_moedas: MoedasHud             # dinheiro total no HUD (ouro, prata, cobre)
var camada_efeitos: CanvasLayer
var casas_nos: Array[ColorRect] = []
var casas_usadas := {}                # casas de melhoria e de baú já aproveitadas neste nível
var detecta_mimico := false           # Ladino: enxerga e pode desarmar mímicos
var _congelado_visual := false
var dica_rolar: Label
var painel_status: PanelContainer
var label_status: Label
var caixa_avisos: VBoxContainer
var barra_dano: ProgressBar
var estilo_fill: StyleBoxFlat
var timer_dica: Timer
var tween_camera: Tween
var tween_dica: Tween
var tween_botao: Tween
var tween_barra: Tween

@onready var tabuleiro: Node2D = $Tabuleiro
@onready var marcador: ColorRect = $Marcador
@onready var camera: Camera2D = $Camera2D
@onready var botao_rolar: Button = $UI/BotaoRolar
@onready var label_vida: Label = $UI/LabelVida
@onready var barra_vida: ProgressBar = $UI/BarraVida


func _ready() -> void:
	randomize()
	Salvamento.carregar()
	_esconder_nos_antigos()
	_criar_fundo()
	_criar_camada_efeitos()
	_organizar_interface()
	_criar_barras()
	_criar_hud()
	_criar_painel_status()
	_criar_dado_fisico()
	_criar_avisos()
	_criar_dica()

	_carregar_buffs()
	_aplicar_classe_e_melhorias()
	_criar_aura()
	_criar_botao_habilidade()
	_montar_nivel()
	hud_moedas.definir(Salvamento.ouro + ouro_run, false)
	botao_rolar.pressed.connect(_on_botao_rolar_pressed)

	timer_dica = Timer.new()
	timer_dica.wait_time = SEGUNDOS_PARA_DICA
	timer_dica.timeout.connect(_on_timer_dica)
	add_child(timer_dica)
	timer_dica.start()

	dado_fisico.habilitado = true
	_pulsar_botao(true)
	_mostrar_dica()


func _input(event: InputEvent) -> void:
	# Passar o mouse sobre uma casa mostra o que ela faz
	if event is InputEventMouseMotion and not get_tree().paused:
		_atualizar_dica_casa()

	# F11 alterna tela cheia
	var tecla := event as InputEventKey
	if tecla and tecla.pressed and not tecla.echo and tecla.keycode == KEY_F11:
		Salvamento.tela_cheia = not Salvamento.tela_cheia
		Salvamento.aplicar_opcoes()
		Salvamento.salvar()

	# TAB mostra ou esconde a lista de modificadores
	if tecla and tecla.pressed and not tecla.echo and tecla.keycode == KEY_TAB and not get_tree().paused:
		_alternar_status()
		get_viewport().set_input_as_handled()

	# ESC abre o menu de pausa
	if event.is_action_pressed("ui_cancel") and not get_tree().paused and not jogo_terminou:
		_abrir_pausa()
		get_viewport().set_input_as_handled()


# ======================================================
#  PAUSA
# ======================================================

# ======================================================
#  DESCRIÇÃO DAS CASAS (ao passar o mouse)
# ======================================================

func _atualizar_dica_casa() -> void:
	if get_tree().paused or escolha_ativa or jogo_terminou:
		_esconder_dica_casa()
		return

	var pos := get_global_mouse_position()          # coordenadas do mundo (com a câmera)
	var passo := TAMANHO_CASA + ESPACO
	var relativo := pos.x - ORIGEM.x
	var indice := floori(relativo / passo)
	var dentro := relativo >= 0.0 and fmod(relativo, passo) <= TAMANHO_CASA \
		and pos.y >= ORIGEM.y and pos.y <= ORIGEM.y + TAMANHO_CASA \
		and indice >= 0 and indice < tipos_casas.size()
	if not dentro:
		_esconder_dica_casa()
		return
	if indice == casa_hover:
		return

	casa_hover = indice
	var info := _descricao_casa(tipos_casas[indice])
	if casas_usadas.has(indice):
		info = ["Casa usada", "Você já aproveitou esta casa neste nível.", "", Color(0.6, 0.6, 0.68)]
	var canto := get_canvas_transform() * Vector2(ORIGEM.x + indice * passo, ORIGEM.y)
	dica_ui.mostrar(info[0], info[1], info[2], info[3], COR_OURO, Rect2(canto, Vector2(TAMANHO_CASA, TAMANHO_CASA)))


func _esconder_dica_casa() -> void:
	if casa_hover != -1:
		casa_hover = -1
		dica_ui.esconder()


# Devolve [título, texto, rodapé, cor]
func _descricao_casa(tipo: int) -> Array:
	var dn := _dano_do_nivel()
	match tipo:
		TipoCasa.BUFF:
			var c := _chances_raridade()
			var rodape := "Comum %d%%  •  Rara %d%%\nÉpica %d%%  •  Lendária %d%%" % [
				roundi(c["Comum"]), roundi(c["Rara"]), roundi(c["Epica"]), roundi(c["Lendaria"])]
			return ["Casa de melhoria", "Escolha 1 entre %d melhorias." % mini(3 + opcoes_extra, 4), rodape, Color(0.4, 0.9, 0.5)]

		TipoCasa.BAU:
			var partes_bau: PackedStringArray = []
			for premio in _premios_visiveis(_premios_do_bau()):
				partes_bau.append("%s %d%%" % [premio["nome"], roundi(float(premio["chance"]))])
			var media := Moedas.formatar(roundi(_valor_base_bau() * (1.0 + bonus_ouro)))
			return ["Baú", "Roleta de prêmios:\n" + "  •  ".join(partes_bau) + "\nValor médio: cerca de %s." % media,
				"Cuidado: pode ser um mímico!", CASAS_ESPECIAIS[TipoCasa.BAU]["cor"]]

		TipoCasa.ESPINHOS:
			var pouso := _dano_reduzido(dn, "fisico")
			var passar := 0
			if not ignora_passagem:
				passar = _dano_reduzido(maxi(int(dn * PASSAGEM_ESPINHOS * passagem_mult), 1), "fisico")
			return ["Espinhos", "Ao pousar: %d de dano físico (já com a sua armadura).\nAo só passar por cima: %d." % [pouso, passar],
				"A Postura de Ferro e os escudos bloqueiam o pouso.", ARMADILHAS[TipoCasa.ESPINHOS]["cor"]]

		TipoCasa.VENENO:
			var tique := _dano_reduzido(_veneno_tick(_dano_veneno_base(), 1), "veneno")
			var turnos := maxi(ceili(VENENO_TURNOS * (1.0 - resist_veneno)) - veneno_menos, 1)
			return ["Veneno", "Envenena por %d turnos: %d de dano por turno, e +1 a cada acúmulo.\nEnquanto envenenado, você não regenera." % [turnos, tique],
				"Escudos não protegem contra o veneno.", ARMADILHAS[TipoCasa.VENENO]["cor"]]

		TipoCasa.FOGO:
			var golpe := _dano_reduzido(_dano_fogo(), "fogo")
			var queima := _dano_reduzido(maxi(roundi(_dano_fogo() * QUEIMADURA_FRACAO), 1), "fogo")
			return ["Fogo", "Ao pousar: %d de dano de fogo (com a sua resistência).\nDepois queima: %d por turno, por %d turnos." % [golpe, queima, QUEIMADURA_TURNOS],
				"A Postura bloqueia o golpe, mas não a queimadura.", ARMADILHAS[TipoCasa.FOGO]["cor"]]

		TipoCasa.ALCAPAO:
			return ["Alçapão", "Você cai %d casas, e se cair em outra armadilha, ela também te atinge." % _recuo_efetivo(),
				"A queda aumenta nos níveis 10 e 20.", ARMADILHAS[TipoCasa.ALCAPAO]["cor"]]

		TipoCasa.GELO:
			if ignora_gelo:
				return ["Gelo", "Seus calçados térmicos te protegem.", "", ARMADILHAS[TipoCasa.GELO]["cor"]]
			return ["Gelo", "Sua próxima jogada anda %d casas a menos." % _lentidao_do_nivel(),
				"O atraso aumenta nos níveis 5, 10, 15 e 20.", ARMADILHAS[TipoCasa.GELO]["cor"]]

	return ["Casa segura", "Nada acontece aqui.", "", Color(0.75, 0.7, 0.9)]


func _calcular_ouro_total() -> int:
	var ouro_nivel := roundi((nivel - 1) * OURO_POR_NIVEL_FINAL * Moedas.COBRE_POR_OURO * (1.0 + bonus_ouro))
	return ouro_run + ouro_nivel


func _abrir_pausa() -> void:
	get_tree().paused = true      # congela tweens, timers e o dado
	var pausa := MenuPausa.new()
	pausa.configurar(_calcular_ouro_total(), PENALIDADE_ABANDONO)
	pausa.continuar.connect(_on_pausa_continuar.bind(pausa))
	pausa.abandonar.connect(_on_pausa_abandonar)
	pausa.sair.connect(_on_pausa_sair)
	$UI.add_child(pausa)


func _on_pausa_continuar(pausa: Control) -> void:
	pausa.queue_free()
	get_tree().paused = false


# Abandonar: você volta ao menu levando só parte do ouro da partida
func _encerrar_partida_abandonada() -> void:
	jogo_terminou = true
	var ouro_levado := roundi(_calcular_ouro_total() * (1.0 - PENALIDADE_ABANDONO))
	Salvamento.registrar_run(nivel, ouro_levado, false, false)
	get_tree().paused = false


func _on_pausa_abandonar() -> void:
	_encerrar_partida_abandonada()
	get_tree().change_scene_to_file(CENA_MENU)


func _on_pausa_sair() -> void:
	_encerrar_partida_abandonada()
	get_tree().quit()


# ======================================================
#  CLASSE E MELHORIAS PERMANENTES
# ======================================================

# Junta tudo que o jogador começa tendo: classe + melhorias compradas no menu
func _aplicar_classe_e_melhorias() -> void:
	var classe := Salvamento.classe(Salvamento.classe_atual)
	if classe == null and not Salvamento.todas_classes().is_empty():
		classe = Salvamento.todas_classes()[0]
	classe_jogador = classe
	var id := classe.id if classe else ""

	var vida_base := VIDA_INICIAL
	if classe:
		vida_base = classe.vida_inicial
		armadura = classe.armadura_inicial
		resist_veneno = classe.resist_veneno
		resist_fogo = classe.resist_fogo
		dado.lados = classe.dado_inicial
		dado.rerrola_ate = classe.rerrola_inicial
		cor_marcador = classe.cor
		hab_usos_max = classe.usos_habilidade
		for passiva in classe.passiva.split(",", false):
			match passiva.strip_edges():
				"regen":
					regen_valor += 1
				"pes_leves":
					ignora_passagem = true
				"esquiva":
					esquiva = 0.40
				"sorte":
					_somar_sorte(2.0)
				"pes_meio":
					passagem_mult = 0.5
				"detecta_mimico":
					detecta_mimico = true
				"gelo":
					ignora_gelo = true

	vida_maxima = vida_base + int(Salvamento.efeito_total("vida_inicial", id))
	vida = vida_maxima
	armadura += int(Salvamento.efeito_total("armadura_inicial", id))

	var elemental := Salvamento.efeito_total("resist_elemental_inicial", id) / 100.0
	resist_veneno = _somar_resist(resist_veneno, Salvamento.efeito_total("resist_veneno_inicial", id) / 100.0)
	resist_veneno = _somar_resist(resist_veneno, elemental)
	resist_fogo = _somar_resist(resist_fogo, Salvamento.efeito_total("resist_fogo_inicial", id) / 100.0)
	resist_fogo = _somar_resist(resist_fogo, elemental)

	dado.rerrola_ate += int(Salvamento.efeito_total("rerrola_inicial", id))
	_somar_sorte(Salvamento.efeito_total("sorte_inicial", id))
	bonus_descanso += int(Salvamento.efeito_total("descanso_inicial", id))
	opcoes_extra += int(Salvamento.efeito_total("opcoes_extra_inicial", id))
	bonus_ouro = Salvamento.efeito_total("bonus_ouro", id) / 100.0
	hab_usos_max += int(Salvamento.efeito_total("habilidade_usos", id))
	hab_forca = int(Salvamento.efeito_total("habilidade_forca", id))
	hab_usos = hab_usos_max

	# Postura de Ferro: funciona por cargas que recarregam com as casas andadas
	if classe and classe.id_habilidade == "postura_ferro":
		postura_max = 1 + int(Salvamento.efeito_total("habilidade_usos", id))
		postura_cargas = postura_max
		postura_recarga = maxi(POSTURA_CASAS_RECARGA - int(Salvamento.efeito_total("postura_recarga", id)), 6)
		postura_duracao = POSTURA_DURACAO + int(Salvamento.efeito_total("postura_duracao", id))
		postura_armadura = int(Salvamento.efeito_total("postura_armadura", id))

	# Melhorias permanentes inspiradas em D&D
	bonus_cura = int(Salvamento.efeito_total("bonus_cura", id))
	veneno_menos = int(Salvamento.efeito_total("veneno_menos_turnos", id))
	reducao_queda = mini(reducao_queda + int(Salvamento.efeito_total("queda_menos", id)), REDUCAO_QUEDA_MAX)
	descanso_pct_bonus = Salvamento.efeito_total("descanso_pct_extra", id) / 100.0
	hp_a_cada_3 = int(Salvamento.efeito_total("vida_a_cada_3_niveis", id))
	folego_pct = Salvamento.efeito_total("segundo_folego", id) / 100.0
	esquiva = minf(esquiva + Salvamento.efeito_total("evasao", id) / 100.0, 0.6)
	uncanny = Salvamento.efeito_total("esquiva_sobrenatural", id) / 100.0
	meio_escudo_prece = int(Salvamento.efeito_total("escudo_da_fe", id))

	marcador.color = cor_marcador


# ======================================================
#  HABILIDADE ATIVA
# ======================================================

func _criar_aura() -> void:
	aura = AuraMarcador.new()
	aura.position = marcador.size / 2.0
	marcador.add_child(aura)
	marcador.pivot_offset = Vector2(marcador.size.x / 2.0, marcador.size.y)    # amassa a partir do chão


func _criar_botao_habilidade() -> void:
	botao_habilidade = BotaoIcone.new()

	# Cada habilidade tem seu ícone
	var tipo_icone := "estrela"
	var cor_icone := Color(1.0, 0.85, 0.3)
	if classe_jogador:
		match classe_jogador.id_habilidade:
			"postura_ferro":
				tipo_icone = "escudo"
				cor_icone = Color(0.6, 0.72, 0.92)
			"impulso":
				tipo_icone = "seta"
				cor_icone = Color(0.5, 0.95, 0.6)
			"prece":
				tipo_icone = "cruz"
				cor_icone = Color(1.0, 0.9, 0.5)

	botao_habilidade.configurar(tipo_icone, cor_icone, 60.0)
	botao_habilidade.position = Vector2(663, 502)
	botao_habilidade.pressionado.connect(_usar_habilidade)
	botao_habilidade.dica_pedida.connect(_on_dica_habilidade)
	botao_habilidade.visible = classe_jogador != null
	$UI.add_child(botao_habilidade)


func _atualizar_botao_habilidade() -> void:
	if botao_habilidade == null or classe_jogador == null:
		return
	var bloqueada := ocupado or jogo_terminou or escolha_ativa
	if classe_jogador.id_habilidade == "postura_ferro":
		var pode := postura_cargas > 0 and postura_turnos <= 0 and not bloqueada
		# Número flutuante: azul = casas que faltam para recarregar; dourado = jogadas restantes da Postura
		var sub := ""
		var cor_sub := Color(0.6, 0.9, 1.0)
		if postura_turnos > 0:
			sub = "%d" % postura_turnos
			cor_sub = Color(1.0, 0.9, 0.5)
		elif postura_cargas < postura_max:
			sub = "%d" % (postura_recarga - postura_progresso)
		botao_habilidade.atualizar(not pode, postura_cargas, pode, sub, cor_sub)
	else:
		botao_habilidade.atualizar(bloqueada or hab_usos <= 0, hab_usos, hab_usos > 0 and not bloqueada)


# Descrição da habilidade com os números já ajustados pelas melhorias
func _descricao_habilidade() -> String:
	match classe_jogador.id_habilidade:
		"postura_ferro":
			var texto_postura := "Por %d jogadas, bloqueia o dano direto das armadilhas (veneno e queimadura continuam)." % postura_duracao
			if postura_armadura > 0:
				texto_postura += " +%d de armadura enquanto ativa." % postura_armadura
			if hab_forca > 0:
				texto_postura += " Ao bloquear, você recupera %d PV." % (2 * hab_forca)
			return texto_postura
		"impulso":
			return "Sua próxima jogada anda +%d casas." % (2 + hab_forca)
		"prece":
			var texto := "Cura %d%% da vida máxima e remove veneno e gelo." % roundi((0.25 + 0.10 * hab_forca) * 100.0)
			if meio_escudo_prece > 0:
				texto += " O próximo golpe causa metade do dano."
			return texto
	return classe_jogador.descricao_habilidade


func _on_dica_habilidade(mostrar: bool, no: Control) -> void:
	if not mostrar:
		dica_ui.esconder()
		return
	var rodape := "Usos neste nível: %d / %d" % [hab_usos, hab_usos_max]
	if classe_jogador.id_habilidade == "postura_ferro":
		rodape = "Cargas: %d / %d" % [postura_cargas, postura_max]
		if postura_cargas < postura_max:
			rodape += "   (próxima em %d casas)" % (postura_recarga - postura_progresso)
		if postura_turnos > 0:
			rodape += "\nATIVA por mais %d jogada(s)" % postura_turnos
	dica_ui.mostrar(classe_jogador.nome_habilidade, _descricao_habilidade(), rodape,
		botao_habilidade.cor, COR_OURO, no.get_global_rect())


func _on_dica_status(mostrar: bool, no: Control) -> void:
	if not mostrar:
		dica_ui.esconder()
		return
	dica_ui.mostrar("Modificadores", "Atributos, resistências e efeitos ativos da sua partida.",
		"Clique (ou Tab) para abrir a lista", Color.WHITE, COR_OURO, no.get_global_rect())


func _usar_postura() -> void:
	if ocupado or jogo_terminou or escolha_ativa:
		return
	if postura_turnos > 0:
		_aviso("A Postura de Ferro já está ativa.", COR_AVISO)
		return
	if postura_cargas <= 0:
		_aviso("Sem cargas de Postura. Recarrega em %d casas." % (postura_recarga - postura_progresso), COR_AVISO_MAL)
		return
	postura_cargas -= 1
	postura_turnos = postura_duracao
	_aviso("Postura de Ferro ativa por %d jogadas!" % postura_duracao, COR_AVISO_BOM)
	_atualizar_status()


func _passar_turno_da_postura() -> void:
	if postura_turnos > 0:
		postura_turnos -= 1
		if postura_turnos <= 0:
			_aviso("A Postura de Ferro terminou.", COR_AVISO)
		_atualizar_status()


func _usar_habilidade() -> void:
	if classe_jogador and classe_jogador.id_habilidade == "postura_ferro":
		_usar_postura()
		return
	if classe_jogador == null or ocupado or jogo_terminou or escolha_ativa or hab_usos <= 0:
		return
	hab_usos -= 1

	match classe_jogador.id_habilidade:
		"postura_ferro":
			pass      # a Postura de Ferro usa _usar_postura()
		"impulso":
			bonus_movimento += 2 + hab_forca
			_aviso("Impulso! Sua próxima jogada anda +%d casas." % bonus_movimento, COR_AVISO_BOM)
		"prece":
			var porcentagem := 0.25 + 0.10 * hab_forca
			var cura := maxi(int(vida_maxima * porcentagem), 1)
			vida = mini(vida + cura, vida_maxima)
			veneno_turnos = 0
			veneno_dano = 0
			veneno_pilhas = 0
			lentidao = 0
			queimadura_turnos = 0
			queimadura_dano = 0
			_aviso("Prece: +%d PV, e você se purificou." % cura, COR_AVISO_BOM)
			_efeito_cura()
			if meio_escudo_prece > 0:
				meio_escudo += meio_escudo_prece
				_aviso("Escudo da Fé: o próximo golpe causará metade do dano.", COR_AVISO_BOM)
		_:
			push_warning("Habilidade desconhecida: " + classe_jogador.id_habilidade)
	_atualizar_vida()


# ======================================================
#  INTERFACE
# ======================================================

# O LabelResultado e o BotaoReiniciar foram substituídos por avisos e pela tela de morte.
# Você pode apagá-los da cena; enquanto isso, só escondemos.
func _esconder_nos_antigos() -> void:
	for nome in ["LabelResultado", "BotaoReiniciar", "LabelVida"]:
		if $UI.has_node(nome):
			($UI.get_node(nome) as CanvasItem).hide()


func _organizar_interface() -> void:
	# Barra de ação centralizada embaixo: [ ROLAR ] [habilidade]
	botao_rolar.text = "ROLAR"
	botao_rolar.custom_minimum_size = Vector2(220, 64)
	botao_rolar.size = Vector2(220, 64)
	botao_rolar.position = Vector2(429, 500)
	botao_rolar.pivot_offset = Vector2(110, 32)
	_estilizar_botao_dourado(botao_rolar, 30)


# Estas três funções agora só repassam para o arquivo estilo.gd (usado também pelo menu)
func _estilizar_botao_dourado(botao: Button, tamanho_fonte := 28) -> void:
	Estilo.botao_dourado(botao, tamanho_fonte)


func _novo_label(texto: String, tamanho: int, cor := Color.WHITE, quebra_linha := true) -> Label:
	return Estilo.novo_label(texto, tamanho, cor, quebra_linha)


func _pulsar_botao(ativo: bool) -> void:
	if tween_botao:
		tween_botao.kill()
	botao_rolar.scale = Vector2.ONE
	if ativo:
		tween_botao = botao_rolar.create_tween().set_loops()
		tween_botao.tween_property(botao_rolar, "scale", Vector2(1.06, 1.06), 0.5).set_trans(Tween.TRANS_SINE)
		tween_botao.tween_property(botao_rolar, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)


# Fundo escuro cobrindo a tela. Devolve a coluna central onde colocamos o conteúdo.
func _criar_overlay(opacidade := 0.82) -> VBoxContainer:
	overlay_atual = ColorRect.new()
	overlay_atual.color = Color(0, 0, 0, 0)
	overlay_atual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	$UI.add_child(overlay_atual)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_atual.add_child(centro)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 28)
	centro.add_child(coluna)

	var fade := overlay_atual.create_tween()
	fade.tween_property(overlay_atual, "color:a", opacidade, 0.3)
	return coluna


# ---------- Barra de vida ----------

func _estilo_barra(cor: Color, com_borda := false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(8)
	if com_borda:
		s.border_color = Color(0.85, 0.85, 0.9, 0.9)
		s.set_border_width_all(2)
	return s


func _criar_barras() -> void:
	# Barra de TRÁS: a parte vermelha que "demora" para descer quando tomamos dano
	barra_dano = ProgressBar.new()
	barra_dano.show_percentage = false
	barra_dano.position = BARRA_POS
	barra_dano.size = BARRA_TAM
	barra_dano.add_theme_stylebox_override("background", _estilo_barra(Color(0.08, 0.06, 0.1), true))
	barra_dano.add_theme_stylebox_override("fill", _estilo_barra(Color(0.95, 0.3, 0.2)))
	$UI.add_child(barra_dano)
	$UI.move_child(barra_dano, barra_vida.get_index())

	# Barra da FRENTE: a vida de verdade (sem fundo, para a de trás aparecer)
	barra_vida.show_percentage = false
	barra_vida.position = BARRA_POS
	barra_vida.size = BARRA_TAM
	barra_vida.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	estilo_fill = _estilo_barra(COR_VIDA_BOA)
	barra_vida.add_theme_stylebox_override("fill", estilo_fill)


func _atualizar_barras() -> void:
	barra_vida.max_value = vida_maxima
	barra_dano.max_value = vida_maxima

	# A cor da barra muda conforme a vida baixa
	var proporcao := float(vida) / float(vida_maxima)
	if proporcao > 0.5:
		estilo_fill.bg_color = COR_VIDA_BOA
	elif proporcao > 0.25:
		estilo_fill.bg_color = COR_VIDA_MEDIA
	else:
		estilo_fill.bg_color = COR_VIDA_BAIXA

	if tween_barra:
		tween_barra.kill()
	tween_barra = create_tween()

	if vida < barra_vida.value:
		# Dano: o verde cai rápido, o vermelho espera um instante e "come" o resto
		tween_barra.tween_property(barra_vida, "value", vida, 0.12)
		tween_barra.tween_interval(0.35)
		tween_barra.tween_property(barra_dano, "value", vida, 0.5)
	else:
		# Cura: as duas sobem juntas
		tween_barra.set_parallel(true)
		tween_barra.tween_property(barra_vida, "value", vida, 0.25)
		tween_barra.tween_property(barra_dano, "value", vida, 0.25)


# ---------- Dado, painel, avisos e dica ----------

func _criar_dado_fisico() -> void:
	dado_fisico = DadoFisico.new()
	dado_fisico.position = MESA_POS
	dado_fisico.lancado.connect(_on_dado_lancado)
	$UI.add_child(dado_fisico)


func _criar_painel_status() -> void:
	painel_status = PanelContainer.new()
	painel_status.add_theme_stylebox_override("panel", Estilo.painel(Color(0.04, 0.03, 0.09, 0.95), 12, 14))

	label_status = Label.new()
	label_status.add_theme_font_size_override("font_size", 16)
	painel_status.add_child(label_status)

	# Fica escondido: abre ao clicar no ícone de lista (ou com a tecla Tab)
	painel_status.position = Vector2(get_viewport_rect().size.x - 350.0, 78)
	painel_status.visible = false
	$UI.add_child(painel_status)


func _alternar_status() -> void:
	painel_status.visible = not painel_status.visible
	if painel_status.visible:
		_atualizar_status()


# Barra de vida com coração (canto superior esquerdo), nível no centro, ouro à direita
func _criar_hud() -> void:
	dica_ui = PainelDica.new()
	$UI.add_child(dica_ui)

	# Faixa escura no topo, que amarra todos os elementos do HUD
	var faixa := ColorRect.new()
	faixa.color = Color(0.04, 0.03, 0.09, 0.82)
	faixa.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	faixa.offset_bottom = 64.0
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UI.add_child(faixa)
	$UI.move_child(faixa, 0)
	var friso := ColorRect.new()
	friso.color = Color(0.6, 0.48, 0.25, 0.9)
	friso.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	friso.offset_top = 64.0
	friso.offset_bottom = 66.0
	friso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UI.add_child(friso)
	$UI.move_child(friso, 1)

	# Esquerda: coração + barra de vida
	var coracao := BotaoIcone.new()
	coracao.configurar("coracao", Color(0.95, 0.35, 0.42), 44.0)
	coracao.position = Vector2(22, 10)
	$UI.add_child(coracao)
	coracao.mouse_filter = Control.MOUSE_FILTER_IGNORE      # só enfeite

	label_hp = _novo_label("", 18, Color.WHITE, false)
	label_hp.add_theme_constant_override("outline_size", 5)
	label_hp.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label_hp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label_hp.position = BARRA_POS
	label_hp.custom_minimum_size = BARRA_TAM
	label_hp.size = BARRA_TAM
	$UI.add_child(label_hp)

	# Centro: nível, com cor e nome do tema
	label_nivel = _novo_label("", 26, Color.WHITE, false)
	label_nivel.add_theme_constant_override("outline_size", 6)
	label_nivel.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label_nivel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label_nivel.offset_top = 14.0
	label_nivel.offset_bottom = 50.0
	$UI.add_child(label_nivel)

	# Direita: [lista de modificadores] [moeda] [ouro]
	var caixa_direita := HBoxContainer.new()
	caixa_direita.add_theme_constant_override("separation", 10)
	caixa_direita.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 22)
	caixa_direita.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	caixa_direita.offset_top = 9.0
	caixa_direita.offset_bottom = 55.0
	$UI.add_child(caixa_direita)

	botao_status = BotaoIcone.new()
	botao_status.configurar("lista", Color(0.75, 0.8, 1.0), 46.0)
	botao_status.pressionado.connect(_alternar_status)
	botao_status.dica_pedida.connect(_on_dica_status)
	caixa_direita.add_child(botao_status)

	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(14, 0)
	caixa_direita.add_child(espaco)

	hud_moedas = MoedasHud.new()
	hud_moedas.hover.connect(_on_dica_moedas)
	caixa_direita.add_child(hud_moedas)


# Dica do dinheiro: guardado + ganho nesta partida
func _on_dica_moedas(mostrar: bool) -> void:
	if not mostrar:
		dica_ui.esconder()
		return
	dica_ui.mostrar("Seu ouro", "Guardado: %s\nGanho nesta partida: %s" % [Moedas.formatar(Salvamento.ouro), Moedas.formatar(ouro_run)],
		"Total: %s" % Moedas.formatar(Salvamento.ouro + ouro_run), Moedas.COR_OURO, Moedas.COR_OURO, hud_moedas.get_global_rect())


# Fundo do jogo: degradê, estrelas e uma faixa de "chão" sob o tabuleiro
func _criar_fundo() -> void:
	var camada := CanvasLayer.new()
	camada.layer = -10
	add_child(camada)

	var gradiente := Gradient.new()
	gradiente.colors = PackedColorArray([Color(0.11, 0.08, 0.2), Color(0.04, 0.03, 0.09)])
	gradiente.offsets = PackedFloat32Array([0.0, 1.0])
	var textura := GradientTexture2D.new()
	textura.gradient = gradiente
	textura.fill_from = Vector2(0, 0)
	textura.fill_to = Vector2(0, 1)

	var fundo := TextureRect.new()
	fundo.texture = textura
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_SCALE
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camada.add_child(fundo)

	for i in 40:
		var e := ColorRect.new()
		var lado := randf_range(2.0, 4.0)
		e.size = Vector2(lado, lado)
		e.position = Vector2(randf() * 1152.0, randf() * 648.0)
		e.color = Color(1.0, 0.9, 0.6, randf_range(0.12, 0.4))
		e.mouse_filter = Control.MOUSE_FILTER_IGNORE
		camada.add_child(e)
		var t := e.create_tween().set_loops()
		t.tween_property(e, "modulate:a", 0.15, randf_range(1.5, 3.5))
		t.tween_property(e, "modulate:a", 1.0, randf_range(1.5, 3.5))

	var chao := ColorRect.new()
	chao.color = Color(0, 0, 0, 0.28)
	chao.position = Vector2(0, ORIGEM.y - 18.0)
	chao.size = Vector2(1152, TAMANHO_CASA + 36.0)
	chao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(chao)


func _tema_do_nivel() -> Dictionary:
	for tema in TEMAS_NIVEL:
		if nivel <= tema["ate"]:
			return tema
	return TEMAS_NIVEL[TEMAS_NIVEL.size() - 1]


func _atualizar_status() -> void:
	if dado_fisico:
		dado_fisico.lados = dado.lados
	var congelado_agora := lentidao > 0
	if congelado_agora != _congelado_visual:
		_congelado_visual = congelado_agora
		create_tween().tween_property(marcador, "color", _cor_do_marcador(), 0.3)
	if aura:
		aura.arthur = escudo_cargas > 0
		aura.postura = postura_turnos > 0
		aura.queimando = queimadura_turnos > 0
		aura.envenenado = veneno_turnos > 0
		aura.congelado = lentidao > 0
	_atualizar_botao_habilidade()

	var texto := ""
	if classe_jogador:
		texto += "%s\n" % classe_jogador.nome.to_upper()
	texto += "Dado: d%d\n" % dado.lados
	texto += "Vida máxima: %d\n" % vida_maxima
	texto += "Armadura: %d (-%d%% físico)\n" % [armadura, roundi(_reducao_armadura() * 100.0)]
	texto += "Resist. veneno: %d%%\n" % roundi(resist_veneno * 100.0)
	texto += "Resist. fogo: %d%%\n" % roundi(resist_fogo * 100.0)
	texto += "Regeneração: +%d a cada %d casas\n" % [regen_valor, CASAS_PARA_REGEN]
	texto += "Bônus de repetição: +%d" % dado.bonus_repeticao
	if dado.rerrola_ate > 0:
		texto += "\nRerrola se tirar até %d" % dado.rerrola_ate
	if bonus_rara > 0.0 or bonus_epica > 0.0 or bonus_lendaria > 0.0:
		texto += "\nSorte: +%s%% rara, +%s%% épica, +%s%% lendária" % [_fmt(bonus_rara), _fmt(bonus_epica), _fmt(bonus_lendaria)]
	if esquiva > 0.0:
		texto += "\nEsquiva: %d%%" % roundi(esquiva * 100.0)
	if meio_escudo > 0:
		texto += "\nProteção divina: próximo golpe pela metade"
	if renascimentos > 0:
		texto += "\nFênix: pronta"
	if escudo_max > 0:
		texto += "\nEscudo: %d/%d" % [escudo_cargas, escudo_max]
		if escudo_cargas < escudo_max:
			texto += " (recarga: %d casas)" % (_casas_para_escudo() - passos_para_escudo)
	if postura_max > 0:
		texto += "\nPostura: %d/%d cargas" % [postura_cargas, postura_max]
		if postura_turnos > 0:
			texto += "  (ATIVA: %d)" % postura_turnos
	if queimadura_turnos > 0:
		texto += "\nQUEIMANDO: -%d PV por %d turnos" % [_dano_reduzido(queimadura_dano, "fogo"), queimadura_turnos]
	if bonus_movimento > 0:
		texto += "\nIMPULSO: próxima jogada +%d" % bonus_movimento
	if veneno_turnos > 0:
		texto += "\nENVENENADO (x%d): -%d PV por %d turnos" % [veneno_pilhas, _dano_reduzido(_veneno_tick(veneno_dano, veneno_pilhas), "veneno"), veneno_turnos]
	if lentidao > 0:
		texto += "\nCONGELADO: próxima jogada -%d" % lentidao
	label_status.text = texto


# Avisos discretos no centro de baixo. Somem sozinhos depois de alguns segundos.
func _criar_avisos() -> void:
	caixa_avisos = VBoxContainer.new()
	caixa_avisos.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caixa_avisos.offset_bottom = -30
	caixa_avisos.alignment = BoxContainer.ALIGNMENT_END
	caixa_avisos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa_avisos.add_theme_constant_override("separation", 4)
	$UI.add_child(caixa_avisos)


func _aviso(texto: String, cor := COR_AVISO) -> void:
	var l := _novo_label(texto, 22, cor, false)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.modulate.a = 0.0
	caixa_avisos.add_child(l)

	# No máximo 4 avisos ao mesmo tempo
	while caixa_avisos.get_child_count() > 4:
		var antigo := caixa_avisos.get_child(0)
		caixa_avisos.remove_child(antigo)
		antigo.queue_free()

	var t := l.create_tween()
	t.tween_property(l, "modulate:a", 1.0, 0.15)
	t.tween_interval(DURACAO_AVISO)
	t.tween_property(l, "modulate:a", 0.0, 0.5)
	t.tween_callback(l.queue_free)


# O "plim": o resultado sobe da mesa, acima do dado, e some
func _plim(casas: int, detalhe := "") -> void:
	var texto := ("%d casa" if casas == 1 else "%d casas") % casas
	if detalhe.contains(" "):
		texto = "%s = %s" % [detalhe, texto]      # ex.: "2 +3 = 5 casas"

	var l := _novo_label(texto, 34, COR_PLIM, false)
	l.custom_minimum_size = Vector2(420, 0)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	var base := MESA_POS + dado_fisico.pos
	l.position = base + Vector2(-210, -DadoFisico.RAIO - 70)
	$UI.add_child(l)

	var t := l.create_tween().set_parallel(true)
	t.tween_property(l, "position:y", l.position.y - 40.0, 0.9) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.5)
	t.chain().tween_callback(l.queue_free)


func _criar_dica() -> void:
	dica_rolar = _novo_label("Role o dado!", 34, Color(1.0, 0.85, 0.3), false)
	dica_rolar.custom_minimum_size = Vector2(1152, 0)     # ocupa a largura toda, texto centralizado
	dica_rolar.size = Vector2(1152, 44)
	dica_rolar.position = DICA_POS
	dica_rolar.modulate.a = 0.0
	$UI.add_child(dica_rolar)


func _mostrar_dica() -> void:
	if tween_dica:
		tween_dica.kill()
	dica_rolar.modulate.a = 0.0
	dica_rolar.position = DICA_POS + Vector2(-20, 0)
	tween_dica = create_tween()
	tween_dica.set_parallel(true)
	tween_dica.tween_property(dica_rolar, "modulate:a", 1.0, 0.25)
	tween_dica.tween_property(dica_rolar, "position:x", DICA_POS.x, 0.25)
	tween_dica.tween_property(dica_rolar, "modulate:a", 0.0, 0.4).set_delay(1.25)


func _esconder_dica() -> void:
	if tween_dica:
		tween_dica.kill()
	dica_rolar.modulate.a = 0.0


func _on_timer_dica() -> void:
	if not ocupado and not jogo_terminou and not escolha_ativa:
		_mostrar_dica()


# ======================================================
#  DANO, ARMADURA E RESISTÊNCIAS
# ======================================================

# Armadura com retorno decrescente: 0 -> 0%, e quanto mais pontos, menos cada um rende.
# O "K" sobe com o nível, então a armadura precisa crescer junto com o perigo.
func _reducao_armadura() -> float:
	var total := armadura + (postura_armadura if postura_turnos > 0 else 0)
	var k := ARMADURA_K + ARMADURA_K_POR_NIVEL * nivel
	return minf(float(total) / (float(total) + k), REDUCAO_MAX)


func _dano_reduzido(base: int, elemento: String) -> int:
	var reducao := 0.0
	match elemento:
		"fisico":
			reducao = _reducao_armadura()
		"veneno":
			reducao = resist_veneno
		"fogo":
			reducao = resist_fogo
	return maxi(roundi(base * (1.0 - reducao)), 1)


# Sorte: pontos extras de chance. Para cada ponto de Rara, soma 0,2 de Épica e 0,1 de Lendária.
func _somar_sorte(pontos: float) -> void:
	bonus_rara += pontos
	bonus_epica += pontos * 0.2
	bonus_lendaria += pontos * 0.1


func _fmt(valor: float) -> String:
	return str(snappedf(valor, 0.1)).trim_suffix(".0")


# Resistências se somam de forma "multiplicativa": cada nova resistência só age sobre o
# dano que ainda restava. 25% + 25% dá 44% (e não 50%), e o teto é RESIST_MAX.
func _somar_resist(atual: float, novo: float) -> float:
	return minf(1.0 - (1.0 - atual) * (1.0 - novo), RESIST_MAX)


# Aplica um dano. "bloqueavel" diz se escudos e posturas podem absorvê-lo.
func _receber_dano(base: int, elemento: String, nome: String, bloqueavel := true, forte := true) -> void:
	if bloqueavel and postura_turnos > 0:
		_aviso("A Postura de Ferro bloqueou o dano de %s!" % nome, COR_AVISO_BOM)
		if aura:
			aura.bloqueio()
		# Postura Firme (melhoria): bloquear também cura
		if hab_forca > 0 and classe_jogador and classe_jogador.id_habilidade == "postura_ferro":
			var cura_postura := 2 * hab_forca
			vida = mini(vida + cura_postura, vida_maxima)
			_aviso("Postura Firme: +%d PV" % cura_postura, COR_AVISO_BOM)
			_efeito_cura()
			_atualizar_vida()
		_atualizar_status()
		return
	if bloqueavel and escudo_cargas > 0:
		escudo_cargas -= 1
		_aviso("A Benção do Rei Arthur bloqueou o dano de %s!" % nome, COR_AVISO_BOM)
		if aura:
			aura.bloqueio()
		_atualizar_status()
		return

	# Esquiva (Ladino): como um teste de Destreza bem-sucedido, evita o golpe
	if bloqueavel and esquiva > 0.0 and (elemento == "fisico" or elemento == "fogo") and randf() < esquiva:
		_aviso("Você se esquivou de %s!" % nome, COR_AVISO_BOM)
		return

	var dano := _dano_reduzido(base, elemento)
	if bloqueavel and meio_escudo > 0:
		meio_escudo -= 1
		dano = maxi(roundi(dano * 0.5), 1)
	if bloqueavel and uncanny > 0.0 and not uncanny_usado and (elemento == "fisico" or elemento == "fogo"):
		uncanny_usado = true
		dano = maxi(roundi(dano * (1.0 - uncanny)), 1)
	vida = maxi(vida - dano, 0)
	_aviso("%s! -%d PV" % [nome, dano], COR_AVISO_MAL)
	_tremer(8.0 if forte else 3.0)
	_piscar()
	_atualizar_vida()
	_checar_folego()


# Retomar o Fôlego (Cavaleiro): uma vez por nível, ao ficar com pouca vida, você se cura
func _checar_folego() -> void:
	if folego_pct > 0.0 and not folego_usado and vida > 0 and vida <= vida_maxima * 0.4:
		folego_usado = true
		var cura := maxi(roundi(vida_maxima * folego_pct), 1)
		vida = mini(vida + cura, vida_maxima)
		_aviso("Retomar o Fôlego: +%d PV!" % cura, COR_AVISO_BOM)
		_efeito_cura()
		_atualizar_vida()


# Devolve true se o jogo acabou. A Pena de Fênix salva uma vez.
func _checar_morte() -> bool:
	if vida <= 0 and not jogo_terminou:
		if renascimentos > 0:
			renascimentos -= 1
			vida = maxi(int(vida_maxima * 0.5), 1)
			veneno_turnos = 0
			veneno_dano = 0
			veneno_pilhas = 0
			_aviso("A Pena de Fênix te trouxe de volta!", COR_AVISO_BOM)
			_atualizar_vida()
		else:
			_fim_de_jogo()
	return jogo_terminou


# ======================================================
#  BUFFS
# ======================================================

func _carregar_buffs() -> void:
	for arquivo in DirAccess.get_files_at(PASTA_BUFFS):
		# Em jogos exportados os arquivos ganham o sufixo .remap
		var nome := arquivo.trim_suffix(".remap")
		if nome.ends_with(".tres"):
			var recurso = load(PASTA_BUFFS + nome)
			if recurso is Buff:
				todos_buffs.append(recurso)
	print("Buffs carregados: ", todos_buffs.size())


# Benção do Rei Arthur: o escudo demora mais a recarregar nas fases altas
func _casas_para_escudo() -> int:
	return 10 + nivel


# Um buff só é oferecido se fizer sentido agora
func _buff_disponivel(buff: Buff) -> bool:
	if buff.unico and buff.nome in unicos_pegos:
		return false

	match buff.id_efeito:
		"mais_lados":
			if not dado.pode_evoluir(buff.valor):
				return false
			# O dado só evolui quando o nível permite
			return nivel >= NIVEL_MIN_DADO.get(dado.proximo_lados(buff.valor), 0)
		"cura":
			return vida < vida_maxima
		"antidoto":
			return veneno_turnos > 0
		"pes_leves":
			return not ignora_passagem
		"ignora_gelo":
			return not ignora_gelo
		"reduz_queda":
			return reducao_queda < REDUCAO_QUEDA_MAX     # o alçapão sempre derruba pelo menos 1 casa
		"low_regen":
			return regen_valor < REGEN_MAX
	return true


# O curativo acompanha o nível, para não ficar inútil nas fases altas
func _cura_do_buff(buff: Buff) -> int:
	return buff.valor + int((nivel - 1) * CURA_POR_NIVEL) + bonus_cura


# Descrições montadas na hora, para sempre mostrarem os números reais
func _descricao_do_buff(buff: Buff) -> String:
	match buff.id_efeito:
		"mais_lados":
			return "Seu dado evolui:\nd%d → d%d" % [dado.lados, dado.proximo_lados(buff.valor)]
		"cura":
			return "Cura %d PV" % _cura_do_buff(buff)
		"low_regen":
			return "Regenera +%d PV a cada %d casas" % [buff.valor, CASAS_PARA_REGEN]
		"reduz_queda":
			return "O alçapão te derruba 20% menos"
		"reduz_dano":
			return "Armadura +%d\n(reduz dano físico)" % buff.valor
		"resist_veneno":
			return "Resistência a veneno +%d%%" % buff.valor
		"resist_fogo":
			return "Resistência a fogo +%d%%" % buff.valor
		"resist_elemental":
			return "Resistência a veneno e fogo +%d%%" % buff.valor
		"antidoto":
			return "Remove o veneno e cura %d PV" % buff.valor
		"sorte":
			return "+%s%% de chance de cartas Raras, +%s%% de Épicas e +%s%% de Lendárias" % [_fmt(buff.valor), _fmt(buff.valor * 0.2), _fmt(buff.valor * 0.1)]
		"sorte_epica":
			return "+%s%% de chance de cartas Épicas" % _fmt(buff.valor)
		"sorte_lendaria":
			return "+%s%% de chance de cartas Lendárias" % _fmt(buff.valor)
		"descanso":
			return "Ao subir de nível, você se cura +%d PV a mais" % buff.valor
	return buff.descricao


func _peso_raridade(raridade: String) -> float:
	var progresso := clampf(float(nivel - 1) / float(NIVEL_TETO - 1), 0.0, 1.0)
	var peso := lerpf(PESOS_INICIAIS[raridade], PESOS_NIVEL_MAX[raridade], progresso)
	# A sorte soma pontos ao peso de cada raridade
	match raridade:
		"Rara":
			peso += bonus_rara
		"Epica":
			peso += bonus_epica
		"Lendaria":
			peso += bonus_lendaria
	return peso


# Chance (em %) de cada raridade nas escolhas de melhoria, já com a sua sorte
func _chances_raridade() -> Dictionary:
	var total := 0.0
	for r in RARIDADES:
		total += _peso_raridade(r)
	var chances := {}
	for r in RARIDADES:
		chances[r] = 100.0 * _peso_raridade(r) / total
	return chances


func _sortear_raridade() -> String:
	var total := 0.0
	for r in RARIDADES:
		total += _peso_raridade(r)
	var sorteio := randf() * total
	for r in RARIDADES:
		sorteio -= _peso_raridade(r)
		if sorteio <= 0.0:
			return r
	return "Comum"


func _sortear_opcoes(quantidade := 3) -> Array[Buff]:
	var pool: Array[Buff] = []
	for b in todos_buffs:
		if _buff_disponivel(b):
			pool.append(b)
	pool.shuffle()

	var opcoes: Array[Buff] = []
	while opcoes.size() < quantidade and not pool.is_empty():
		var raridade_alvo := _sortear_raridade()
		var escolhido: Buff = null
		for b in pool:
			if b.raridade == raridade_alvo:
				escolhido = b
				break
		# Se não existe buff dessa raridade, pega qualquer um
		if escolhido == null:
			escolhido = pool[0]
		opcoes.append(escolhido)
		pool.erase(escolhido)

	return opcoes


func _escolher_buff() -> void:
	# Máximo de 4 cards para caberem na tela
	var opcoes := _sortear_opcoes(mini(3 + opcoes_extra, 4))
	if opcoes.is_empty():
		_aviso("Nenhum buff disponível em dados/buffs", COR_AVISO_MAL)
		return

	escolha_ativa = true
	_atualizar_botao_habilidade()
	var coluna := _criar_overlay(0.82)
	coluna.add_child(_novo_label("Escolha uma melhoria", 40, Color.WHITE, false))

	var fileira := HBoxContainer.new()
	fileira.add_theme_constant_override("separation", 24)
	coluna.add_child(fileira)

	# Cards entram um depois do outro
	var i := 0
	for buff in opcoes:
		var card := _criar_card(buff)
		card.modulate.a = 0.0
		card.scale = Vector2(0.8, 0.8)
		fileira.add_child(card)
		var t := card.create_tween().set_parallel(true)
		t.tween_property(card, "modulate:a", 1.0, 0.25).set_delay(0.1 * i)
		t.tween_property(card, "scale", Vector2.ONE, 0.3).set_delay(0.1 * i) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1

	await escolha_feita


func _criar_card(buff: Buff) -> Button:
	var info: Dictionary = RARIDADES.get(buff.raridade, RARIDADES["Comum"])
	var cor: Color = info["cor"]

	var card := Button.new()
	card.custom_minimum_size = Vector2(230, 330)
	card.pivot_offset = Vector2(115, 165)
	card.focus_mode = Control.FOCUS_NONE
	card.add_theme_stylebox_override("normal", _estilo_card(cor, false, buff.raridade))
	card.add_theme_stylebox_override("hover", _estilo_card(cor, true, buff.raridade))
	card.add_theme_stylebox_override("pressed", _estilo_card(cor, true, buff.raridade))

	var caixa := VBoxContainer.new()
	caixa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.alignment = BoxContainer.ALIGNMENT_CENTER
	caixa.add_theme_constant_override("separation", 14)
	card.add_child(caixa)

	var etiqueta: String = info["nome"].to_upper()
	if buff.unico:
		etiqueta += " • ÚNICO"
	caixa.add_child(_novo_label(etiqueta, 16, cor))
	caixa.add_child(_novo_label(buff.nome, 26))
	caixa.add_child(_novo_label(_descricao_do_buff(buff), 18, Color(0.85, 0.85, 0.9)))

	card.pressed.connect(_on_buff_escolhido.bind(buff))
	card.mouse_entered.connect(func(): card.create_tween().tween_property(card, "scale", Vector2(1.06, 1.06), 0.1))
	card.mouse_exited.connect(func(): card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.1))

	# Lendária "respira"
	if buff.raridade == "Lendaria":
		var brilho := card.create_tween().set_loops()
		brilho.tween_property(card, "self_modulate", Color(0.72, 0.72, 0.72), 0.7)
		brilho.tween_property(card, "self_modulate", Color.WHITE, 0.7)

	return card


func _estilo_card(cor: Color, destacado: bool, raridade: String) -> StyleBoxFlat:
	var espessura := 3
	match raridade:
		"Rara":
			espessura = 4
		"Epica":
			espessura = 5
		"Lendaria":
			espessura = 6
	# Épica e Lendária têm um brilho maior ao redor
	var brilho_forte := raridade == "Epica" or raridade == "Lendaria"
	return Estilo.estilo_card(cor, destacado, espessura, 24 if brilho_forte else 10)


func _on_buff_escolhido(buff: Buff) -> void:
	if not escolha_ativa:
		return
	escolha_ativa = false

	_aplicar_buff(buff)

	var t := create_tween()
	t.tween_property(overlay_atual, "modulate:a", 0.0, 0.2)
	await t.finished
	overlay_atual.queue_free()
	_aviso("Você escolheu: %s" % buff.nome)
	escolha_feita.emit()


func _aplicar_buff(buff: Buff) -> void:
	buffs_pegos += 1
	if buff.unico:
		unicos_pegos.append(buff.nome)

	match buff.id_efeito:
		"mais_lados":
			dado.evoluir(buff.valor)
		"bonus_repetido":
			dado.bonus_repeticao += buff.valor
		"rerrola":
			dado.rerrola_ate += buff.valor
		"cura":
			vida = mini(vida + _cura_do_buff(buff), vida_maxima)
		"reduz_dano":
			armadura += buff.valor
		"resist_veneno":
			resist_veneno = _somar_resist(resist_veneno, buff.valor / 100.0)
		"resist_fogo":
			resist_fogo = _somar_resist(resist_fogo, buff.valor / 100.0)
		"resist_elemental":
			resist_veneno = _somar_resist(resist_veneno, buff.valor / 100.0)
			resist_fogo = _somar_resist(resist_fogo, buff.valor / 100.0)
		"antidoto":
			veneno_turnos = 0
			veneno_dano = 0
			veneno_pilhas = 0
			vida = mini(vida + buff.valor, vida_maxima)
		"pes_leves":
			ignora_passagem = true
		"ignora_gelo":
			ignora_gelo = true
		"reduz_queda":
			reducao_queda += buff.valor
		"fenix":
			renascimentos += buff.valor
		"sorte":
			_somar_sorte(buff.valor)
		"sorte_epica":
			bonus_epica += buff.valor
		"sorte_lendaria":
			bonus_lendaria += buff.valor
		"descanso":
			bonus_descanso += buff.valor
		"mais_opcoes":
			opcoes_extra += buff.valor
		"low_regen":
			regen_valor = mini(regen_valor + buff.valor, REGEN_MAX)
		"low_health":
			vida_maxima += buff.valor
			vida += buff.valor
		"escudo_arthur":
			escudo_max += buff.valor
			escudo_cargas += buff.valor   # já começa carregado
		_:
			push_warning("Efeito desconhecido: " + buff.id_efeito)
	_atualizar_vida()


# ======================================================
#  TABULEIRO E NÍVEIS
# ======================================================

func _montar_nivel() -> void:
	for casa in tabuleiro.get_children():
		casa.queue_free()

	total_casas = _calcular_total_casas()
	tipos_casas.clear()
	casas_nos.clear()
	casas_usadas.clear()
	posicao_atual = 0
	hab_usos = hab_usos_max      # a habilidade recarrega a cada nível
	regen_orcamento = REGEN_BASE_POR_NIVEL + REGEN_EXTRA_POR_NIVEL * nivel
	folego_usado = false
	uncanny_usado = false

	_criar_tabuleiro()
	marcador.position = _posicao_do_marcador(0)
	_atualizar_camera(false)
	_atualizar_vida()


# Tamanho do tabuleiro: casas suficientes para ~TURNOS jogadas com o seu dado atual
func _calcular_total_casas() -> int:
	var media := (dado.lados + 1) / 2.0 + dado.bonus_repeticao * 0.15
	var turnos := TURNOS_BASE_NIVEL + floori(nivel / 6.0)
	return clampi(ceili(media * turnos), TOTAL_CASAS_MIN, TOTAL_CASAS_MAX)


# Casas de melhoria e de baú só funcionam UMA vez por nível; depois ficam escuras
func _marcar_casa_usada(indice: int) -> void:
	casas_usadas[indice] = true
	casa_hover = -1
	if indice < casas_nos.size():
		create_tween().tween_property(casas_nos[indice], "modulate", Color(0.32, 0.32, 0.38), 0.4)


func _cor_do_marcador() -> Color:
	if lentidao > 0:
		return cor_marcador.lerp(Color(0.7, 0.92, 1.0), 0.65)     # congelado: tom de gelo
	return cor_marcador


func _cor_da_casa(tipo: int) -> Color:
	if ARMADILHAS.has(tipo):
		return ARMADILHAS[tipo]["cor"]
	if CASAS_ESPECIAIS.has(tipo):
		return CASAS_ESPECIAIS[tipo]["cor"]
	return CORES[tipo]


func _criar_tabuleiro() -> void:
	tipos_casas = _gerar_tipos()

	for i in total_casas:
		var tipo := tipos_casas[i]

		var casa := ColorRect.new()
		casa.size = Vector2(TAMANHO_CASA, TAMANHO_CASA)
		casa.position = ORIGEM + Vector2(i * (TAMANHO_CASA + ESPACO), 0)
		casa.color = _cor_da_casa(tipo)
		tabuleiro.add_child(casa)
		casas_nos.append(casa)

		# Texto no centro da casa para diferenciar os tipos
		var sigla := ""
		var tamanho_fonte := 14
		if ARMADILHAS.has(tipo):
			sigla = ARMADILHAS[tipo]["sigla"]
		elif CASAS_ESPECIAIS.has(tipo):
			sigla = CASAS_ESPECIAIS[tipo]["sigla"]
		elif tipo == TipoCasa.BUFF:
			sigla = "+"
			tamanho_fonte = 32
		if sigla != "":
			var l := _novo_label(sigla, tamanho_fonte, Color(1, 1, 1, 0.9), false)
			l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			casa.add_child(l)


func _densidade_buff() -> float:
	var progresso := clampf(float(nivel - 1) / float(NIVEL_BUFF_FINAL - 1), 0.0, 1.0)
	return lerpf(DENSIDADE_BUFF_INICIAL, DENSIDADE_BUFF_FINAL, progresso)


func _densidade_perigo() -> float:
	return minf(
		DENSIDADE_PERIGO_BASE + DENSIDADE_PERIGO_POR_NIVEL * (nivel - 1),
		DENSIDADE_PERIGO_MAX
	)


# Monta a lista de tipos das casas com quantidades fixas (e não sorteando casa a casa)
func _gerar_tipos() -> Array[int]:
	var n := total_casas
	var interior := n - 2          # a primeira e a última casas são sempre neutras

	var tipos: Array[int] = []
	tipos.resize(n)
	tipos.fill(TipoCasa.NEUTRA)

	var indices: Array = range(1, n - 1)
	indices.shuffle()

	var qtd_buffs := roundi(interior * _densidade_buff())
	var qtd_baus := roundi(interior * DENSIDADE_BAU)
	var qtd_perigos := roundi(interior * _densidade_perigo())
	if nivel >= 3:
		qtd_perigos = maxi(qtd_perigos + randi_range(-1, 1), 0)

	# 1) Um buff garantido logo no começo do tabuleiro
	if qtd_buffs > 0:
		var cedo := randi_range(2, mini(5, n - 2))
		tipos[cedo] = TipoCasa.BUFF
		indices.erase(cedo)
		qtd_buffs -= 1

	# 2) Perigos espalhados. Até o nível 4 nunca ficam colados um no outro.
	var folga := 2 if nivel < 5 else 1
	var colocados: Array[int] = []
	for i in indices.duplicate():
		if colocados.size() >= qtd_perigos:
			break
		if i == 1:
			continue        # a casa logo depois da largada é sempre segura
		var longe := true
		for c in colocados:
			if absi(i - c) < folga:
				longe = false
				break
		if longe:
			colocados.append(i)

	for i in colocados:
		tipos[i] = _sortear_armadilha()
		indices.erase(i)

	# 3) Baús
	for i in indices.duplicate():
		if qtd_baus <= 0:
			break
		tipos[i] = TipoCasa.BAU
		indices.erase(i)
		qtd_baus -= 1

	# 4) O resto dos buffs (nunca dois colados)
	for i in indices:
		if qtd_buffs <= 0:
			break
		if tipos[i - 1] == TipoCasa.BUFF or tipos[i + 1] == TipoCasa.BUFF:
			continue
		tipos[i] = TipoCasa.BUFF
		qtd_buffs -= 1

	return tipos


# A chance de cada armadilha muda com o nível (veja ARMADILHAS)
func _peso_armadilha(tipo: int) -> float:
	var info: Dictionary = ARMADILHAS[tipo]
	if nivel < info["nivel_min"]:
		return 0.0
	var faixa := float(info["nivel_pleno"] - info["nivel_min"])
	var progresso := clampf(float(nivel - info["nivel_min"]) / maxf(faixa, 1.0), 0.0, 1.0)
	return lerpf(info["peso_ini"], info["peso_fim"], progresso)


func _sortear_armadilha() -> int:
	var total := 0.0
	for tipo in ARMADILHAS:
		total += _peso_armadilha(tipo)

	var sorteio := randf() * total
	for tipo in ARMADILHAS:
		var peso := _peso_armadilha(tipo)
		if peso <= 0.0:
			continue
		sorteio -= peso
		if sorteio <= 0.0:
			return tipo
	return TipoCasa.ESPINHOS


func _posicao_do_marcador(indice: int) -> Vector2:
	var margem := (TAMANHO_CASA - marcador.size.x) / 2
	return ORIGEM + Vector2(indice * (TAMANHO_CASA + ESPACO) + margem, margem)


func _dano_do_nivel() -> int:
	# O golpe é o maior entre um valor mínimo e uma % da vida máxima. Assim, empilhar vida
	# não resolve tudo: o que protege é armadura, resistência, esquiva e habilidades.
	var pct := DANO_PCT_BASE + DANO_PCT_POR_NIVEL * (nivel - 1)
	var bruto := maxi(DANO_BASE, roundi(vida_maxima * pct))
	return maxi(roundi(bruto * Salvamento.mult_dificuldade), 1)


func _frase_do_nivel(n: int) -> String:
	var frase := ""
	for nivel_minimo in FRASES_NIVEL:
		if n >= nivel_minimo:
			frase = FRASES_NIVEL[nivel_minimo]
	return frase


func _transicao_de_nivel() -> void:
	var tela := ColorRect.new()
	tela.color = Color(0, 0, 0, 0)
	tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UI.add_child(tela)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tela.add_child(centro)

	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 16)
	caixa.modulate.a = 0.0
	centro.add_child(caixa)

	var titulo := _novo_label("", 64, Color.WHITE, false)
	var subtitulo := _novo_label("", 28, Color.WHITE, false)
	caixa.add_child(titulo)
	caixa.add_child(subtitulo)

	# Escurece a tela
	var t := create_tween()
	t.tween_property(tela, "color:a", 1.0, 0.5)
	await t.finished

	# Troca de nível enquanto a tela está preta
	# O descanso é uma porcentagem da vida máxima: assim vida máxima importa de verdade
	var descanso := maxi(2, roundi(vida_maxima * (DESCANSO_PCT + descanso_pct_bonus))) + bonus_descanso
	nivel += 1
	if hp_a_cada_3 > 0 and nivel % 3 == 0:
		vida_maxima += hp_a_cada_3     # Robustez Anã
		vida += hp_a_cada_3
	vida = mini(vida + descanso, vida_maxima)
	_montar_nivel()

	titulo.text = "NÍVEL %d" % nivel
	subtitulo.text = _frase_do_nivel(nivel)
	# Quanto mais fundo, mais vermelha a frase
	var profundidade := clampf(float(nivel) / float(NIVEL_TETO), 0.0, 1.0)
	subtitulo.add_theme_color_override("font_color", COR_FRASE_INICIAL.lerp(COR_FRASE_FINAL, profundidade))

	# Mostra o título e clareia a tela
	t = create_tween()
	t.tween_property(caixa, "modulate:a", 1.0, 0.4)
	t.tween_interval(1.4)
	t.tween_property(caixa, "modulate:a", 0.0, 0.3)
	t.tween_property(tela, "color:a", 0.0, 0.5)
	await t.finished

	tela.queue_free()
	_aviso("Você descansou: +%d PV" % descanso, COR_AVISO_BOM)
	_efeito_cura()


# ======================================================
#  TURNO
# ======================================================

# O botão ROLAR só "joga" o dado. O resto do turno começa em _on_dado_lancado,
# que também é chamado quando o jogador solta o dado com o mouse.
func _on_botao_rolar_pressed() -> void:
	if ocupado or jogo_terminou:
		return
	dado_fisico.lancar_automatico()


func _on_dado_lancado() -> void:
	if ocupado or jogo_terminou:
		return
	ocupado = true
	botao_rolar.disabled = true
	dado_fisico.habilitado = false
	_atualizar_botao_habilidade()
	_pulsar_botao(false)
	_esconder_dica()
	timer_dica.stop()

	# A LÓGICA decide o número; o dado visual só o mostra ao pousar
	var resultado := dado.rolar()
	if dado.rerrolou:
		# 1º lançamento: o dado cai no número ruim...
		dado_fisico.definir_resultado(dado.face_descartada, false)
		await dado_fisico.pousou
		_aviso("Tirou %d... o dado rola de novo!" % dado.face_descartada, COR_AVISO)
		await get_tree().create_timer(0.6).timeout
		# ...e é jogado outra vez, agora com o número que vale
		dado_fisico.rejogar(dado.ultimo, dado.teve_bonus)
	else:
		dado_fisico.definir_resultado(dado.ultimo, dado.teve_bonus)
	await dado_fisico.pousou

	# A conta da jogada, mostrada aberta: dado +bônus +impulso -gelo
	var detalhes: PackedStringArray = [str(dado.ultimo)]
	if dado.teve_bonus:
		detalhes.append("+%d" % dado.bonus_repeticao)

	# Gelo: a jogada anda menos casas (mas sempre pelo menos 1)
	if lentidao > 0:
		resultado = maxi(resultado - lentidao, 1)
		detalhes.append("-%d" % lentidao)
		_aviso("O gelo te atrasou: -%d casa" % lentidao, COR_AVISO_MAL)
		lentidao = 0
	# Impulso: a jogada anda mais casas
	if bonus_movimento > 0:
		resultado += bonus_movimento
		detalhes.append("+%d" % bonus_movimento)
		_aviso("Impulso: +%d casas!" % bonus_movimento, COR_AVISO_BOM)
		bonus_movimento = 0
	_atualizar_status()
	_plim(resultado, " ".join(detalhes))

	# Anda casa por casa
	for i in resultado:
		if posicao_atual >= total_casas - 1:
			break
		posicao_atual += 1
		await _mover_um_passo(posicao_atual)
		_contar_passo()

		# Casas em que você só PASSA (não é a última do movimento)
		if i < resultado - 1:
			_passar_pela_casa()
			if _checar_morte():
				break

	# Fim do movimento: resolve a casa onde parou, depois o veneno do turno
	if not _checar_morte():
		await _resolver_casa()
	if not _checar_morte():
		_aplicar_veneno()
		_aplicar_queimadura()
		_checar_morte()
	_passar_turno_da_postura()

	if not jogo_terminou:
		ocupado = false
		botao_rolar.disabled = false
		dado_fisico.habilitado = true
		_atualizar_botao_habilidade()
		_pulsar_botao(true)
		timer_dica.start()


func _mover_um_passo(indice: int) -> void:
	var destino := _posicao_do_marcador(indice)

	# A câmera começa a andar junto com o marcador
	_atualizar_camera(true, destino.x)

	var tween := create_tween()
	tween.set_parallel(true)
	# Desliza no eixo X enquanto sobe e desce no Y (o "pulinho")
	tween.tween_property(marcador, "position:x", destino.x, 0.2)
	tween.tween_property(marcador, "position:y", destino.y - 30, 0.1)
	tween.tween_property(marcador, "position:y", destino.y, 0.1).set_delay(0.1)
	await tween.finished


# Tudo que acontece "a cada X casas" é contado aqui
func _contar_passo() -> void:
	passos_totais += 1

	# Postura de Ferro: recarrega uma carga a cada POSTURA_CASAS_RECARGA casas
	if postura_max > 0 and postura_cargas < postura_max:
		postura_progresso += 1
		if postura_progresso >= postura_recarga:
			postura_progresso = 0
			postura_cargas += 1
			_aviso("Postura de Ferro recarregada!", COR_AVISO_BOM)
			_atualizar_status()

	if regen_valor > 0 and passos_totais % CASAS_PARA_REGEN == 0 and vida < vida_maxima and veneno_turnos <= 0:
		# A regeneração tem um "orçamento" por nível, para não anular todo o dano
		var cura := mini(mini(regen_valor, vida_maxima - vida), floori(regen_orcamento))
		if cura > 0:
			vida += cura
			regen_orcamento -= cura
			_aviso("Regeneração: +%d PV" % cura, COR_AVISO_BOM)
			_atualizar_vida()
			_efeito_cura()

	# Escudo: conta os passos desde a última recarga (só enquanto não está cheio)
	if escudo_max > 0 and escudo_cargas < escudo_max:
		passos_para_escudo += 1
		if passos_para_escudo >= _casas_para_escudo():
			passos_para_escudo = 0
			escudo_cargas += 1
			_aviso("Benção do Rei Arthur: escudo recarregado!", COR_AVISO_BOM)
		_atualizar_status()


# Espinhos machucam um pouco até quem só passa. Escudos não gastam carga com isso.
func _passar_pela_casa() -> void:
	if tipos_casas[posicao_atual] == TipoCasa.ESPINHOS and not ignora_passagem:
		var dano := maxi(int(_dano_do_nivel() * PASSAGEM_ESPINHOS * passagem_mult), 1)
		_receber_dano(dano, "fisico", "Espinhos (de passagem)", false, false)


func _resolver_casa() -> void:
	var tipo := tipos_casas[posicao_atual]

	if tipo == TipoCasa.ALCAPAO:
		await _cair_no_alcapao()
	else:
		_aplicar_efeito_armadilha(tipo)

	if _checar_morte():
		return

	if tipo == TipoCasa.BAU:
		if casas_usadas.has(posicao_atual):
			_aviso("Este baú já foi aberto.", COR_AVISO)
		else:
			_marcar_casa_usada(posicao_atual)
			await _abrir_bau()
			if _checar_morte():
				return

	if tipo == TipoCasa.BUFF:
		if casas_usadas.has(posicao_atual):
			_aviso("Esta casa de melhoria já foi usada.", COR_AVISO)
		else:
			_marcar_casa_usada(posicao_atual)
			await _escolher_buff()

	if posicao_atual == total_casas - 1:
		if nivel >= NIVEL_MAXIMO:
			await _vitoria()
		else:
			await _transicao_de_nivel()


# ---------- Baú ----------

func _abrir_bau() -> void:
	escolha_ativa = true
	_atualizar_botao_habilidade()

	var todos := _premios_do_bau()
	var indice_real := _sortear_indice_bau(todos)
	var real: Dictionary = todos[indice_real]
	var resultado := _resolver_premio_bau(real)

	# Só quem detecta mímicos o vê na roleta. Para os outros, ele se disfarça de ouro
	# e só se revela quando o baú abre.
	var visiveis := _premios_visiveis(todos)
	var id_exibido := String(real["id"])
	if id_exibido == "mimico" and not detecta_mimico:
		id_exibido = "ouro"
	var indice_exibido := _indice_por_id(visiveis, id_exibido)

	# Quem detecta mímicos também pode desarmá-los antes que mordam
	if resultado["mimico"] and detecta_mimico and randf() < CHANCE_DESARMAR_MIMICO:
		var pc := maxi(roundi(_valor_base_bau() * 0.12), 1)
		resultado = {"cobre": pc, "texto": "Mímico desarmado! +%d pc" % pc, "cor": Moedas.COR_PRATA, "mimico": false}

	var coluna := _criar_overlay(0.84)
	coluna.add_child(_novo_label("Baú!", 44, COR_OURO, false))
	if detecta_mimico:
		coluna.add_child(_novo_label("Seu olhar treinado enxerga os mímicos na roleta", 16, Color(0.6, 0.9, 0.7), false))
	var bau := BauSorteio.new()
	coluna.add_child(bau)
	bau.configurar(visiveis, indice_exibido, resultado["texto"], resultado["cor"], resultado["mimico"])
	bau.jogar()
	await bau.terminou

	var fecha := create_tween()
	fecha.tween_property(overlay_atual, "modulate:a", 0.0, 0.25)
	await fecha.finished
	overlay_atual.queue_free()
	escolha_ativa = false
	_atualizar_botao_habilidade()

	# Só agora o prêmio (ou o susto) acontece, com a tela do jogo à vista
	if resultado["mimico"]:
		_aviso("O baú era um mímico!", COR_AVISO_MAL)
		var mastigado := roundi(ouro_run * 0.1)
		if mastigado > 0:
			ouro_run -= mastigado
			_aviso("O mímico mastigou %s do seu ouro." % Moedas.formatar(mastigado), COR_AVISO_MAL)
		_receber_dano(_dano_do_nivel(), "fisico", "Mímico")
	else:
		ouro_run += int(resultado["cobre"])
		_aviso("Baú: %s" % Moedas.formatar(int(resultado["cobre"])), COR_OURO)
	_atualizar_vida()


# O que aparece na roleta: sem o mímico, a menos que você o detecte
func _premios_visiveis(todos: Array) -> Array:
	if detecta_mimico:
		return todos
	var lista: Array = []
	var total := 0.0
	for p in todos:
		if p["id"] != "mimico":
			lista.append(p.duplicate())
			total += p["peso"]
	for p in lista:
		p["chance"] = 100.0 * p["peso"] / total
	return lista


func _indice_por_id(lista: Array, id: String) -> int:
	for i in lista.size():
		if lista[i]["id"] == id:
			return i
	return 0


# Valor de referência do baú neste nível, em peças de COBRE
func _valor_base_bau() -> int:
	return (OURO_BAU_BASE + nivel * OURO_BAU_POR_NIVEL) * Moedas.COBRE_POR_OURO


# Prêmios possíveis, com a chance de cada um (em %)
func _premios_do_bau() -> Array:
	var peso_mimico := PESO_MIMICO_BASE + PESO_MIMICO_POR_NIVEL * nivel
	var lista: Array = [
		{"id": "cobre", "nome": "Cobre", "cor": Moedas.COR_COBRE, "peso": PESO_BAU["cobre"]},
		{"id": "prata", "nome": "Prata", "cor": Moedas.COR_PRATA, "peso": PESO_BAU["prata"]},
		{"id": "ouro", "nome": "Ouro", "cor": Moedas.COR_OURO, "peso": PESO_BAU["ouro"]},
		{"id": "item", "nome": "Item", "cor": Color(0.75, 0.55, 1.0), "peso": PESO_BAU["item"]},
		{"id": "mimico", "nome": "Mímico", "cor": Color(0.95, 0.3, 0.3), "peso": peso_mimico},
	]
	var total := 0.0
	for p in lista:
		total += p["peso"]
	for p in lista:
		p["chance"] = 100.0 * p["peso"] / total
	return lista


func _sortear_indice_bau(lista: Array) -> int:
	var sorteio := randf() * 100.0
	for i in lista.size():
		sorteio -= float(lista[i]["chance"])
		if sorteio <= 0.0:
			return i
	return 0


# A raridade de um item também melhora com a sua sorte
func _sortear_raridade_item() -> String:
	var pesos := {"Comum": 60.0, "Rara": 28.0 + bonus_rara, "Epica": 9.0 + bonus_epica, "Lendaria": 3.0 + bonus_lendaria}
	var total := 0.0
	for r in pesos:
		total += pesos[r]
	var sorteio := randf() * total
	for r in pesos:
		sorteio -= pesos[r]
		if sorteio <= 0.0:
			return r
	return "Comum"


# Transforma o prêmio sorteado em valores. Cada moeda paga na sua própria denominação:
# o prêmio de cobre paga em peças de cobre, o de prata em peças de prata, e assim por diante.
func _resolver_premio_bau(premio: Dictionary) -> Dictionary:
	var base := _valor_base_bau()                                   # em cobre
	var fator := randf_range(0.8, 1.2) * (1.0 + bonus_ouro)
	match String(premio["id"]):
		"cobre":
			var pc := maxi(roundi(base * 0.12 * fator), 1)
			return {"cobre": pc, "texto": "+%d pc" % pc, "cor": Moedas.COR_COBRE, "mimico": false}
		"prata":
			var pp := maxi(roundi(base * 0.6 * fator / Moedas.COBRE_POR_PRATA), 1)
			return {"cobre": pp * Moedas.COBRE_POR_PRATA, "texto": "+%d pp" % pp, "cor": Moedas.COR_PRATA, "mimico": false}
		"ouro":
			var po := maxi(roundi(base * 3.0 * fator / Moedas.COBRE_POR_OURO), 1)
			return {"cobre": po * Moedas.COBRE_POR_OURO, "texto": "+%d po" % po, "cor": Moedas.COR_OURO, "mimico": false}
		"item":
			# Itens ainda não existem: por enquanto o item é vendido na hora
			var raridade := _sortear_raridade_item()
			var po_item := maxi(roundi(base / float(Moedas.COBRE_POR_OURO) * VALOR_ITEM_GP[raridade] * fator), 1)
			return {
				"cobre": po_item * Moedas.COBRE_POR_OURO,
				"texto": "Item %s!  (vendido por %d po)" % [RARIDADES[raridade]["nome"], po_item],
				"cor": RARIDADES[raridade]["cor"], "mimico": false}
	return {"cobre": 0, "texto": "É UM MÍMICO!", "cor": Color(1.0, 0.35, 0.3), "mimico": true}


# ---------- Efeitos das armadilhas ----------

# Efeito de pousar em uma armadilha (o alçapão é tratado à parte)
func _aplicar_efeito_armadilha(tipo: int) -> void:
	match tipo:
		TipoCasa.ESPINHOS:
			_efeito_impacto("espinhos", Color(0.9, 0.3, 0.3), 0.18)
			_receber_dano(_dano_do_nivel(), "fisico", "Espinhos")
		TipoCasa.FOGO:
			_efeito_impacto("fogo", Color(1.0, 0.45, 0.1), 0.26)
			_receber_dano(_dano_fogo(), "fogo", "Fogo")
			_queimar()       # a Postura bloqueia o golpe, mas não a queimadura
		TipoCasa.VENENO:
			_efeito_impacto("veneno", Color(0.5, 0.9, 0.2), 0.22)
			_envenenar()
		TipoCasa.GELO:
			_efeito_impacto("gelo", Color(0.6, 0.85, 1.0), 0.24)
			_congelar()


# Dano bruto do fogo e do veneno: o maior entre a conta do nível e uma % da vida máxima.
# Assim, quem empilha vida máxima continua sentindo o perigo.
func _dano_fogo() -> int:
	return maxi(int(_dano_do_nivel() * MULT_FOGO), roundi(vida_maxima * FOGO_PISO))


func _dano_veneno_base() -> int:
	return maxi(maxi(int(_dano_do_nivel() * VENENO_FRACAO), roundi(vida_maxima * VENENO_PISO)), 1)


# Dano de um tique de veneno: cada acúmulo soma +1, e nos níveis altos pesa mais
func _veneno_tick(base: int, pilhas: int) -> int:
	var total := base + maxi(pilhas - 1, 0)
	if nivel >= VENENO_NIVEL_FORTE:
		total = roundi(total * VENENO_MULT_FORTE)
	return maxi(total, 1)


func _envenenar() -> void:
	var base := _dano_veneno_base()
	# A resistência também encurta a duração
	var turnos := maxi(ceili(VENENO_TURNOS * (1.0 - resist_veneno)) - veneno_menos, 1)
	veneno_pilhas = mini(veneno_pilhas + 1, VENENO_PILHAS_MAX)
	veneno_dano = maxi(veneno_dano, base)
	veneno_turnos = mini(veneno_turnos + turnos, VENENO_TURNOS_MAX)
	var tique := _dano_reduzido(_veneno_tick(veneno_dano, veneno_pilhas), "veneno")
	_aviso("Envenenado (x%d)! -%d PV por turno, %d turnos. Sem regeneração." % [veneno_pilhas, tique, veneno_turnos], COR_AVISO_MAL)
	_atualizar_status()


# Acontece no fim de cada turno. Escudos não protegem contra veneno.
func _aplicar_veneno() -> void:
	if veneno_turnos <= 0:
		return
	veneno_turnos -= 1
	_receber_dano(_veneno_tick(veneno_dano, veneno_pilhas), "veneno", "Veneno", false, false)
	if veneno_turnos <= 0:
		veneno_dano = 0
		veneno_pilhas = 0
		if vida > 0:
			_aviso("O veneno passou.", COR_AVISO_BOM)
		_atualizar_status()


# Fogo: além do golpe, a queimadura continua por alguns turnos (afetada por resistência)
func _queimar() -> void:
	var base := maxi(roundi(_dano_fogo() * QUEIMADURA_FRACAO), 1)
	queimadura_dano = maxi(queimadura_dano, base)
	queimadura_turnos = QUEIMADURA_TURNOS
	_aviso("Queimando! -%d PV por turno, %d turnos." % [_dano_reduzido(queimadura_dano, "fogo"), queimadura_turnos], COR_AVISO_MAL)
	_atualizar_status()


func _aplicar_queimadura() -> void:
	if queimadura_turnos <= 0:
		return
	queimadura_turnos -= 1
	_receber_dano(queimadura_dano, "fogo", "Queimadura", false, false)
	if queimadura_turnos <= 0:
		queimadura_dano = 0
		_atualizar_status()


# O gelo atrasa cada vez mais nos níveis altos
func _lentidao_do_nivel() -> int:
	if nivel >= 20:
		return 5
	if nivel >= 15:
		return 4
	if nivel >= 10:
		return 3
	if nivel >= 5:
		return 2
	return 1


func _congelar() -> void:
	if ignora_gelo:
		_aviso("Seus calçados térmicos te protegeram do gelo.", COR_AVISO_BOM)
		return
	lentidao = maxi(lentidao, _lentidao_do_nivel())
	_aviso("Gelo! Sua próxima jogada anda %d casas a menos." % lentidao, COR_AVISO_MAL)
	_atualizar_status()


# ======================================================
#  EFEITOS VISUAIS
# ======================================================

# Camada acima de tudo, para clarões de tela, alçapões e o marcador despencando
func _criar_camada_efeitos() -> void:
	camada_efeitos = CanvasLayer.new()
	camada_efeitos.layer = 8
	add_child(camada_efeitos)


# Clarão colorido que some rápido
func _flash_tela(cor: Color, intensidade: float) -> void:
	var f := ColorRect.new()
	f.color = Color(cor.r, cor.g, cor.b, 0.0)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada_efeitos.add_child(f)
	var t := f.create_tween()
	t.tween_property(f, "color:a", intensidade, 0.06)
	t.tween_property(f, "color:a", 0.0, 0.35)
	t.tween_callback(f.queue_free)


# Explosão de partículas no marcador + clarão na tela
func _efeito_impacto(tipo: String, cor_flash: Color, intensidade: float) -> void:
	if aura:
		aura.explodir(tipo)
	_flash_tela(cor_flash, intensidade)


# A queda do alçapão: o chão se abre embaixo da casa, o marcador cai no buraco, a câmera
# viaja até a casa de destino, um alçapão se abre no TETO e o marcador despenca de lá.
func _animar_queda(origem: int, destino: int) -> void:
	var passo := TAMANHO_CASA + ESPACO
	var metade := TAMANHO_CASA / 2.0

	# 1) O chão se abre embaixo da casa e o marcador cai no buraco
	var centro_origem := get_canvas_transform() * Vector2(ORIGEM.x + origem * passo + metade, ORIGEM.y + metade)
	var chao := AlcapaoVisual.new()
	chao.position = centro_origem
	camada_efeitos.add_child(chao)
	var abrir := create_tween()
	abrir.tween_property(chao, "abertura", 1.0, 0.3)
	await abrir.finished

	var cair := create_tween().set_parallel(true)
	cair.tween_property(marcador, "scale", Vector2(0.15, 0.15), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	cair.tween_property(marcador, "modulate:a", 0.0, 0.3)
	await cair.finished
	_tremer(5.0)

	var fechar_chao := create_tween()
	fechar_chao.tween_property(chao, "modulate:a", 0.0, 0.25)
	fechar_chao.tween_callback(chao.queue_free)

	# 2) A câmera viaja até a casa de destino
	marcador.position = _posicao_do_marcador(destino)
	_atualizar_camera(true, marcador.position.x, 0.5)
	await tween_camera.finished
	await get_tree().process_frame

	# 3) Um alçapão se abre no teto, acima da casa, e o marcador despenca
	var centro_destino := get_canvas_transform() * Vector2(ORIGEM.x + destino * passo + metade, ORIGEM.y + metade)
	var teto_y := 92.0
	var teto := AlcapaoVisual.new()
	teto.position = Vector2(centro_destino.x, teto_y)
	camada_efeitos.add_child(teto)
	var abrir_teto := create_tween()
	abrir_teto.tween_property(teto, "abertura", 1.0, 0.3)
	await abrir_teto.finished

	var corpo := ColorRect.new()
	corpo.size = marcador.size
	corpo.color = cor_marcador
	corpo.position = Vector2(centro_destino.x - corpo.size.x / 2.0, teto_y)
	camada_efeitos.add_child(corpo)
	var topo_final := (get_canvas_transform() * marcador.position).y
	var despencar := create_tween()
	despencar.tween_property(corpo, "position:y", topo_final, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await despencar.finished

	# 4) Impacto: o marcador "amassa" ao pousar, levanta poeira e a tela treme
	corpo.queue_free()
	marcador.scale = Vector2(1.4, 0.6)
	marcador.modulate.a = 1.0
	create_tween().tween_property(marcador, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if aura:
		aura.explodir("poeira")
	_tremer(10.0)
	_flash_tela(Color(0.6, 0.5, 0.4), 0.12)

	var fechar_teto := create_tween()
	fechar_teto.tween_property(teto, "modulate:a", 0.0, 0.3)
	fechar_teto.tween_callback(teto.queue_free)


# O alçapão derruba mais nos níveis altos (Corda e Acrobacia reduzem 20% cada)
func _recuo_do_nivel() -> int:
	if nivel >= 20:
		return 10
	if nivel >= 10:
		return 5
	return 3


func _recuo_efetivo() -> int:
	var base := _recuo_do_nivel()
	return maxi(base - ceili(base * 0.2 * reducao_queda), 1)


func _cair_no_alcapao() -> void:
	var recuo := mini(_recuo_efetivo(), posicao_atual)
	if recuo <= 0:
		_aviso("Você se segurou na corda e não caiu!", COR_AVISO_BOM)
		return
	_aviso("Alçapão! Você cai %d casas." % recuo, COR_AVISO_MAL)
	_tremer(5.0)

	var origem := posicao_atual
	posicao_atual -= recuo
	await _animar_queda(origem, posicao_atual)

	# Se caiu em cima de outra armadilha, ela também te pega
	# (buffs, baús e outro alçapão não contam)
	var tipo := tipos_casas[posicao_atual]
	if tipo != TipoCasa.ALCAPAO and ARMADILHAS.has(tipo):
		_aviso("Você caiu em cima de: %s!" % ARMADILHAS[tipo]["nome"], COR_AVISO_MAL)
		_aplicar_efeito_armadilha(tipo)


# ======================================================
#  VIDA E FIM DE JOGO
# ======================================================

func _atualizar_vida() -> void:
	label_hp.text = "%d / %d" % [vida, vida_maxima]
	var tema := _tema_do_nivel()
	label_nivel.text = "NÍVEL %d  -  %s" % [nivel, tema["nome"]]
	label_nivel.add_theme_color_override("font_color", tema["cor"])
	hud_moedas.definir(Salvamento.ouro + ouro_run)
	_atualizar_barras()
	_atualizar_status()


func _fim_de_jogo() -> void:
	if jogo_terminou:
		return
	jogo_terminou = true
	botao_rolar.disabled = true
	dado_fisico.habilitado = false
	_atualizar_botao_habilidade()
	_pulsar_botao(false)
	timer_dica.stop()

	# O ouro da partida vai para o seu "banco" permanente (ouro dos baús + bônus por nível)
	var ouro_total := _calcular_ouro_total()
	Salvamento.registrar_run(nivel, ouro_total)

	# Um instante para o jogador ver o golpe final
	await get_tree().create_timer(0.7).timeout

	var coluna := _criar_overlay(0.88)
	var titulo := _novo_label("VOCÊ MORREU", 64, Color(0.9, 0.2, 0.2), false)
	var detalhe := _novo_label("Você chegou ao nível %d" % nivel, 26, Color(0.85, 0.85, 0.9), false)
	var estatisticas := _novo_label("Buffs obtidos: %d" % buffs_pegos, 22, Color(0.85, 0.85, 0.9), false)
	var recompensa := _novo_label("Ganhou: +%s   (total: %s)" % [Moedas.formatar(ouro_total), Moedas.formatar(Salvamento.ouro)], 28, COR_OURO, false)

	var botao := Button.new()
	botao.text = "JOGAR DE NOVO"
	botao.custom_minimum_size = Vector2(300, 70)
	botao.pivot_offset = Vector2(150, 35)
	botao.focus_mode = Control.FOCUS_NONE
	_estilizar_botao_dourado(botao, 28)
	botao.pressed.connect(_reiniciar)

	var botao_menu := Button.new()
	botao_menu.text = "MENU"
	botao_menu.custom_minimum_size = Vector2(300, 54)
	botao_menu.focus_mode = Control.FOCUS_NONE
	Estilo.botao_secundario(botao_menu, 22)
	botao_menu.pressed.connect(_ir_para_menu)

	coluna.add_child(titulo)
	coluna.add_child(detalhe)
	coluna.add_child(estatisticas)
	coluna.add_child(recompensa)
	coluna.add_child(botao)
	coluna.add_child(botao_menu)

	# Tudo aparece em sequência
	var i := 0
	for item in [titulo, detalhe, estatisticas, recompensa, botao, botao_menu]:
		item.modulate.a = 0.0
		item.create_tween().tween_property(item, "modulate:a", 1.0, 0.4).set_delay(0.2 * i)
		i += 1

	# O botão principal pulsa, igual ao ROLAR
	var pulso := botao.create_tween().set_loops()
	pulso.tween_property(botao, "scale", Vector2(1.06, 1.06), 0.5).set_trans(Tween.TRANS_SINE)
	pulso.tween_property(botao, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)


# Tela de vitória: zerou os 30 níveis
func _vitoria() -> void:
	jogo_terminou = true
	botao_rolar.disabled = true
	dado_fisico.habilitado = false
	_atualizar_botao_habilidade()
	_pulsar_botao(false)
	timer_dica.stop()

	var ouro_total := _calcular_ouro_total() + OURO_VITORIA * Moedas.COBRE_POR_OURO
	Salvamento.registrar_run(nivel, ouro_total, true)

	await get_tree().create_timer(0.8).timeout

	# Fundo dourado escuro e confete caindo: bem diferente da tela de derrota
	var coluna := _criar_overlay(0.94)
	overlay_atual.color = Color(0.09, 0.06, 0.0, overlay_atual.color.a)
	_lancar_confete(overlay_atual)

	var nome_classe := classe_jogador.nome if classe_jogador else "Aventureiro"
	var titulo := _novo_label("VITÓRIA!", 96, COR_OURO, false)
	titulo.add_theme_constant_override("outline_size", 14)
	titulo.add_theme_color_override("font_outline_color", Color(0.35, 0.2, 0.0, 0.9))
	var subtitulo := _novo_label("%s, você é uma lenda de Dice Run!" % nome_classe, 30, Color(1.0, 0.95, 0.7), false)
	var detalhe := _novo_label("Você concluiu os %d níveis" % NIVEL_MAXIMO, 26, Color.WHITE, false)
	var estatisticas := _novo_label("Melhorias obtidas: %d" % buffs_pegos, 22, Color(0.9, 0.9, 0.95), false)
	var recompensa := _novo_label("Ganhou: +%s   (total: %s)" % [Moedas.formatar(ouro_total), Moedas.formatar(Salvamento.ouro)], 30, COR_OURO, false)

	var botao := Button.new()
	botao.text = "JOGAR DE NOVO"
	botao.custom_minimum_size = Vector2(300, 70)
	botao.pivot_offset = Vector2(150, 35)
	botao.focus_mode = Control.FOCUS_NONE
	_estilizar_botao_dourado(botao, 28)
	botao.pressed.connect(_reiniciar)

	var botao_menu := Button.new()
	botao_menu.text = "MENU"
	botao_menu.custom_minimum_size = Vector2(300, 54)
	botao_menu.focus_mode = Control.FOCUS_NONE
	Estilo.botao_secundario(botao_menu, 22)
	botao_menu.pressed.connect(_ir_para_menu)

	var itens := [titulo, subtitulo, detalhe, estatisticas, recompensa, botao, botao_menu]
	for item in itens:
		coluna.add_child(item)
	var i := 0
	for item in itens:
		item.modulate.a = 0.0
		item.create_tween().tween_property(item, "modulate:a", 1.0, 0.5).set_delay(0.25 * i)
		i += 1

	# O título "respira"
	titulo.pivot_offset = Vector2(250, 50)
	var respiro := titulo.create_tween().set_loops()
	respiro.tween_property(titulo, "scale", Vector2(1.06, 1.06), 0.9).set_trans(Tween.TRANS_SINE)
	respiro.tween_property(titulo, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)

	var pulso := botao.create_tween().set_loops()
	pulso.tween_property(botao, "scale", Vector2(1.06, 1.06), 0.5).set_trans(Tween.TRANS_SINE)
	pulso.tween_property(botao, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)


func _lancar_confete(pai: Control) -> void:
	var cores := [Color(1.0, 0.85, 0.3), Color(1.0, 0.5, 0.4), Color(0.5, 0.9, 0.6), Color(0.5, 0.7, 1.0), Color(0.85, 0.55, 1.0)]
	for i in 70:
		var c := ColorRect.new()
		var lado := randf_range(6.0, 12.0)
		c.size = Vector2(lado, lado * randf_range(0.5, 1.4))
		c.color = cores[randi() % cores.size()]
		c.position = Vector2(randf() * 1152.0, -randf_range(20.0, 700.0))
		c.rotation = randf() * TAU
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pai.add_child(c)
		var queda := randf_range(3.5, 7.0)
		c.create_tween().set_loops().tween_property(c, "position:y", 700.0, queda).from(c.position.y)
		c.create_tween().set_loops().tween_property(c, "rotation", randf_range(-TAU, TAU), randf_range(1.5, 3.0)).as_relative()


func _reiniciar() -> void:
	get_tree().reload_current_scene()


func _ir_para_menu() -> void:
	get_tree().change_scene_to_file(CENA_MENU)


# ======================================================
#  CÂMERA E JUICE
# ======================================================

func _atualizar_camera(animado := true, x_marcador := -1.0, duracao := 0.2) -> void:
	if x_marcador < 0.0:
		x_marcador = marcador.position.x

	# Limite: não mostrar espaço vazio depois do fim do tabuleiro
	var fim_do_tabuleiro := ORIGEM.x + total_casas * (TAMANHO_CASA + ESPACO)
	var alvo_x := minf(x_marcador + 200.0, fim_do_tabuleiro - METADE_LARGURA + 36.0)
	# Limite: não passar do início
	var alvo := Vector2(maxf(alvo_x, METADE_LARGURA), METADE_ALTURA)

	if tween_camera:
		tween_camera.kill()

	if animado:
		tween_camera = create_tween()
		tween_camera.tween_property(camera, "position", alvo, duracao)
	else:
		camera.position = alvo


func _tremer(intensidade := 8.0) -> void:
	var tween := create_tween()
	for i in 6:
		var desvio := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * intensidade
		tween.tween_property(camera, "offset", desvio, 0.03)
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.03)


# Efeito de cura: um brilho verde e vários "+" subindo em volta do marcador
func _efeito_cura() -> void:
	if aura:
		aura.brilho_cura()
	for i in 8:
		var sinal := _novo_label("+", randi_range(18, 30), Color(0.5, 1.0, 0.6), false)
		sinal.add_theme_constant_override("outline_size", 4)
		sinal.add_theme_color_override("font_outline_color", Color(0.0, 0.25, 0.05, 0.85))
		sinal.position = Vector2(randf_range(-16.0, 30.0), randf_range(-8.0, 24.0))
		sinal.modulate.a = 0.0
		marcador.add_child(sinal)

		var atraso := randf() * 0.35
		var t := sinal.create_tween().set_parallel(true)
		t.tween_property(sinal, "modulate:a", 1.0, 0.15).set_delay(atraso)
		t.tween_property(sinal, "position:y", sinal.position.y - randf_range(30.0, 58.0), 0.9) \
			.set_delay(atraso).set_trans(Tween.TRANS_SINE)
		t.tween_property(sinal, "modulate:a", 0.0, 0.4).set_delay(atraso + 0.55)
		t.chain().tween_callback(sinal.queue_free)


# O marcador pisca em branco e volta à cor da classe
func _piscar() -> void:
	marcador.color = Color.WHITE
	var tween := create_tween()
	tween.tween_property(marcador, "color", _cor_do_marcador(), 0.25)
