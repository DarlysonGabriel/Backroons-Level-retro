# Sistema de Diálogos — BLR

Este documento explica como adicionar novos diálogos ao projeto, configurar suas falas, associar áudios e iniciar conversas através de outros objetos ou eventos do jogo.

## 1. Adicionando um diálogo à cena

Para criar um novo diálogo:

1. Abra a cena do nível desejado.
2. Adicione um nó `Node3D`.
3. Renomeie o nó para `Dialog`.
4. Anexe o script responsável pelo controle do diálogo.

Exemplo de estrutura:

```text
Level (Node3D)
├── Player
│   └── Pivohorizontal
│       └── Camera3D
│           └── UI
│               └── DialogScreen
│
└── Dialog (Node3D)
```

O nó `Dialog` armazena as informações da conversa e controla sua execução. A interface `DialogScreen`, localizada dentro do Player, é responsável por exibir as falas.

## 2. Conectando o diálogo ao Player

No script do nó `Dialog`, configure a referência ao Player:

```gdscript
@export_category("Interface")
@export var player: NodePath

var _dialog_screen: DIalogScreen
```

Depois, utilize a função de conexão:

```gdscript
func _ready() -> void:
	_connect_dialog()


func _connect_dialog() -> void:
	var player_node = get_node_or_null(player)

	if player_node == null:
		push_error("Player não encontrado.")
		return

	_dialog_screen = player_node.get_node_or_null(
        "Pivohorizontal/Camera3D/UI/DialogScreen"
	) as DIalogScreen

	if _dialog_screen == null:
		push_error("DialogScreen não encontrado.")
		return

	_dialog_screen.dialog_voices = dialog_voices
```

No Inspector, selecione o nó `Dialog` e arraste o Player para a propriedade `Player`.

O caminho utilizado deve corresponder à estrutura real dos nós do seu Player.

## 3. Adicionando as falas

Os diálogos são armazenados em um `Dictionary`, onde cada entrada representa uma parte da conversa.

Utilize a seguinte estrutura:

```gdscript
var _dialog_data: Dictionary = {
	0: {
		"title": "ASINC",
		"dialog": "Unidade 04, responda."
	},

	1: {
		"title": "Funcionário",
		"dialog": "Estou ouvindo. Qual é a situação?"
	},

	2: {
		"title": "ASINC",
		"dialog": "Detectamos uma anomalia no setor. Precisamos que você investigue."
	}
}
```

Cada entrada possui duas propriedades principais:

| Propriedade | Função |
|---|---|
| `title` | Nome de quem está falando. |
| `dialog` | Texto apresentado na interface. |

### Regras para adicionar falas

- Comece pelo índice `0`.
- Cada nova fala deve receber o próximo número.
- Não pule índices.
- A ordem numérica determina a ordem de reprodução.
- Cada fala pode pertencer a um personagem diferente.

Exemplo de sequência:

```text
0 → ASINC
1 → Funcionário
2 → ASINC
3 → Funcionário
4 → ASINC
```

Para adicionar mais falas, basta continuar a numeração.

## 4. Adicionando os áudios

Cada parte do diálogo pode possuir um áudio próprio.

Os arquivos de áudio podem ser configurados de duas maneiras.

### Método 1 — Pelo Inspector

No script do nó `Dialog`, adicione:

```gdscript
@export_category("Áudios")
@export var dialog_voices: Array[AudioStream] = []
```

Depois:

1. Selecione o nó `Dialog`.
2. Localize a propriedade `Dialog Voices` no Inspector.
3. Aumente o tamanho do Array.
4. Adicione um arquivo de áudio para cada fala.
5. Respeite a ordem dos índices do Dictionary.

Exemplo:

| Índice | Fala | Arquivo |
|---|---|---|
| 0 | ASINC | `asinc_01.ogg` |
| 1 | Funcionário | `employee_01.ogg` |
| 2 | ASINC | `asinc_02.ogg` |

O áudio de índice `0` será reproduzido na fala `0`, e assim sucessivamente.

### Método 2 — Diretamente no Dictionary

Também é possível definir o áudio junto com os dados da fala:

```gdscript
var _dialog_data: Dictionary = {
	0: {
		"title": "ASINC",
		"dialog": "Unidade 04, responda.",
		"voice": preload("res://ASSETS/AUDIO/VO/asinc_01.ogg")
	},

	1: {
		"title": "Funcionário",
		"dialog": "Estou ouvindo.",
		"voice": preload("res://ASSETS/AUDIO/VO/employee_01.ogg")
	}
}
```

Nesse método, cada fala recebe seu próprio arquivo de áudio através da propriedade `voice`.

**Prioridade dos áudios:**

1. Áudio definido na propriedade `voice` do Dictionary.
2. Áudio correspondente no Array `dialog_voices` do Inspector.
3. Caso nenhum esteja definido, a fala será reproduzida sem áudio.

## 5. Organização dos arquivos de áudio

Recomenda-se armazenar as gravações em uma pasta específica:

```text
ASSETS/
└── AUDIO/
	└── VO/
		├── asinc_01.ogg
		├── asinc_02.ogg
		├── employee_01.ogg
		└── employee_02.ogg
```

Sugestão de nomenclatura:

- Utilize o nome do personagem.
- Adicione um número sequencial para identificar a gravação.
- Utilize `.ogg` ou outro formato de áudio suportado pelo Godot.

Exemplos:

```text
asinc_01.ogg
asinc_02.ogg
employee_01.ogg
employee_02.ogg
```

Cada arquivo deve conter a gravação correspondente à fala cadastrada.

## 6. Iniciando um diálogo

Para iniciar uma conversa, basta chamar a função `start_dialog()` do nó `Dialog`.

```gdscript
$Dialog.start_dialog()
```

Essa chamada pode ser feita em qualquer script que tenha acesso ao nó `Dialog`.

### Exemplos de utilização

**Ao iniciar o nível:**

```gdscript
func _ready() -> void:
	$Dialog.start_dialog()
```

**Ao interagir com um objeto:**

```gdscript
func interact() -> void:
	$Dialog.start_dialog()
```

**Ao entrar em uma área:**

```gdscript
func _on_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D:
		$Dialog.start_dialog()
```

A forma de ativação depende do evento desejado para a história.

## 7. Função responsável por iniciar a conversa

No script do nó `Dialog`, a função `start_dialog()` envia os dados para a interface:

```gdscript
func start_dialog() -> void:
	if _dialog_screen == null:
		push_error("A interface de diálogo não está conectada.")
		return

	_dialog_screen.data = _dialog_data
	_dialog_screen.start_dialog()
```

Para utilizar outra conversa no mesmo nó, basta atualizar `_dialog_data` antes de chamar `start_dialog()`.

## 8. Exemplo completo de um diálogo

```gdscript
extends Node3D

@export_category("Interface")
@export var player: NodePath

@export_category("Áudios")
@export var dialog_voices: Array[AudioStream] = []

var _dialog_screen: DIalogScreen

var _dialog_data: Dictionary = {
	0: {
		"title": "ASINC",
		"dialog": "Unidade 04, está me ouvindo?"
	},

	1: {
		"title": "Funcionário",
		"dialog": "Sim, estou ouvindo."
	},

	2: {
		"title": "ASINC",
		"dialog": "Precisamos que você investigue uma ocorrência no setor."
	}
}


func _ready() -> void:
	_connect_dialog()


func _connect_dialog() -> void:
	var player_node = get_node_or_null(player)

	if player_node == null:
		push_error("Player não encontrado.")
		return

	_dialog_screen = player_node.get_node_or_null(
        "Pivohorizontal/Camera3D/UI/DialogScreen"
	) as DIalogScreen

	if _dialog_screen == null:
		push_error("DialogScreen não encontrado.")
		return

	_dialog_screen.dialog_voices = dialog_voices


func start_dialog() -> void:
	if _dialog_screen == null:
		push_error("A interface de diálogo não está conectada.")
		return

	_dialog_screen.data = _dialog_data
	_dialog_screen.start_dialog()
```

**Importante:** os áudios são associados pelo Inspector, seguindo a ordem das falas deste exemplo.

---

## Resumo

Para adicionar uma nova conversa ao BLR:

1. Crie um `Node3D` chamado `Dialog`.
2. Anexe o script de controle.
3. Configure a referência ao Player no Inspector.
4. Adicione as falas no Dictionary.
5. Adicione os áudios correspondentes no Inspector ou diretamente no Dictionary.
6. Chame `start_dialog()` quando quiser iniciar a conversa.

O sistema permite manter vários nós `Dialog` pelo cenário, cada um com sua própria conversa, reutilizando a mesma interface localizada no Player.
