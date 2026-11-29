extends TelaPixel
## Carta do filho, escrita com sangue num pergaminho. Aparece só no "Novo
## jogo" do menu inicial (depois da escolha da dificuldade), antes do 1º
## andar: explica por que o Pai está ali. "Continuar" não mostra a carta.
##
## As letras vão sendo escritas uma a uma, vermelhas e frescas, e escurecem
## ao secar; algumas escorrem. A última linha sai tremida e mais rápida, e o
## "-" final vira um risco arrastado pelo papel (alguém puxou a mão dele),
## com o grito do monstro e o papel tremendo.
##
## Qualquer tecla ou clique: escreve tudo de uma vez. Depois de pronta, a
## próxima tecla segue para o jogo (sinal `terminou`; o menu chama o
## Jogo.novo_jogo). A música do menu para enquanto a carta está aberta.

signal terminou

const PARAGRAFOS := [
	"Papai, me salva por favor",
	"O monstro grande me pegou, ele saiu agora dizendo que ja voltava, mas acho que estou ouvindo algum barulho",
	"PAPAI ELE VOLTOU POR FAV-",
]
## Largura do texto dentro do papel (pixels da TELA).
const LARGURA_TEXTO := 268
## Espaço entre a borda do pergaminho e o texto.
const MARGEM := 12
## Depois de pronta, espera isso antes de aceitar a tecla de seguir.
const ESPERA_SEGUIR := 0.4
const TEMPO_TREMOR := 0.45

var _papel: PanelContainer
var _escrita: Escrita
var _dica: Label
var _t := 0.0
var _porta := false
var _gritou := false
var _pronto := false
var _saindo := false
var _seguir_em := 0.0
var _base_papel := Vector2.ZERO
var _tremor := 0.0


func _ready() -> void:
	layer = 30  # acima do menu (20); o fade do Jogo (100) fica por cima
	process_mode = Node.PROCESS_MODE_ALWAYS
	_montar_base(Color(0.02, 0.0, 0.01))

	_papel = PanelContainer.new()
	_papel.theme_type_variation = &"ParchmentPanel"
	_papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_papel)
	var margem := MarginContainer.new()
	for lado in ["left", "top", "right", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, MARGEM)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_papel.add_child(margem)
	_escrita = Escrita.new()
	margem.add_child(_escrita)
	_escrita.montar(PARAGRAFOS, LARGURA_TEXTO)
	_papel.reset_size()
	_base_papel = ((TELA - _papel.size) / 2.0).floor() - Vector2(0, 6)
	_papel.position = _base_papel

	_dica = _rotulo("Enter: continuar", COR_CLARA_FRACA)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.position = Vector2(0, TELA.y - 16)
	_dica.size = Vector2(TELA.x, 14)
	_dica.modulate.a = 0.0
	raiz.add_child(_dica)

	# o papel aparece devagar, no silêncio
	Musica.parar()
	raiz.modulate.a = 0.0
	create_tween().tween_property(raiz, "modulate:a", 1.0, 0.7)
	Som.tocar("mundo/bilhete", -4.0, 0.9, 0.0)


func _process(delta: float) -> void:
	if _saindo:
		return
	_t += delta
	_escrita.tempo = _t
	if not _gritou and _t >= _escrita.t_grito:
		_gritar()  # (pulou a escrita: a porta não toca mais)
	if not _porta and _t >= _escrita.t_porta:
		_porta = true
		Som.tocar("mundo/porta_abrir", -6.0, 0.7, 0.0)
	if not _pronto and _t >= _escrita.t_fim:
		_pronto = true
		_seguir_em = _t + ESPERA_SEGUIR
	if _pronto:
		_dica.modulate.a = minf(1.0, _t - _seguir_em + ESPERA_SEGUIR) * (0.6 + 0.4 * sin(_t * 2.5))
	if _tremor > 0.0:
		_tremor -= delta
		var forca: float = 2.0 * clampf(_tremor / TEMPO_TREMOR, 0.0, 1.0)
		_papel.position = _base_papel + Vector2(randf_range(-forca, forca), randf_range(-forca, forca)).round()
	else:
		_papel.position = _base_papel


func _gritar() -> void:
	_gritou = true
	_porta = true
	_tremor = TEMPO_TREMOR
	Som.tocar("inimigos/feiticeiro_ataque", 2.0, 0.7, 0.0)


func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()  # nada passa para o menu por baixo
	if _saindo or not event.is_pressed() or event.is_echo():
		return
	if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		return
	if not _pronto:
		# escreve tudo de uma vez (o risco final e o grito ainda acontecem)
		_t = maxf(_t, _escrita.t_grito)
		return
	if _t >= _seguir_em:
		_seguir()


func _seguir() -> void:
	_saindo = true
	_papel.position = _base_papel
	Som.tocar("interface/livro_fechar", 0.0, 0.8, 0.0)
	var tw := create_tween()
	tw.tween_property(raiz, "modulate:a", 0.0, 0.6)
	await tw.finished
	terminou.emit()


## O texto em sangue, desenhado letra a letra (posições sorteadas com semente
## fixa: a carta é sempre igual). `tempo` é o relógio da carta; cada letra
## aparece no seu instante e vai secando.
class Escrita extends Control:
	const TAM := 10
	const ALTURA_LINHA := 13
	const ENTRE_PARAGRAFOS := 7
	## Espaço embaixo do texto para o risco final.
	const ESPACO_RISCO := 26
	const COR_FRESCA := Color(0.80, 0.07, 0.05)
	const COR_SECA := Color(0.43, 0.02, 0.03)
	const COR_SOMBRA := Color(0.22, 0.0, 0.01, 0.45)
	const COR_MANCHA := Color(0.35, 0.08, 0.04, 0.14)
	## Segundos para o sangue fresco secar (escurecer).
	const SECAR := 1.6
	## Segundos por letra (normal / na última linha, com pressa).
	const RITMO := 0.055
	const RITMO_PANICO := 0.032
	const ESPERA_INICIO := 0.9
	## Silêncio (e a porta) antes da última linha.
	const ESPERA_PANICO := 1.4
	## O risco depois do "-": comprimento em pixels e duração.
	const RISCO := 44
	const TEMPO_RISCO := 0.3

	var tempo := 0.0:
		set(v):
			tempo = v
			queue_redraw()
	## Quando a porta range (antes da última linha), quando o "-" sai e
	## quando a carta fica pronta.
	var t_porta := 0.0
	var t_grito := 0.0
	var t_fim := 0.0

	var _fonte: Font
	var _letras: Array[Dictionary] = []  # c, pos, t
	var _pingos: Array[Dictionary] = []  # x, y, t, tam, dur
	var _manchas: Array[Rect2] = []      # manchas velhas no papel
	var _respingos: Array[Rect2] = []    # aparecem com o grito
	var _risco_inicio := Vector2.ZERO

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func montar(paragrafos: Array, largura: float) -> void:
		_fonte = get_theme_font(&"font", &"Label")
		if _fonte == null:
			_fonte = ThemeDB.fallback_font
		var rng := RandomNumberGenerator.new()
		rng.seed = 1984
		var subida: float = _fonte.get_ascent(TAM)
		var y := 0.0
		var t := ESPERA_INICIO
		var ultima := Vector2.ZERO
		for i in paragrafos.size():
			var panico: bool = i == paragrafos.size() - 1
			if panico:
				t_porta = t + 0.2
				t += ESPERA_PANICO
			for linha in _quebrar(str(paragrafos[i]), largura):
				var inclinacao: float = rng.randf_range(-0.018, 0.018)
				var x := 0.0
				for c in linha:
					var avanco: float = _fonte.get_char_size(c.unicode_at(0), TAM).x
					if c != " ":
						var tremor: int = 2 if panico else 1
						var dy: int = 0
						if rng.randf() < (0.6 if panico else 0.25):
							dy = rng.randi_range(-tremor, tremor)
						var dx: int = rng.randi_range(0, 1) if panico else 0
						var pos := Vector2(x + dx, y + subida + roundf(x * inclinacao) + dy)
						_letras.append({"c": c, "pos": pos, "t": t})
						ultima = pos
						if rng.randf() < (0.3 if panico else 0.08):
							_pingos.append({
								"x": pos.x + rng.randi_range(1, maxi(1, int(avanco) - 3)),
								"y": pos.y,
								"t": t + rng.randf_range(0.2, 0.9),
								"tam": rng.randi_range(2, 7 if panico else 5),
								"dur": rng.randf_range(1.2, 2.6),
							})
					x += avanco
					t += RITMO_PANICO if panico else RITMO
					if c == ",":
						t += 0.3
					elif c == ".":
						t += 0.45
				t += 0.12  # fim da linha
				y += ALTURA_LINHA
			y += ENTRE_PARAGRAFOS
			t += 0.5
		# o "-" é a última letra: o risco sai dele
		t_grito = t
		if not _letras.is_empty():
			var t_ultima: float = _letras[-1].t
			t_grito = t_ultima + RITMO_PANICO
		t_fim = t_grito + TEMPO_RISCO + 0.9
		_risco_inicio = ultima + Vector2(4, -4)
		var fim := _ponto_do_risco(RISCO)
		for _i in 9:
			var tam: int = rng.randi_range(1, 2)
			var p := fim + Vector2(rng.randi_range(-12, 10), rng.randi_range(-8, 8))
			_respingos.append(Rect2(p.round(), Vector2(tam, tam)))
		_respingos.append(Rect2((fim + Vector2(-1, -1)).round(), Vector2(3, 3)))
		for _i in 4:
			var centro := Vector2(rng.randf_range(0, largura), rng.randf_range(0, y))
			for _j in 5:
				var tam: int = rng.randi_range(2, 4)
				_manchas.append(Rect2((centro + Vector2(rng.randi_range(-4, 4), rng.randi_range(-3, 3))).round(), Vector2(tam, tam)))
		custom_minimum_size = Vector2(largura, ceilf(y - ENTRE_PARAGRAFOS + ESPACO_RISCO))

	func _quebrar(texto: String, largura: float) -> PackedStringArray:
		var linhas := PackedStringArray()
		var atual := ""
		for palavra in texto.split(" "):
			var teste: String = palavra if atual == "" else atual + " " + palavra
			if atual != "" and _largura(teste) > largura:
				linhas.append(atual)
				atual = palavra
			else:
				atual = teste
		if atual != "":
			linhas.append(atual)
		return linhas

	func _largura(s: String) -> float:
		var w := 0.0
		for c in s:
			w += _fonte.get_char_size(c.unicode_at(0), TAM).x
		return w

	## Ponto `s` pixels ao longo do risco: sai para a direita e cai.
	func _ponto_do_risco(s: float) -> Vector2:
		return _risco_inicio + Vector2(s * 0.9, s * 0.35 + s * s * 0.007)

	func _cor(idade: float) -> Color:
		return COR_FRESCA.lerp(COR_SECA, clampf(idade / SECAR, 0.0, 1.0))

	func _draw() -> void:
		if _fonte == null:
			return
		for r in _manchas:
			draw_rect(r, COR_MANCHA)
		for l in _letras:
			var lt: float = l.t
			if tempo < lt:
				break  # as letras estão em ordem
			var pos: Vector2 = l.pos
			var c: String = l.c
			draw_char(_fonte, pos + Vector2(0, 1), c, TAM, COR_SOMBRA)
			draw_char(_fonte, pos, c, TAM, _cor(tempo - lt))
		for p in _pingos:
			var pt: float = p.t
			var idade: float = tempo - pt
			if idade <= 0.0:
				continue
			var dur: float = p.dur
			var tam: float = p.tam
			var k: float = ease(clampf(idade / dur, 0.0, 1.0), 0.4)
			var comp: int = roundi(tam * k)
			var x: float = p.x
			var y: float = p.y
			var cor := _cor(idade)
			if comp > 0:
				draw_rect(Rect2(x, y, 1, comp), cor)
			if comp >= 2:
				draw_rect(Rect2(x, y + comp - 1, 2, 2), cor)  # a gota na ponta
		if tempo >= t_grito:
			var idade := tempo - t_grito
			var cor := _cor(idade)
			var ate: float = RISCO * clampf(idade / TEMPO_RISCO, 0.0, 1.0)
			var s := 0.0
			while s <= ate:
				var grosso: float = 2.0 if s < RISCO * 0.6 else 1.0
				draw_rect(Rect2(_ponto_do_risco(s).round(), Vector2(grosso, grosso)), cor)
				s += 1.0
			if idade >= TEMPO_RISCO:
				for r in _respingos:
					draw_rect(r, cor)
