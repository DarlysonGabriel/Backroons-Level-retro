extends CharacterBody3D

signal passo_dado(intensidade: float)
signal falha_analogica(forca: float)


class Mola:
	var valor: Vector3 = Vector3.ZERO
	var velocidade: Vector3 = Vector3.ZERO

	func atualizar(alvo: Vector3, omega: float, amortecimento: float, delta: float) -> Vector3:
		var w: float = maxf(omega, 1.0)
		var z: float = clampf(amortecimento, 0.0, 0.99)
		var wd: float = w * sqrt(1.0 - z * z)
		var decaimento: float = exp(-z * w * delta)
		var c: float = cos(wd * delta)
		var s: float = sin(wd * delta)
		var d: Vector3 = valor - alvo

		var nova_velocidade: Vector3 = (
			velocidade * c
			- (d * (w * w) + velocidade * (z * w)) * (s / wd)
		) * decaimento

		valor = alvo + (
			d * c
			+ (velocidade + d * (z * w)) * (s / wd)
		) * decaimento

		velocidade = nova_velocidade
		return valor

	func impulsionar(pico: Vector3, omega: float, amortecimento: float) -> void:
		var w: float = maxf(omega, 1.0)
		var z: float = clampf(amortecimento, 0.0, 0.99)
		var fator: float = exp(-z * acos(z) / sqrt(1.0 - z * z))
		velocidade += pico * (w / fator)


@export_category("Movimento")
@export var WALK_SPEED: float = 4.0
@export var RUN_SPEED: float = 8.0
@export var JUMP_VELOCITY: float = 4.5

@export_category("Câmera")
@export var sensibilidade_mouse: float = 0.3
@export var camera_suavidade: float = 20.0
@export var camera_tremor: float = 0.0025
@export var camera_inclinacao: float = 0.45
@export var fov_corrida: float = 1.5

@export_group("Head Bob")
@export var bob_intensidade: float = 0.75
@export var bob_suavidade: float = 8.0
@export var bob_inclinacao: float = 0.45

@export_group("Inércia da câmera")
@export var olhar_deslocamento: float = 0.0012
@export var olhar_rotacao: float = 0.0014
@export var olhar_atraso: float = 7.0
@export var olhar_limite: float = 0.025

@export_group("Balanço do movimento")
@export var movimento_lateral: float = 0.025
@export var movimento_inclinacao: float = 0.8
@export var movimento_inercia: float = 5.0
@export var movimento_avanco: float = 0.015

@export_group("Câmera analógica")
@export var analogico_intensidade: float = 0.8
@export var analogico_mao_graus: float = 0.25
@export var analogico_mao_frequencia: float = 1.1
@export var analogico_tremor_graus: float = 0.10
@export var analogico_impacto_passo: float = 0.65
@export var analogico_respiracao: float = 0.55
@export var analogico_falha_taxa: float = 0.08
@export var analogico_falha_forca: float = 0.45

@export_category("Fôlego")
@export var folego_atual: float = 100.0
@export var folego_retomada: float = 20.0

@export_category("Outros")
@export var som: AudioStreamPlayer2D


const FOLEGO_MAX: float = 100.0
const TAXA_GASTO: float = 25.0
const TAXA_GANHO: float = 15.0

const ACELERACAO_FATOR: float = 8.0
const FREIO_FATOR: float = 10.0

const PITCH_MIN: float = -60.0
const PITCH_MAX: float = 70.0

const PASSO_WALK: float = 1.7
const PASSO_RUN: float = 2.2

const BOB_VERTICAL_WALK: float = 0.008
const BOB_VERTICAL_RUN: float = 0.018
const BOB_HORIZONTAL_WALK: float = 0.008
const BOB_HORIZONTAL_RUN: float = 0.016
const BOB_ROLL_WALK: float = 0.45
const BOB_ROLL_RUN: float = 1.1
const BOB_PITCH_WALK: float = 0.2
const BOB_PITCH_RUN: float = 0.6

const OMEGA_IMPACTO: float = TAU * 4.5
const AMORT_IMPACTO: float = 0.32
const AMORT_PESO: float = 0.42
const AMORT_OLHAR: float = 0.6
const OMEGA_FALHA: float = TAU * 8.0
const AMORT_FALHA: float = 0.28
const FATOR_MOLA: float = 2.0

const TREMOR_FREQUENCIA: float = 11.0
const DELTA_MAX: float = 0.05


@onready var pivo_horizontal: Node3D = $Pivohorizontal
@onready var camera: Camera3D = $Pivohorizontal/Camera3D

var ruido: FastNoiseLite = FastNoiseLite.new()

var impacto_pos: Mola = Mola.new()
var impacto_rot: Mola = Mola.new()
var peso_pos: Mola = Mola.new()
var peso_rot: Mola = Mola.new()
var olhar_pos: Mola = Mola.new()
var olhar_rot: Mola = Mola.new()
var falha_pos: Mola = Mola.new()
var falha_rot: Mola = Mola.new()

var camera_pos_original: Vector3
var camera_rotacao_original: Vector3
var fov_original: float

var correndo: bool = false
var exausto: bool = false
var instabilidade: float = 0.0

var movimento_mouse: Vector2 = Vector2.ZERO
var mouse_normalizado: Vector2 = Vector2.ZERO
var velocidade_anterior: Vector3 = Vector3.ZERO
var impulso_movimento: Vector3 = Vector3.ZERO
var impacto_pendente: float = 0.0
var estava_no_chao: bool = true

var velocidade_plana: float = 0.0
var peso_passo: float = 0.0
var intensidade_corrida: float = 0.0
var cansaco: float = 0.0
var giro: float = 0.0
var atividade: float = 0.0
var nivel_falha: float = 0.0
var fov_falha: float = 0.0

var fase_passo: float = 0.0
var passo_anterior: int = 0
var fase_respiracao: float = 0.0
var tempo_mao: float = 0.0
var tempo_tremor: float = 0.0
var inclinacao_lateral: float = 0.0

var soma_pos: Vector3 = Vector3.ZERO
var soma_rot: Vector3 = Vector3.ZERO
var camera_pos_suave: Vector3 = Vector3.ZERO
var camera_rot_suave: Vector3 = Vector3.ZERO


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	camera_pos_original = camera.position
	camera_rotacao_original = camera.rotation
	fov_original = camera.fov

	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.fractal_type = FastNoiseLite.FRACTAL_NONE
	ruido.frequency = 1.0
	ruido.seed = randi()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mouse_motion := event as InputEventMouseMotion
		var giro_graus: Vector2 = mouse_motion.relative * sensibilidade_mouse

		rotate_y(deg_to_rad(-giro_graus.x))
		pivo_horizontal.rotation.x = clampf(
			pivo_horizontal.rotation.x - deg_to_rad(giro_graus.y),
			deg_to_rad(PITCH_MIN),
			deg_to_rad(PITCH_MAX)
		)

		movimento_mouse += mouse_motion.relative


func _physics_process(delta: float) -> void:
	var entrada: Vector2 = Input.get_vector("A", "D", "W", "S")

	processar_folego(delta, entrada)
	processar_gravidade(delta)
	processar_pulo()
	processar_movimento(delta, entrada)

	var velocidade_vertical: float = velocity.y
	move_and_slide()

	registrar_inercia(velocidade_vertical)


func _process(delta: float) -> void:
	var dt: float = minf(delta, DELTA_MAX)

	atualizar_estado_camera(dt)
	processar_efeitos_camera(dt)


func processar_folego(delta: float, entrada: Vector2) -> void:
	if exausto and folego_atual >= folego_retomada:
		exausto = false

	correndo = (
		Input.is_action_pressed("correr")
		and entrada != Vector2.ZERO
		and not exausto
		and folego_atual > 0.0
	)

	if correndo:
		folego_atual = maxf(folego_atual - TAXA_GASTO * delta, 0.0)
		exausto = folego_atual <= 0.0
	else:
		folego_atual = minf(folego_atual + TAXA_GANHO * delta, FOLEGO_MAX)


func processar_gravidade(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta


func processar_pulo() -> void:
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		impacto_pendente = maxf(impacto_pendente, 0.3)


func processar_movimento(delta: float, entrada: Vector2) -> void:
	var velocidade_alvo: float = RUN_SPEED if correndo else WALK_SPEED
	var direcao: Vector3 = global_transform.basis * Vector3(entrada.x, 0.0, entrada.y)
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)

	var aceleracao: float = velocidade_alvo * ACELERACAO_FATOR
	if entrada == Vector2.ZERO:
		aceleracao = maxf(horizontal.length(), WALK_SPEED) * FREIO_FATOR

	horizontal = horizontal.move_toward(direcao * velocidade_alvo, aceleracao * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z


func registrar_inercia(velocidade_vertical: float) -> void:
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	impulso_movimento += global_transform.basis.inverse() * (horizontal - velocidade_anterior)
	velocidade_anterior = horizontal

	var no_chao: bool = is_on_floor()
	if no_chao and not estava_no_chao and velocidade_vertical < -2.0:
		impacto_pendente = maxf(
			impacto_pendente,
			clampf((-velocidade_vertical - 2.0) / 10.0 + 0.2, 0.0, 1.0)
		)
	estava_no_chao = no_chao


func atualizar_estado_camera(dt: float) -> void:
	velocidade_plana = Vector2(velocity.x, velocity.z).length()

	var alvo_passo: float = 0.0
	if is_on_floor():
		alvo_passo = clampf(velocidade_plana / maxf(WALK_SPEED, 0.01), 0.0, 1.0)

	var alvo_corrida: float = clampf(
		(velocidade_plana - WALK_SPEED) / maxf(RUN_SPEED - WALK_SPEED, 0.01),
		0.0,
		1.0
	)

	var peso_bob: float = peso_exp(bob_suavidade, dt)
	peso_passo = lerpf(peso_passo, alvo_passo, peso_bob)
	intensidade_corrida = lerpf(intensidade_corrida, alvo_corrida, peso_bob)
	cansaco = 1.0 - clampf(folego_atual / FOLEGO_MAX, 0.0, 1.0)

	mouse_normalizado = movimento_mouse / (maxf(dt, 0.0001) * 60.0)
	movimento_mouse = Vector2.ZERO
	giro = lerpf(
		giro,
		clampf(mouse_normalizado.length() / 30.0, 0.0, 1.0),
		peso_exp(6.0, dt)
	)

	atividade = clampf(
		0.45 * peso_passo + 0.35 * intensidade_corrida + 0.45 * giro + 0.35 * cansaco,
		0.0,
		1.0
	)
	nivel_falha = lerpf(nivel_falha, 0.0, peso_exp(6.0, dt))


func processar_efeitos_camera(dt: float) -> void:
	soma_pos = Vector3.ZERO
	soma_rot = Vector3.ZERO

	camada_passos(dt)
	camada_impactos(dt)
	camada_peso(dt)
	camada_olhar(dt)
	camada_lateral(dt)
	camada_respiracao(dt)
	camada_mao(dt)
	processar_falhas(dt)

	var peso_camera: float = peso_exp(camera_suavidade, dt)
	camera_pos_suave = camera_pos_suave.lerp(soma_pos, peso_camera)
	camera_rot_suave = camera_rot_suave.lerp(soma_rot, peso_camera)

	camera.position = camera_pos_original + camera_pos_suave + falha_pos.valor
	camera.rotation = (
		camera_rotacao_original
		+ camera_rot_suave
		+ falha_rot.valor
		+ calcular_tremor(dt)
	)
	camera.fov = fov_original + fov_corrida * intensidade_corrida + fov_falha

	instabilidade = lerpf(
		instabilidade,
		clampf(atividade * 0.8 + nivel_falha, 0.0, 1.0),
		peso_exp(8.0, dt)
	)


func camada_passos(dt: float) -> void:
	if is_on_floor() and velocidade_plana > 0.1:
		var comprimento: float = lerpf(PASSO_WALK, PASSO_RUN, intensidade_corrida)
		fase_passo += velocidade_plana * dt / comprimento * PI

	var indice: int = floori(fase_passo / PI)
	if indice != passo_anterior:
		passo_anterior = indice
		registrar_passo(indice)

	var onda_vertical: float = -cos(2.0 * fase_passo)
	var onda_lateral: float = sin(fase_passo)
	var onda_roll: float = -cos(fase_passo)

	var vertical: float = lerpf(BOB_VERTICAL_WALK, BOB_VERTICAL_RUN, intensidade_corrida)
	var lateral: float = lerpf(BOB_HORIZONTAL_WALK, BOB_HORIZONTAL_RUN, intensidade_corrida)
	var roll: float = deg_to_rad(
		lerpf(BOB_ROLL_WALK, BOB_ROLL_RUN, intensidade_corrida) * bob_inclinacao
	)
	var pitch: float = deg_to_rad(
		lerpf(BOB_PITCH_WALK, BOB_PITCH_RUN, intensidade_corrida)
	)

	soma_pos += Vector3(
		onda_lateral * lateral,
		onda_vertical * vertical,
		0.0
	) * (peso_passo * bob_intensidade)

	soma_rot += Vector3(
		onda_vertical * pitch,
		0.0,
		onda_roll * roll
	) * peso_passo


func registrar_passo(indice: int) -> void:
	if peso_passo < 0.25:
		return

	var lado: float = 1.0 if indice % 2 == 0 else -1.0
	var forca: float = lerpf(0.4, 1.0, intensidade_corrida) * peso_passo
	var ganho: float = forca * analogico_impacto_passo * analogico_intensidade

	impacto_pos.impulsionar(
		Vector3(lado * 0.003, -0.012, 0.0) * ganho,
		OMEGA_IMPACTO,
		AMORT_IMPACTO
	)
	impacto_rot.impulsionar(
		Vector3(deg_to_rad(-0.6), 0.0, deg_to_rad(-0.5) * lado) * ganho,
		OMEGA_IMPACTO,
		AMORT_IMPACTO
	)

	passo_dado.emit(forca)


func camada_impactos(dt: float) -> void:
	if impacto_pendente > 0.0:
		var ganho: float = impacto_pendente * analogico_impacto_passo * analogico_intensidade

		impacto_pos.impulsionar(Vector3(0.0, -0.05, 0.0) * ganho, OMEGA_IMPACTO, AMORT_IMPACTO)
		impacto_rot.impulsionar(
			Vector3(deg_to_rad(-2.0), 0.0, 0.0) * ganho,
			OMEGA_IMPACTO,
			AMORT_IMPACTO
		)

		if impacto_pendente > 0.6:
			disparar_falha(impacto_pendente)

		impacto_pendente = 0.0

	soma_pos += impacto_pos.atualizar(Vector3.ZERO, OMEGA_IMPACTO, AMORT_IMPACTO, dt)
	soma_rot += impacto_rot.atualizar(Vector3.ZERO, OMEGA_IMPACTO, AMORT_IMPACTO, dt)


func camada_peso(dt: float) -> void:
	var omega: float = movimento_inercia * FATOR_MOLA
	var fracao: Vector3 = (impulso_movimento / maxf(RUN_SPEED, 0.01)).limit_length(1.5)
	impulso_movimento = Vector3.ZERO

	peso_pos.impulsionar(
		Vector3(-fracao.x * movimento_lateral, 0.0, -fracao.z * movimento_avanco),
		omega,
		AMORT_PESO
	)
	peso_rot.impulsionar(
		Vector3(-fracao.z, 0.0, -fracao.x) * deg_to_rad(movimento_inclinacao),
		omega,
		AMORT_PESO
	)

	soma_pos += peso_pos.atualizar(Vector3.ZERO, omega, AMORT_PESO, dt)
	soma_rot += peso_rot.atualizar(Vector3.ZERO, omega, AMORT_PESO, dt)


func camada_olhar(dt: float) -> void:
	var limite: float = maxf(olhar_limite, 0.0)
	var omega: float = olhar_atraso * FATOR_MOLA

	var alvo_pos := Vector3(
		clampf(-mouse_normalizado.x * olhar_deslocamento, -limite, limite),
		clampf(mouse_normalizado.y * olhar_deslocamento, -limite, limite),
		clampf(absf(mouse_normalizado.x) * olhar_deslocamento * 0.2, 0.0, limite)
	)

	var alvo_rot := Vector3(
		clampf(mouse_normalizado.y * olhar_rotacao, -limite, limite),
		clampf(mouse_normalizado.x * olhar_rotacao, -limite, limite),
		clampf(-mouse_normalizado.x * olhar_rotacao * 0.6, -limite, limite)
	)

	soma_pos += olhar_pos.atualizar(alvo_pos, omega, AMORT_OLHAR, dt)
	soma_rot += olhar_rot.atualizar(alvo_rot, omega, AMORT_OLHAR, dt)


func camada_lateral(dt: float) -> void:
	var velocidade_local: Vector3 = (
		global_transform.basis.inverse() * Vector3(velocity.x, 0.0, velocity.z)
	)
	var alvo: float = (
		-clampf(velocidade_local.x / maxf(RUN_SPEED, 0.01), -1.0, 1.0)
		* deg_to_rad(absf(camera_inclinacao))
	)

	inclinacao_lateral = lerpf(inclinacao_lateral, alvo, peso_exp(movimento_inercia, dt))
	soma_rot.z += inclinacao_lateral


func camada_respiracao(dt: float) -> void:
	var frequencia: float = lerpf(0.22, 0.85, cansaco)
	fase_respiracao = fmod(fase_respiracao + dt * frequencia * TAU, TAU)

	var amplitude: float = (
		lerpf(1.0, 3.0, cansaco) * analogico_respiracao * analogico_intensidade
	)

	soma_pos.y += sin(fase_respiracao) * 0.0035 * amplitude
	soma_rot.x += sin(fase_respiracao - 0.4) * deg_to_rad(0.12) * amplitude


func camada_mao(dt: float) -> void:
	var agitacao: float = (
		1.0
		+ 0.8 * peso_passo
		+ 1.2 * intensidade_corrida
		+ 0.8 * cansaco
		+ 0.6 * giro
	)
	var ritmo: float = 1.0 + 0.7 * intensidade_corrida + 0.4 * cansaco

	tempo_mao += dt * analogico_mao_frequencia * ritmo

	var graus: float = deg_to_rad(analogico_mao_graus) * agitacao * analogico_intensidade
	soma_rot += Vector3(
		ruido_suave(tempo_mao, 0),
		ruido_suave(tempo_mao, 1),
		ruido_suave(tempo_mao, 2)
	) * graus

	soma_pos += Vector3(
		ruido_suave(tempo_mao, 3),
		ruido_suave(tempo_mao, 4),
		0.0
	) * (camera_tremor * (0.5 + 0.5 * atividade))


func calcular_tremor(dt: float) -> Vector3:
	tempo_tremor += dt * TREMOR_FREQUENCIA

	var forca: float = (
		deg_to_rad(analogico_tremor_graus)
		* (0.35 + 0.65 * atividade)
		* analogico_intensidade
	)

	return Vector3(
		ruido_suave(tempo_tremor, 5),
		ruido_suave(tempo_tremor, 6),
		ruido_suave(tempo_tremor, 7)
	) * forca


func processar_falhas(dt: float) -> void:
	var taxa: float = analogico_falha_taxa * (0.25 + 1.75 * atividade)

	if randf() < peso_exp(taxa, dt):
		var sorteio: float = lerpf(0.25, 1.0, pow(randf(), 1.5))
		disparar_falha(sorteio * (0.5 + 0.5 * atividade))

	falha_pos.atualizar(Vector3.ZERO, OMEGA_FALHA, AMORT_FALHA, dt)
	falha_rot.atualizar(Vector3.ZERO, OMEGA_FALHA, AMORT_FALHA, dt)
	fov_falha = lerpf(fov_falha, 0.0, peso_exp(14.0, dt))


func disparar_falha(forca: float) -> void:
	if analogico_intensidade <= 0.0:
		return

	var ganho: float = forca * analogico_falha_forca * analogico_intensidade

	var deslocamento := Vector3(
		randf_range(-1.0, 1.0) * 0.010,
		randf_range(-1.0, 1.0) * 0.006,
		0.0
	)
	var giro_falha := Vector3(
		randf_range(-1.0, 1.0) * deg_to_rad(0.5),
		randf_range(-1.0, 1.0) * deg_to_rad(1.1),
		randf_range(-1.0, 1.0) * deg_to_rad(1.6)
	)

	falha_pos.impulsionar(deslocamento * ganho, OMEGA_FALHA, AMORT_FALHA)
	falha_rot.impulsionar(giro_falha * ganho, OMEGA_FALHA, AMORT_FALHA)

	fov_falha += randf_range(-1.0, 1.0) * 1.2 * ganho
	nivel_falha = maxf(nivel_falha, forca)

	falha_analogica.emit(forca)


func ruido_suave(tempo: float, canal: int) -> float:
	return ruido.get_noise_2d(tempo, canal * 37.0)


func peso_exp(taxa: float, dt: float) -> float:
	return 1.0 - exp(-maxf(taxa, 0.0) * dt)


func _on_noiser_crt_finished() -> void:
	if is_instance_valid(som):
		som.play()
