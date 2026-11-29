class_name ControleVolume
extends VBoxContainer
## Linhas de volume (Geral, Música e Sons, de Volume.CANAIS), usadas na pausa e
## no menu inicial. Cada linha tem: nome, barra (0 a 100%), porcentagem e a
## caixa "Mudo".
## - Mudo e nível são separados: tirar o mudo volta ao nível de antes (se
##   estava em 0%, volta em 50%). Mexer na barra de um canal mudo tira o mudo.
## - Com o Geral desligado, as outras linhas ficam apagadas (nada toca).
## - Mexer em Geral ou Sons toca um somzinho de teste.
## Muda o volume na hora; quem abre a tela chama Volume.salvar() ao fechar.
## Precisa estar dentro de um Control com o tema parchment (TelaPixel.raiz).

const LARGURA_NOME := 40
const LARGURA_BARRA := 64
const LARGURA_PCT := 24
## Intervalo mínimo entre dois sons de teste (ms).
const INTERVALO_TESTE := 120
const SOM_TESTE := "interface/mover"

## bus -> {"barra", "pct", "mudo", "nome"}
var _linhas := {}
var _ultimo_teste := 0


func _init() -> void:
	add_theme_constant_override("separation", 3)
	for c in Volume.CANAIS:
		_criar_linha(c[0], c[1])
	atualizar()


## Relê os valores do Volume (chame ao abrir a tela).
func atualizar() -> void:
	for bus in _linhas:
		_mostrar(bus)


## Primeiro controle da lista (para dar foco pelo teclado).
func primeira_barra() -> HSlider:
	return _linhas[Volume.CANAIS[0][0]]["barra"]


func _criar_linha(bus: String, texto: String) -> void:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 4)

	var nome := _rotulo(texto, TelaPixel.COR_TINTA_FRACA)
	nome.custom_minimum_size.x = LARGURA_NOME
	linha.add_child(nome)

	var barra := HSlider.new()
	barra.min_value = 0.0
	barra.max_value = 1.0
	barra.step = 0.05
	barra.custom_minimum_size = Vector2(LARGURA_BARRA, 12)
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra.value_changed.connect(_mudou_nivel.bind(bus))
	linha.add_child(barra)

	var pct := _rotulo("", TelaPixel.COR_TINTA)
	pct.custom_minimum_size.x = LARGURA_PCT
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	linha.add_child(pct)

	var mudo := CheckBox.new()
	mudo.text = "Mudo"
	mudo.toggled.connect(_mudou_mudo.bind(bus))
	linha.add_child(mudo)

	add_child(linha)
	_linhas[bus] = {"barra": barra, "pct": pct, "mudo": mudo, "nome": nome}


func _mudou_nivel(valor: float, bus: String) -> void:
	Volume.definir_nivel(bus, valor)
	if valor > 0.001 and Volume.mudo(bus):
		Volume.definir_mudo(bus, false)
	atualizar()
	_testar(bus)


func _mudou_mudo(ligado: bool, bus: String) -> void:
	Volume.definir_mudo(bus, ligado)
	if not ligado and Volume.nivel(bus) <= 0.001:
		Volume.definir_nivel(bus, Volume.NIVEL_AO_DESMUTAR)
	atualizar()
	if not ligado:
		_testar(bus)


func _mostrar(bus: String) -> void:
	var barra: HSlider = _linhas[bus]["barra"]
	var pct: Label = _linhas[bus]["pct"]
	var mudo: CheckBox = _linhas[bus]["mudo"]
	var nome: Label = _linhas[bus]["nome"]
	barra.set_value_no_signal(Volume.nivel(bus))
	mudo.set_pressed_no_signal(Volume.mudo(bus))
	pct.text = "--" if Volume.mudo(bus) else "%d%%" % roundi(Volume.nivel(bus) * 100.0)
	# canal desligado, ou outro canal com o Geral desligado: linha apagada
	var apagada := Volume.desligado(bus) or (bus != "Master" and Volume.desligado("Master"))
	barra.modulate.a = 0.45 if apagada else 1.0
	pct.modulate.a = 0.45 if apagada else 1.0
	nome.modulate.a = 0.6 if apagada else 1.0


## Somzinho para ouvir o nível novo (a música já se ouve sozinha).
func _testar(bus: String) -> void:
	if bus == "Musica":
		return
	var agora := Time.get_ticks_msec()
	if agora - _ultimo_teste < INTERVALO_TESTE:
		return
	_ultimo_teste = agora
	Som.tocar(SOM_TESTE, 0.0, 1.0, 0.0)


func _rotulo(texto: String, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
