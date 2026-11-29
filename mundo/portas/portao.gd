extends StaticBody2D
## Portão de grade. Destrancado, funciona como as portas (abre quando o Pai
## chega perto). Trancado, só abre pela alavanca ligada a ele (alavanca.gd),
## e aí fica levantado de vez.
## Com `exigir_monstros_mortos` (portão do santuário do feiticeiro), fica
## selado enquanto houver monstro vivo em qualquer andar, menos os de dentro
## do santuário (Jogo.monstros_restantes). Depois abre como um portão comum.

## Começa trancado (precisa de alavanca).
@export var trancado := false
@export var mensagem_trancado := "O portão não abre. Deve haver uma alavanca por perto."
## Selado até todos os outros monstros do jogo morrerem.
@export var exigir_monstros_mortos := false
## "%s" vira a contagem ("3 monstros (1 no 1º andar, 2 no 2º andar)").
@export var mensagem_selado := "Uma força sombria sela o portão. Ainda restam %s."

## Selado pelos monstros vivos. A sala.gd lê isto para não acender a sala.
var selado: bool:
	get:
		return exigir_monstros_mortos and not Jogo.monstros_restantes().is_empty()

var _levantado := false

@onready var sprite := $AnimatedSprite2D
@onready var collision := $CollisionShape2D
@onready var area := $Area2D


func _ready() -> void:
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if bloqueado:
		Jogo.mostrar_mensagem("Trancado! Derrote todos os monstros da sala.", 1.5)
		Som.tocar_em("mundo/porta_trancada", global_position)
		return
	if _levantado:
		return
	if selado:
		Jogo.mostrar_mensagem(mensagem_selado % Jogo.descrever_monstros_restantes(), 3.5)
		Som.tocar_em("mundo/porta_trancada", global_position)
		return
	if trancado:
		Jogo.mostrar_mensagem(mensagem_trancado)
		Som.tocar_em("mundo/porta_trancada", global_position)
		return
	sprite.play("opening")
	Som.tocar_em("mundo/portao_abrir", global_position)
	collision.set_deferred("disabled", true)


func _on_body_exited(body: Node) -> void:
	if not body.is_in_group("player") or _levantado or trancado or bloqueado:
		return
	if sprite.animation != "opening":
		return  # selado: não chegou a abrir
	sprite.play("closing")
	Som.tocar_em("mundo/portao_fechar", global_position)
	collision.set_deferred("disabled", false)


## Sala bloqueada (sala.gd, GDD 3.5): fecha o portão até a sala ser vencida.
var bloqueado := false


func bloquear() -> void:
	bloqueado = true
	if sprite.animation == "opening":
		sprite.play("closing")
		Som.tocar_em("mundo/portao_fechar", global_position)
	collision.set_deferred("disabled", false)


func liberar() -> void:
	bloqueado = false
	if _levantado or (not trancado and Jogo._pai_ativo() and area.overlaps_body(Jogo.pai)):
		sprite.play("opening")
		Som.tocar_em("mundo/portao_abrir", global_position)
		collision.set_deferred("disabled", true)


## Chamado pela alavanca: levanta o portão e ele não fecha mais.
## `imediato` = já aparece levantado, sem animação (estado vindo do save).
func destrancar(imediato := false) -> void:
	trancado = false
	_levantado = true
	if bloqueado:
		return
	sprite.play("opening")
	if not imediato:
		Som.tocar_em("mundo/portao_abrir", global_position)
	if imediato:
		sprite.frame = sprite.sprite_frames.get_frame_count("opening") - 1
		sprite.pause()
	collision.set_deferred("disabled", true)
