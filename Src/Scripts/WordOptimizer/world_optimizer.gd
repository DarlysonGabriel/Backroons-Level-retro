extends Node

@export var player: Node3D
@export var objects_root: Node3D

@export_range(1.0, 500.0)
var load_distance: float = 40.0

@export_range(1.0, 1000.0)
var unload_distance: float = 60.0

@export_range(0.05, 5.0)
var update_interval: float = 0.25

@export_range(0.5, 10.0)
var rescan_interval: float = 2.0

@export_range(32, 4096, 32)
var checks_per_update: int = 512

@export_range(1, 64)
var max_pending_loads: int = 16

@export_range(1, 16)
var instances_per_frame: int = 2

@export_range(0.25, 5.0)
var save_interval: float = 1.0

const SAVE_PATH: String = "user://optimized_objects.json"
const GROUP_NAME: StringName = &"optimized"
const META_ID: StringName = &"streaming_id"
const MIN_UPDATE_INTERVAL: float = 0.05


class Registro:
	var id: String
	var cena: String
	var nome: String
	var pai: NodePath
	var transform: Transform3D
	var indice: int = -1
	var pendente: bool = false

	func _init(
		p_id: String,
		p_cena: String,
		p_nome: String,
		p_pai: NodePath,
		p_transform: Transform3D
	) -> void:
		id = p_id
		cena = p_cena
		nome = p_nome
		pai = p_pai
		transform = p_transform

	func para_dicionario() -> Dictionary:
		return {
			"scene": cena,
			"name": nome,
			"parent": str(pai),
			"transform": {
				"origin": vetor_para_array(transform.origin),
				"x": vetor_para_array(transform.basis.x),
				"y": vetor_para_array(transform.basis.y),
				"z": vetor_para_array(transform.basis.z)
			}
		}

	static func vetor_para_array(v: Vector3) -> Array:
		return [v.x, v.y, v.z]


var update_timer: float = 0.0
var rescan_timer: float = 0.0
var save_timer: float = 0.0

var active_objects: Array[Node3D] = []
var active_cursor: int = 0

var unloaded: Array[Registro] = []
var unloaded_cursor: int = 0
var record_by_id: Dictionary = {}

var pending_loads: Array[Registro] = []
var scenes_loading: Dictionary = {}
var scene_cache: Dictionary = {}
var scene_refs: Dictionary = {}
var failed_scenes: Dictionary = {}

var registry_dirty: bool = false
var save_task: int = -1


func _ready() -> void:
	if player == null or objects_root == null:
		push_error("Configure player e objects_root.")
		set_process(false)
		return

	if unload_distance <= load_distance:
		push_error("unload_distance deve ser maior que load_distance.")
		set_process(false)
		return

	escrever_registro({})
	atualizar_lista_objetos()


func _process(delta: float) -> void:
	atualizar_salvamento(delta)

	if not is_instance_valid(player):
		return

	processar_cargas_pendentes()

	rescan_timer += delta

	if rescan_timer >= rescan_interval:
		rescan_timer = fmod(rescan_timer, rescan_interval)
		atualizar_lista_objetos()

	update_timer += delta
	var intervalo: float = maxf(update_interval, MIN_UPDATE_INTERVAL)

	if update_timer < intervalo:
		return

	update_timer = fmod(update_timer, intervalo)

	var origem: Vector3 = player.global_position
	processar_objetos_ativos(origem)
	processar_objetos_salvos(origem)


func _exit_tree() -> void:
	if save_task != -1:
		WorkerThreadPool.wait_for_task_completion(save_task)
		save_task = -1

	if registry_dirty:
		escrever_registro(record_by_id)
		registry_dirty = false


func atualizar_lista_objetos() -> void:
	for node: Node in get_tree().get_nodes_in_group(GROUP_NAME):
		if not node.has_meta(META_ID):
			registrar_objeto(node)


func registrar_objeto(node: Node) -> void:
	var obj := node as Node3D

	if obj == null or obj == player or obj.is_queued_for_deletion():
		return

	# Só é possível recriar objetos que vêm de uma cena própria.
	if obj.scene_file_path.is_empty() or not objects_root.is_ancestor_of(obj):
		return

	var id: String = obter_id_objeto(obj)

	if record_by_id.has(id):
		obj.queue_free()
		return

	obj.set_meta(META_ID, id)
	active_objects.append(obj)


func processar_objetos_ativos(origem: Vector3) -> void:
	var limite_sq: float = unload_distance * unload_distance
	var restantes: int = mini(checks_per_update, active_objects.size())
	var alterou: bool = false

	while restantes > 0 and not active_objects.is_empty():
		restantes -= 1

		if active_cursor >= active_objects.size():
			active_cursor = 0

		var indice: int = active_cursor
		var obj: Node3D = active_objects[indice]

		if not is_instance_valid(obj) or obj.is_queued_for_deletion():
			remover_objeto_ativo(indice)
			continue

		var longe: bool = (
			obj.is_inside_tree()
			and origem.distance_squared_to(obj.global_position) > limite_sq
		)

		if not longe:
			active_cursor = (indice + 1) % active_objects.size()
			continue

		var id: String = obter_id_objeto(obj)

		if not record_by_id.has(id):
			registrar_descarregado(Registro.new(
				id,
				obj.scene_file_path,
				String(obj.name),
				objects_root.get_path_to(obj.get_parent()),
				obj.global_transform
			))
			alterou = true

		remover_objeto_ativo(indice)
		obj.queue_free()

	if alterou:
		registry_dirty = true


func remover_objeto_ativo(indice: int) -> void:
	var ultimo: int = active_objects.size() - 1

	if indice != ultimo:
		active_objects[indice] = active_objects[ultimo]

	active_objects.pop_back()

	if active_cursor >= active_objects.size():
		active_cursor = 0


func processar_objetos_salvos(origem: Vector3) -> void:
	var limite_sq: float = load_distance * load_distance
	var restantes: int = mini(checks_per_update, unloaded.size())

	while restantes > 0 and pending_loads.size() < max_pending_loads:
		restantes -= 1

		if unloaded_cursor >= unloaded.size():
			unloaded_cursor = 0

		var registro: Registro = unloaded[unloaded_cursor]
		unloaded_cursor = (unloaded_cursor + 1) % unloaded.size()

		if registro.pendente:
			continue

		if origem.distance_squared_to(registro.transform.origin) > limite_sq:
			continue

		if not solicitar_cena(registro.cena):
			continue

		registro.pendente = true
		pending_loads.append(registro)


func processar_cargas_pendentes() -> void:
	var instanciados: int = 0
	var i: int = pending_loads.size() - 1

	while i >= 0 and instanciados < instances_per_frame:
		var registro: Registro = pending_loads[i]
		var cena: PackedScene = obter_cena(registro.cena)

		if cena != null:
			pending_loads.remove_at(i)
			registro.pendente = false

			if instanciar_registro(registro, cena):
				instanciados += 1
		elif failed_scenes.has(registro.cena):
			pending_loads.remove_at(i)
			registro.pendente = false

		i -= 1


func solicitar_cena(caminho: String) -> bool:
	if failed_scenes.has(caminho):
		return false

	if scene_cache.has(caminho) or scenes_loading.has(caminho):
		return true

	if not ResourceLoader.exists(caminho, "PackedScene"):
		marcar_cena_com_falha(caminho, "Cena não encontrada: ")
		return false

	var erro: Error = ResourceLoader.load_threaded_request(
		caminho,
		"PackedScene",
		false
	)

	if erro != OK:
		marcar_cena_com_falha(caminho, "Não foi possível solicitar: ")
		return false

	scenes_loading[caminho] = true
	return true


func obter_cena(caminho: String) -> PackedScene:
	if failed_scenes.has(caminho):
		return null

	if scene_cache.has(caminho):
		return scene_cache[caminho] as PackedScene

	if not scenes_loading.has(caminho):
		return null

	var status := ResourceLoader.load_threaded_get_status(caminho)

	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return null

	scenes_loading.erase(caminho)

	var cena: PackedScene = null

	if status == ResourceLoader.THREAD_LOAD_LOADED:
		cena = ResourceLoader.load_threaded_get(caminho) as PackedScene

	if cena == null:
		marcar_cena_com_falha(caminho, "Falha ao carregar: ")
		return null

	scene_cache[caminho] = cena
	return cena


func marcar_cena_com_falha(caminho: String, motivo: String) -> void:
	failed_scenes[caminho] = true
	push_warning(motivo + caminho)


func instanciar_registro(registro: Registro, cena: PackedScene) -> bool:
	# O jogador pode ter se afastado durante o carregamento.
	var distancia_sq: float = player.global_position.distance_squared_to(
		registro.transform.origin
	)

	if distancia_sq > load_distance * load_distance:
		return false

	var instancia: Node = cena.instantiate()
	var obj := instancia as Node3D

	if obj == null:
		if instancia != null:
			instancia.free()

		marcar_cena_com_falha(registro.cena, "A cena não é um Node3D: ")
		return false

	var pai: Node = objects_root.get_node_or_null(registro.pai)

	if pai == null:
		pai = objects_root

	obj.name = registro.nome
	obj.set_meta(META_ID, registro.id)

	if not obj.is_in_group(GROUP_NAME):
		obj.add_to_group(GROUP_NAME)

	pai.add_child(obj)
	obj.global_transform = registro.transform

	active_objects.append(obj)
	remover_registro(registro)
	registry_dirty = true

	return true


func obter_id_objeto(obj: Node3D) -> String:
	if obj.has_meta(META_ID):
		return str(obj.get_meta(META_ID))

	return str(objects_root.get_path_to(obj))


func registrar_descarregado(registro: Registro) -> void:
	registro.indice = unloaded.size()
	unloaded.append(registro)
	record_by_id[registro.id] = registro
	scene_refs[registro.cena] = int(scene_refs.get(registro.cena, 0)) + 1


func remover_registro(registro: Registro) -> void:
	var indice: int = registro.indice
	var ultimo: Registro = unloaded[unloaded.size() - 1]

	unloaded[indice] = ultimo
	ultimo.indice = indice
	unloaded.pop_back()

	registro.indice = -1
	record_by_id.erase(registro.id)

	if unloaded_cursor >= unloaded.size():
		unloaded_cursor = 0

	var referencias: int = int(scene_refs.get(registro.cena, 1)) - 1

	if referencias > 0:
		scene_refs[registro.cena] = referencias
	else:
		scene_refs.erase(registro.cena)
		scene_cache.erase(registro.cena)


func atualizar_salvamento(delta: float) -> void:
	if not registry_dirty:
		return

	save_timer += delta

	if save_timer < save_interval:
		return

	if save_task != -1:
		if not WorkerThreadPool.is_task_completed(save_task):
			return

		WorkerThreadPool.wait_for_task_completion(save_task)
		save_task = -1

	# A thread só lê campos que não mudam depois que o registro é criado.
	var copia: Dictionary = record_by_id.duplicate()
	save_task = WorkerThreadPool.add_task(escrever_registro.bind(copia))

	registry_dirty = false
	save_timer = 0.0


func escrever_registro(registros: Dictionary) -> void:
	var dados: Dictionary = {}

	for id: String in registros:
		dados[id] = (registros[id] as Registro).para_dicionario()

	var arquivo := FileAccess.open(SAVE_PATH, FileAccess.WRITE)

	if arquivo == null:
		push_error("Não foi possível salvar o registro JSON.")
		return

	arquivo.store_string(JSON.stringify(dados, "\t"))
	arquivo.close()
