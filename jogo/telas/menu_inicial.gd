extends TelaPixel
## Menu inicial (primeira tela do jogo, a cena principal do projeto):
## Novo jogo, Continuar (só aparece quando existe save de um jogo ainda não
## zerado), Volume, Créditos e Sair.
## Novo jogo abre a escolha da dificuldade (Fácil, Médio ou Difícil, de
## Itens.DIFICULDADES; o foco começa no Médio) e, se já existe save, pede
## confirmação antes de apagar. Depois aparece a carta do filho, escrita com
## sangue (carta_filho.gd), e só então o jogo começa.
## Volume abre a janela de volume (Geral, Música e Sons, com mudo:
## controle_volume.gd); fecha com "Voltar" ou Esc e salva.
## Teclado: setas/WASD escolhem, Enter/Espaço confirmam, Esc fecha a pergunta.

const FimFilho := preload("res://jogo/fim_filho.gd")
const CartaFilho := preload("res://jogo/telas/carta_filho.gd")

var _botoes: VBoxContainer
var _continuar: Button
var _novo: Button
var _botao_volume: Button
var _confirmar: PanelContainer
var _nao: Button
var _janela_volume: PanelContainer
var _controle_volume: ControleVolume
var _voltar_volume: Button
var _janela_dificuldade: PanelContainer
var _botoes_dificuldade := {}  # id -> Button
var _descricao_dificuldade: Label
var _dificuldade_escolhida := ""

## Dificuldade com o foco ao abrir a escolha.
const DIFICULDADE_SUGERIDA := "medio"
const LARGURA_DIFICULDADE := 200


func _ready() -> void:
	layer = 20
	_montar_base(Color(0.035, 0.025, 0.045))

	# a chaminha do filho, acesa, em cima do título
	var chama := FimFilho.Chama.new()
	chama.scale = Vector2(0.5, 0.5)  # 2 px da TELA por pixel da chama
	chama.position = Vector2(TELA.x / 2.0 - 9.0, 14)
	raiz.add_child(chama)

	var titulo := _rotulo("Rescue Me", COR_CLARA, 30)
	titulo.add_theme_color_override("font_outline_color", Color(0.25, 0.08, 0.06))
	titulo.add_theme_constant_override("outline_size", 2)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.position = Vector2(0, 50)
	titulo.size = Vector2(TELA.x, 40)
	raiz.add_child(titulo)
	var sub := _rotulo("Enquanto a luz dele brilhar, ainda dá tempo.", COR_CLARA_FRACA)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 88)
	sub.size = Vector2(TELA.x, 14)
	raiz.add_child(sub)

	_botoes = VBoxContainer.new()
	_botoes.add_theme_constant_override("separation", 3)
	_botoes.position = Vector2(TELA.x / 2.0 - 56, 106)
	raiz.add_child(_botoes)
	_novo = _botao("Novo jogo", _novo_jogo)
	_botoes.add_child(_novo)
	_continuar = _botao("Continuar", _continuar_jogo)
	# depois de zerar, o save só leva ao Santuário vazio: só sobra o Novo jogo
	_continuar.visible = Jogo.tem_save() and not Jogo.jogo_zerado()
	_botoes.add_child(_continuar)
	_botao_volume = _botao("Volume", _abrir_volume)
	_botoes.add_child(_botao_volume)
	_botoes.add_child(_botao("Créditos", func(): Jogo.mostrar_creditos(false)))
	_botoes.add_child(_botao("Sair", func(): get_tree().quit()))

	var dica := _rotulo("Setas: escolher    Enter: confirmar", COR_CLARA_FRACA)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.position = Vector2(0, TELA.y - 16)
	dica.size = Vector2(TELA.x, 14)
	raiz.add_child(dica)

	_montar_confirmacao()
	_montar_volume()
	_montar_dificuldade()
	Musica.tocar_andar("andar1")
	(_continuar if _continuar.visible else _novo).grab_focus()


func _montar_confirmacao() -> void:
	_confirmar = _painel(10)
	_confirmar.visible = false
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_confirmar.add_child(col)
	var pergunta := _rotulo("Começar do zero?\nO jogo salvo será apagado.", COR_TINTA)
	pergunta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(pergunta)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 6)
	linha.add_child(_botao("Apagar e começar", _apagar_e_comecar, 96))
	_nao = _botao("Voltar", _fechar_confirmacao, 64)
	linha.add_child(_nao)
	col.add_child(linha)
	raiz.add_child(_confirmar)


func _montar_volume() -> void:
	_janela_volume = _painel(10)
	_janela_volume.visible = false
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_janela_volume.add_child(col)
	var titulo := _rotulo("Volume", COR_TINTA)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(titulo)
	_controle_volume = ControleVolume.new()
	col.add_child(_controle_volume)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	_voltar_volume = _botao("Voltar", _fechar_volume, 64)
	linha.add_child(_voltar_volume)
	col.add_child(linha)
	raiz.add_child(_janela_volume)


func _abrir_volume() -> void:
	for b in _botoes.get_children():
		b.disabled = true
	_controle_volume.atualizar()
	_janela_volume.visible = true
	_janela_volume.reset_size()
	_janela_volume.position = ((TELA - _janela_volume.size) / 2.0).floor() + Vector2(0, 24)
	_controle_volume.primeira_barra().grab_focus()


func _fechar_volume() -> void:
	_janela_volume.visible = false
	Volume.salvar()
	for b in _botoes.get_children():
		b.disabled = false
	_botao_volume.grab_focus()


func _montar_dificuldade() -> void:
	_janela_dificuldade = _painel(10)
	_janela_dificuldade.visible = false
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	_janela_dificuldade.add_child(col)
	var titulo := _rotulo("Escolha a dificuldade", COR_TINTA)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(titulo)
	for id in Itens.ORDEM_DIFICULDADES:
		var b := _botao(Itens.dados_dificuldade(id).nome, _escolheu_dificuldade.bind(id), 96)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.focus_entered.connect(_mostrar_dificuldade.bind(id))
		b.mouse_entered.connect(_mostrar_dificuldade.bind(id))
		col.add_child(b)
		_botoes_dificuldade[id] = b
	_descricao_dificuldade = _rotulo("", COR_TINTA_FRACA)
	_descricao_dificuldade.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_descricao_dificuldade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# altura fixa: a janela não muda de tamanho ao trocar o foco
	_descricao_dificuldade.custom_minimum_size = Vector2(LARGURA_DIFICULDADE, 60)
	col.add_child(_descricao_dificuldade)
	var voltar := _botao("Voltar", _fechar_dificuldade, 64)
	voltar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(voltar)
	raiz.add_child(_janela_dificuldade)


## Texto da dificuldade em foco: a frase da tabela e o que muda.
func _mostrar_dificuldade(id: String) -> void:
	var d := Itens.dados_dificuldade(id)
	var monstros := "Monstros: quantidade e vida normais."
	if d.extras > 0 or d.vida > 1.0:
		monstros = "Monstros: +%d em cada grupo, vida +%d%%." % [d.extras, roundi((d.vida - 1.0) * 100.0)]
	_descricao_dificuldade.text = "%s\n%s\nLuz do filho: apaga com %d de dano." % [d.descricao, monstros, d.danos_luz]


func _novo_jogo() -> void:
	for b in _botoes.get_children():
		b.disabled = true
	_janela_dificuldade.visible = true
	_janela_dificuldade.reset_size()
	_janela_dificuldade.position = ((TELA - _janela_dificuldade.size) / 2.0).floor()
	_botoes_dificuldade[DIFICULDADE_SUGERIDA].grab_focus()
	_mostrar_dificuldade(DIFICULDADE_SUGERIDA)


func _fechar_dificuldade() -> void:
	_janela_dificuldade.visible = false
	for b in _botoes.get_children():
		b.disabled = false
	_novo.grab_focus()


func _escolheu_dificuldade(id: String) -> void:
	_dificuldade_escolhida = id
	_janela_dificuldade.visible = false
	if not Jogo.tem_save():
		_comecar()
		return
	_confirmar.visible = true
	_confirmar.reset_size()
	_confirmar.position = ((TELA - _confirmar.size) / 2.0).floor() + Vector2(0, 24)
	_nao.grab_focus()  # o padrão é não apagar


func _fechar_confirmacao() -> void:
	_confirmar.visible = false
	for b in _botoes.get_children():
		b.disabled = false
	_novo.grab_focus()


func _apagar_e_comecar() -> void:
	_confirmar.visible = false
	_comecar()


func _comecar() -> void:
	for b in _botoes.get_children():
		b.disabled = true
	# a carta do filho conta a história; ao fechar, o jogo começa
	var carta := CartaFilho.new()
	carta.terminou.connect(func(): Jogo.novo_jogo("", _dificuldade_escolhida))
	add_child(carta)


func _continuar_jogo() -> void:
	for b in _botoes.get_children():
		b.disabled = true
	Jogo.continuar_jogo()


func _unhandled_input(event: InputEvent) -> void:
	if _confirmar.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_fechar_confirmacao()
	elif _janela_volume.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_fechar_volume()
	elif _janela_dificuldade.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_fechar_dificuldade()
