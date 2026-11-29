class_name Volume
extends RefCounted
## Volume do jogo: nível (0 a 1) e "mudo" de cada canal, nos barramentos do
## default_bus_layout.tres. Os dois são independentes: tirar o mudo volta ao
## nível que estava antes.
## Fica guardado em user://config.cfg (não no save: sobrevive a um Novo jogo).
## O Jogo chama `carregar()` ao abrir o jogo; as telas de volume
## (jogo/telas/controle_volume.gd) mudam os valores e chamam `salvar()` ao fechar.

const CONFIG := "user://config.cfg"
## Barramento -> nome na tela. "Master" mexe em tudo de uma vez.
const CANAIS := [["Master", "Geral"], ["Musica", "Música"], ["Efeitos", "Sons"]]
## Nível usado ao tirar o mudo de um canal que estava em 0%.
const NIVEL_AO_DESMUTAR := 0.5

static var _nivel := {}
static var _mudo := {}


static func carregar() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG)  # sem arquivo: tudo em 100% e sem mudo
	for c in CANAIS:
		var bus: String = c[0]
		_nivel[bus] = clampf(float(cfg.get_value("volume", bus, 1.0)), 0.0, 1.0)
		_mudo[bus] = bool(cfg.get_value("mudo", bus, false))
		_aplicar(bus)


static func salvar() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG)  # mantém outras seções que o arquivo tiver
	for bus in _nivel:
		cfg.set_value("volume", bus, _nivel[bus])
		cfg.set_value("mudo", bus, _mudo[bus])
	cfg.save(CONFIG)


static func nivel(bus: String) -> float:
	return _nivel.get(bus, 1.0)


static func mudo(bus: String) -> bool:
	return _mudo.get(bus, false)


## true quando o canal não toca nada (mudo ou em 0%).
static func desligado(bus: String) -> bool:
	return mudo(bus) or nivel(bus) <= 0.001


static func definir_nivel(bus: String, valor: float) -> void:
	_nivel[bus] = clampf(valor, 0.0, 1.0)
	_aplicar(bus)


static func definir_mudo(bus: String, valor: bool) -> void:
	_mudo[bus] = valor
	_aplicar(bus)


static func _aplicar(bus: String) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i == -1:
		return
	AudioServer.set_bus_mute(i, desligado(bus))
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(nivel(bus), 0.001)))
