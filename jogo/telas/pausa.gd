extends TelaPixel
## Pausa (Esc durante o jogo; criada pelo autoload Jogo). O jogo para e a tela
## mostra as teclas e o volume (Geral, Música e Sons, com mudo em cada um:
## jogo/telas/controle_volume.gd). O volume fica em user://config.cfg (classe
## Volume) e é salvo ao fechar. Embaixo do volume aparece a dificuldade do
## jogo (só para ver: ela é escolhida no Novo jogo). Esc ou "Continuar" voltam ao jogo.

signal fechou

const CONTROLES := [
	["WASD / setas", "andar"],
	["Clique", "atacar (mira no mouse)"],
	["Espaço", "esquivar"],
	["E", "interagir / ler"],
	["R", "livro de receitas"],
	["Tab", "inventário"],
	["1  2  3", "trocar de arma"],
	["Q", "usar curativo"],
	["Esc", "pausa"],
]

var _volume: ControleVolume
var _dificuldade: Label
var _continuar: Button


func _ready() -> void:
	layer = 101  # acima dos textos do Jogo (100); fecha antes de qualquer fade
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_montar_base(Color(0, 0, 0, 0.6))

	var janela := _painel(10)
	raiz.add_child(janela)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	janela.add_child(col)

	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override("separation", 14)
	col.add_child(colunas)

	# controles
	var esq := VBoxContainer.new()
	esq.add_theme_constant_override("separation", 1)
	esq.add_child(_rotulo("Controles", COR_TINTA))
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 0)
	for c in CONTROLES:
		grade.add_child(_rotulo(c[0], COR_TINTA))
		grade.add_child(_rotulo(c[1], COR_TINTA_FRACA))
	esq.add_child(grade)
	colunas.add_child(esq)

	var lombada := ColorRect.new()
	lombada.color = COR_TINTA_FRACA
	lombada.custom_minimum_size = Vector2(1, 0)
	colunas.add_child(lombada)

	# volume
	var dir := VBoxContainer.new()
	dir.add_theme_constant_override("separation", 2)
	dir.add_child(_rotulo("Volume", COR_TINTA))
	_volume = ControleVolume.new()
	dir.add_child(_volume)
	_dificuldade = _rotulo("", COR_TINTA_FRACA)
	dir.add_child(_dificuldade)
	colunas.add_child(dir)

	var botoes := HBoxContainer.new()
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	botoes.add_theme_constant_override("separation", 6)
	_continuar = _botao("Continuar", fechar, 76)
	botoes.add_child(_continuar)
	botoes.add_child(_botao("Menu inicial", _ir_menu, 76))
	botoes.add_child(_botao("Sair do jogo", _sair, 76))
	col.add_child(botoes)

	var faixa := CenterContainer.new()
	faixa.size = Vector2(TELA.x, 18)
	raiz.add_child(faixa)
	faixa.add_child(_faixa("Pausa"))

	# centraliza a janela e põe a faixa em cima dela
	janela.reset_size()
	janela.position = ((TELA - janela.size) / 2.0).floor() + Vector2(0, 4)
	faixa.position = Vector2(0, janela.position.y - 9)


func abrir() -> void:
	if visible:
		return
	visible = true
	get_tree().paused = true
	Som.tocar("interface/livro_abrir", 0.0, 1.0, 0.0)
	_volume.atualizar()
	_dificuldade.text = "Dificuldade: %s" % Jogo.dados_dificuldade().nome
	_continuar.grab_focus()


func fechar() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	Volume.salvar()
	Som.tocar("interface/livro_fechar", 0.0, 1.0, 0.0)
	fechou.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		fechar()


func _ir_menu() -> void:
	fechar()
	Jogo.ir_para_menu()


func _sair() -> void:
	Volume.salvar()
	Jogo.sair_do_jogo()
