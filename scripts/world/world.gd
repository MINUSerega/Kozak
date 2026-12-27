@tool
extends Node2D
class_name WorldManager

## Сигнал зміни поточного чанку та біому (для UI, музики та освітлення)
signal chunk_and_biome_changed(chunk_index: int, biome_index: int)
## Сигнал входу гравця в новий регіон безшовного світу (для ААА-банера локації)
signal region_changed(region_id: String, title_key: String, subtitle_key: String, danger_tier: int)

@export_category("Автоматичне налаштування Сцени")
## Натисни цю галочку в Інспекторі один раз, щоб скрипт автоматично створив усі 11 шарів Parallax2D
@export var build_parallax_layers: bool = false:
	set(value):
		if value and Engine.is_editor_hint():
			_create_11_layers_in_editor()
		build_parallax_layers = false

@export_category("Параметри Чанків та Біомів")
## Права межа камери (0 = без обмеження праворуч; > 0 = точна права межа камери в пікселях)
@export var world_right_limit: int = 12000
## Ширина одного віртуального монітора (чанку) у пікселях
@export var chunk_width: float = 4000.0
## Кількість моніторів (чанків) в одному біомі (10 моніторів = 40 000 пікселів)
@export var chunks_per_biome: int = 10
## Радіус активних чанків навколо камери (1 = поточний + 1 зліва + 1 справа, тобто 3 монітори)
@export var active_chunk_radius: int = 1

@export_category("Авто-рух Хмар (Вітер)")
## Швидкість постійного руху нижніх хмар (пікселів за секунду)
@export var wind_speed_clouds_near: float = -15.0
## Швидкість постійного руху далеких хмар
@export var wind_speed_clouds_far: float = -6.0

@export_category("Безпечна зона (Стартові NPC та Ресурси)")
## Якщо в world.tscn ще не розставлено NPC вручну — автоматично створить стартових мешканців села
@export var spawn_default_village_npcs: bool = true
## Якщо в world.tscn ще не розставлено вузли збору ресурсів — створить тестові дерево, руду й траву
@export var spawn_default_resource_nodes: bool = true
## Тимчасовий полігон ворогів праворуч (соціальна пара, агресивний орк, пачка Лідер+Охорона та Чанк 2 для тесту пам'яті)
@export var spawn_test_combat_mobs: bool = true

# Посилання на гравця
@onready var player: CharacterBody2D = get_node_or_null("Player") as CharacterBody2D

# Конфігурація всіх 11 шарів світу: назва вузла, множник швидкості паралаксу, Z-Index
const LAYER_CONFIGS: Array[Dictionary] = [
	{"name": "Layer03_ForegroundGrass", "scale": 1.15, "z": 10},
	{"name": "Layer01_Ground",          "scale": 1.00, "z": -5},
	{"name": "Layer02_BuildingsProps",  "scale": 1.00, "z": -10},
	{"name": "Layer04_TreesBG",         "scale": 0.80, "z": -20},
	{"name": "Layer05_FieldsNear",      "scale": 0.60, "z": -30},
	{"name": "Layer06_FieldsMid",       "scale": 0.40, "z": -40},
	{"name": "Layer07_FieldsFar",       "scale": 0.25, "z": -50},
	{"name": "Layer08_MountainsNear",   "scale": 0.15, "z": -60},
	{"name": "Layer09_MountainsFar",    "scale": 0.08, "z": -70},
	{"name": "Layer10_CloudsNear",      "scale": 0.04, "z": -80},
	{"name": "Layer11_CloudsFarSky",    "scale": 0.01, "z": -90}
]

# Внутрішній реєстр об'єктів по шарах і чанках для миттєвого увімкнення/вимкнення під час гри:
# Структура: { layer_name (String): { chunk_idx (int): Array[CanvasItem] } }
var _ChunkRegistry: Dictionary = {}
# Збережений стан поточного чанку для кожного шару: { layer_name (String): int }
var _ActiveLayerChunks: Dictionary = {}

# Конфігурація регіонів безшовного світу зліва направо (розширюється разом із новими біомами)
const WORLD_REGIONS: Array[Dictionary] = [
	{"id": "region_village",    "min_x": -999999.0, "max_x": 2650.0,   "title_key": "REGION_VILLAGE_TITLE",    "sub_key": "REGION_VILLAGE_SUB",    "tier": 0},
	{"id": "region_outskirts",  "min_x": 2650.0,    "max_x": 5800.0,   "title_key": "REGION_OUTSKIRTS_TITLE",  "sub_key": "REGION_OUTSKIRTS_SUB",  "tier": 1},
	{"id": "region_deep_woods", "min_x": 5800.0,    "max_x": 7900.0,   "title_key": "REGION_DEEP_WOODS_TITLE", "sub_key": "REGION_DEEP_WOODS_SUB", "tier": 2},
	{"id": "region_boss_lair",  "min_x": 7900.0,    "max_x": 999999.0, "title_key": "REGION_BOSS_LAIR_TITLE",  "sub_key": "REGION_BOSS_LAIR_SUB",  "tier": 3}
]
const REGION_HYSTERESIS_PX: float = 90.0

var _current_world_chunk: int = -999999
var _current_biome_index: int = -999999
var _current_region_id: String = ""

func _ready() -> void:
	# У режимі редактора не ховаємо жодних об'єктів, щоб розробник міг вільно будувати сцену
	if Engine.is_editor_hint():
		return
		
	if player == null:
		var found_player: Node = get_tree().get_first_node_in_group("Player")
		if found_player is CharacterBody2D:
			player = found_player as CharacterBody2D
			
	_apply_wind_to_clouds()
	_index_all_layer_objects()
	_spawn_default_safe_zone_npcs()
	_spawn_default_resource_nodes()
	_spawn_test_combat_mobs()
	_spawn_test_raid_boss()
	_spawn_village_fireflies()
	# Завантажуємо збереження СИНХРОННО до першого кадру рендеру, щоб уникнути миготіння стартового села
	_apply_pending_save_load()
	_update_streaming(true)
	_update_player_region(true)
	if player is Player:
		var p_node: Player = player as Player
		if p_node.camera != null:
			# 0 у world_right_limit означає «без обмеження праворуч»; інакше застосовуємо точну межу світу
			p_node.camera.limit_right = world_right_limit if world_right_limit > 0 else 10000000
		p_node.snap_camera_immediately()
		var ui_node: Node = get_tree().get_first_node_in_group("GameUI")
		if ui_node != null and ui_node.has_method("bind_player"):
			ui_node.call("bind_player", p_node)
	var am: AudioManager = AudioManager.get_instance()
	if am != null:
		am.enter_world_music()

## Створює базових NPC у безпечній зоні зліва, якщо розробник ще не додав власних NPC у world.tscn
func _spawn_default_safe_zone_npcs() -> void:
	if not spawn_default_village_npcs:
		return
	if not get_tree().get_nodes_in_group("NPC").is_empty():
		return

	var starter_npcs: Array[Dictionary] = [
		{"id": "npc_0003", "x": 760.0, "home_offset": -140.0},  # Коваль Богдан
		{"id": "npc_0001", "x": 1080.0, "home_offset": -150.0}, # Торговець Остап
		{"id": "npc_0002", "x": 1820.0, "home_offset": 0.0}     # Вартовий Тарас (нічний патруль)
	]

	for entry: Dictionary in starter_npcs:
		var npc: NpcBase = NpcBase.new()
		npc.name = "NPC_" + str(entry["id"])
		npc.npc_id = str(entry["id"])
		npc.home_offset_x = float(entry["home_offset"])
		npc.global_position = Vector2(float(entry["x"]), 0.0)
		npc.z_index = 2
		add_child(npc)

## Створює стартові точки збору ресурсів (дерево, залізна жила, трава), якщо вони ще не розставлені вручну
func _spawn_default_resource_nodes() -> void:
	if not spawn_default_resource_nodes:
		return
	if not get_tree().get_nodes_in_group("ResourceNode").is_empty():
		return

	var starter_nodes: Array[Dictionary] = [
		{"type": ResourceNode.ResourceType.TREE, "x": 2040.0},
		{"type": ResourceNode.ResourceType.ORE,  "x": 2260.0},
		{"type": ResourceNode.ResourceType.HERB, "x": 2440.0}
	]

	for idx: int in range(starter_nodes.size()):
		var cfg: Dictionary = starter_nodes[idx]
		var res_node: ResourceNode = ResourceNode.new()
		res_node.name = "ResourceNode_" + str(idx + 1)
		res_node.resource_type = cfg["type"] as ResourceNode.ResourceType
		res_node.global_position = Vector2(float(cfg["x"]), 0.0)
		res_node.z_index = 1
		add_child(res_node)

## Створює тестових ворогів праворуч по карті для перевірки всіх L2-механік і «живої пам'яті» чанків
func _spawn_test_combat_mobs() -> void:
	if not spawn_test_combat_mobs:
		return
	if get_tree().get_nodes_in_group("Enemy").size() >= 4:
		return
	if not ResourceLoader.exists("res://scenes/entities/enemy.tscn"):
		return
	var enemy_packed: PackedScene = load("res://scenes/entities/enemy.tscn") as PackedScene
	if enemy_packed == null:
		return

	var test_spawns: Array[Dictionary] = [
		# Чанк 1: соціальна пара нейтральних ґремлінів (відстань 170 px < social_radius 240 px)
		{"name": "TestGremlin_Social_A", "id": "enm_0001", "x": 3250.0, "minions": 0},
		{"name": "TestGremlin_Social_B", "id": "enm_0001", "x": 3420.0, "minions": 0},
		# Чанк 1: одиночний агресивний Лісовий Орк (без охорони)
		{"name": "TestOrc_SoloAggro", "id": "enm_0002", "x": 4150.0, "minions": 0},
		# Чанк 1: пачка «Лідер + 2 Охоронці» (коронований Орк ♛ + 2 ґремліни)
		{"name": "TestOrc_PackLeader", "id": "enm_0002", "x": 5050.0, "minions": 2},
		# Чанк 2 (x >= 6000): зона гібернації для тесту «живої пам'яті» при поверненні з села (Чанк 0)
		{"name": "TestChunk2_Orc", "id": "enm_0002", "x": 6900.0, "minions": 0},
		{"name": "TestChunk2_Gremlin_A", "id": "enm_0001", "x": 7380.0, "minions": 0},
		{"name": "TestChunk2_Gremlin_B", "id": "enm_0001", "x": 7550.0, "minions": 0}
	]

	for entry: Dictionary in test_spawns:
		var mob: Enemy = enemy_packed.instantiate() as Enemy
		if mob == null:
			continue
		mob.name = str(entry["name"])
		mob.monster_id = str(entry["id"])
		mob.pack_minion_count_override = int(entry["minions"])
		mob.global_position = Vector2(float(entry["x"]), 0.0)
		mob.scale = Vector2(5.0, 5.0)
		add_child(mob)

## Спавнить першого Рейд-Боса (boss_0001) далі праворуч по мапі (x = 9200) для тесту бою з РБ
func _spawn_test_raid_boss() -> void:
	if not spawn_test_combat_mobs:
		return
	for node: Node in get_tree().get_nodes_in_group("Enemy"):
		if node is Enemy and (node as Enemy).monster_id == "boss_0001":
			return
	if not ResourceLoader.exists("res://scenes/entities/enemy.tscn"):
		return
	var enemy_packed: PackedScene = load("res://scenes/entities/enemy.tscn") as PackedScene
	if enemy_packed == null:
		return
	var boss: Enemy = enemy_packed.instantiate() as Enemy
	if boss == null:
		return
	boss.name = "RaidBoss_SpiderOverlord"
	boss.monster_id = "boss_0001"
	boss.global_position = Vector2(8400.0, 0.0)
	boss.scale = Vector2.ONE
	add_child(boss)

## Додає атмосферних нічних світлячків у безпечній зоні стартового хутора (автоматично активуються вночі)
func _spawn_village_fireflies() -> void:
	if get_node_or_null("VillageFireflies") != null:
		return
	var fireflies: VillageFireflies = VillageFireflies.new()
	fireflies.name = "VillageFireflies"
	fireflies.global_position = Vector2(1200.0, 0.0)
	fireflies.zone_width = 1900.0
	fireflies.zone_height = 210.0
	add_child(fireflies)

## Застосовує очікуване збереження та підключає MMO-автозбереження для активного світу (синхронно до першого кадру)
func _apply_pending_save_load() -> void:
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr == null:
		return
	if save_mgr.pending_load_slot > 0:
		save_mgr.consume_pending_load()
	if player is Player:
		save_mgr.bind_active_world(player as Player, self)

func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or player == null:
		return
	_update_streaming(false)
	_update_player_region(false)

## Відстежує поточний регіон світу по координаті X гравця з гістерезисом на межі зон
func _update_player_region(silent: bool) -> void:
	if player == null or not is_instance_valid(player):
		return
	var px: float = player.global_position.x
	var matched: Dictionary = {}
	for reg: Dictionary in WORLD_REGIONS:
		var lo: float = float(reg["min_x"])
		var hi: float = float(reg["max_x"])
		if px >= lo and px < hi:
			matched = reg
			break
	if matched.is_empty():
		return

	var new_id: String = str(matched["id"])
	if new_id == _current_region_id:
		return

	# Гістерезис: на межі двох зон не спрацьовуємо, доки гравець не зайшов углиб на 90 px
	if not silent and not _current_region_id.is_empty():
		var lo_m: float = float(matched["min_x"])
		var hi_m: float = float(matched["max_x"])
		if (lo_m > -900000.0 and px < lo_m + REGION_HYSTERESIS_PX) or (hi_m < 900000.0 and px > hi_m - REGION_HYSTERESIS_PX):
			return

	_current_region_id = new_id
	var t_key: String = str(matched["title_key"])
	var s_key: String = str(matched["sub_key"])
	var tier: int = int(matched["tier"])
	region_changed.emit(new_id, t_key, s_key, tier)
	if not silent and get_tree() != null:
		var ui_node: Node = get_tree().get_first_node_in_group("GameUI")
		if ui_node != null and ui_node.has_method("show_region_banner"):
			ui_node.call("show_region_banner", new_id, t_key, s_key, tier)

## Створює всі 11 вузлів Parallax2D прямо в редакторі Godot одним кліком
func _create_11_layers_in_editor() -> void:
	var scene_root: Node = get_tree().edited_scene_root
	if scene_root == null:
		return
		
	var container: Node2D = get_node_or_null("ParallaxWorld") as Node2D
	if container == null:
		container = Node2D.new()
		container.name = "ParallaxWorld"
		add_child(container)
		container.owner = scene_root
		move_child(container, 0)
		
	for cfg: Dictionary in LAYER_CONFIGS:
		var layer_name: String = str(cfg["name"])
		var scale_x: float = float(cfg["scale"])
		var z_idx: int = int(cfg["z"])
		
		var parallax_layer: Parallax2D = container.get_node_or_null(layer_name) as Parallax2D
		if parallax_layer == null:
			parallax_layer = Parallax2D.new()
			parallax_layer.name = layer_name
			container.add_child(parallax_layer)
			parallax_layer.owner = scene_root
			
		# Вимикаємо вертикальний паралакс (1.0), бо гравець ходить по рівній землі Y = 0
		parallax_layer.scroll_scale = Vector2(scale_x, 1.0)
		parallax_layer.z_index = z_idx
		
	print("WorldManager: Усі 11 шарів Parallax2D успішно створено та налаштовано!")

## Налаштовує автоматичний рух хмар від вітру під час гри
func _apply_wind_to_clouds() -> void:
	var container: Node2D = get_node_or_null("ParallaxWorld") as Node2D
	if container == null:
		return
		
	var clouds_near: Parallax2D = container.get_node_or_null("Layer10_CloudsNear") as Parallax2D
	if clouds_near != null:
		clouds_near.autoscroll = Vector2(wind_speed_clouds_near, 0.0)
		
	var clouds_far: Parallax2D = container.get_node_or_null("Layer11_CloudsFarSky") as Parallax2D
	if clouds_far != null:
		clouds_far.autoscroll = Vector2(wind_speed_clouds_far, 0.0)

## Індексує всі розставлені тобою спрайти (дерева, гори, будинки) у сектори по 4000 пікселів
func _index_all_layer_objects() -> void:
	_ChunkRegistry.clear()
	_ActiveLayerChunks.clear()
	
	var container: Node2D = get_node_or_null("ParallaxWorld") as Node2D
	if container == null:
		return
		
	for cfg: Dictionary in LAYER_CONFIGS:
		var layer_name: String = str(cfg["name"])
		var parallax_layer: Parallax2D = container.get_node_or_null(layer_name) as Parallax2D
		if parallax_layer == null:
			continue
			
		# Хмари з автоскролом не вимикаємо по координатах X, бо вони постійно пливуть
		if layer_name == "Layer10_CloudsNear" or layer_name == "Layer11_CloudsFarSky":
			continue
			
		var layer_buckets: Dictionary = {}
		for child: Node in parallax_layer.get_children():
			if child is Node2D:
				var node_2d: Node2D = child as Node2D
				var item_chunk: int = _pos_to_chunk(node_2d.position.x)
				if not layer_buckets.has(item_chunk):
					var empty_list: Array[CanvasItem] = []
					layer_buckets[item_chunk] = empty_list
				var bucket: Array[CanvasItem] = layer_buckets[item_chunk] as Array[CanvasItem]
				bucket.append(node_2d)
				# Спочатку ховаємо всі об'єкти, щоб увімкнути тільки видимі 3 чанки
				node_2d.visible = false
				
		_ChunkRegistry[layer_name] = layer_buckets
		_ActiveLayerChunks[layer_name] = -999999

## Перевіряє позицію гравця та вмикає лише ті 3 чанки на кожному шарі, які зараз в полі зору
func _update_streaming(force_update: bool) -> void:
	var player_x: float = player.global_position.x
	var world_chunk: int = _pos_to_chunk(player_x)
	var biome_idx: int = int(floor(float(world_chunk) / float(maxi(1, chunks_per_biome))))
	
	if world_chunk != _current_world_chunk or biome_idx != _current_biome_index or force_update:
		_current_world_chunk = world_chunk
		_current_biome_index = biome_idx
		_update_enemy_chunk_memory(world_chunk)
		chunk_and_biome_changed.emit(_current_world_chunk, _current_biome_index)
		
	var container: Node2D = get_node_or_null("ParallaxWorld") as Node2D
	if container == null:
		return
		
	for cfg: Dictionary in LAYER_CONFIGS:
		var layer_name: String = str(cfg["name"])
		if not _ChunkRegistry.has(layer_name):
			continue
			
		var scale_x: float = float(cfg["scale"])
		# Визначаємо координату центра екрана у локальній системі координат цього шару паралаксу
		var layer_focus_x: float = player_x * scale_x
		var layer_chunk: int = _pos_to_chunk(layer_focus_x)
		
		var previous_chunk: int = int(_ActiveLayerChunks.get(layer_name, -999999))
		if layer_chunk == previous_chunk and not force_update:
			continue
			
		_ActiveLayerChunks[layer_name] = layer_chunk
		var layer_buckets: Dictionary = _ChunkRegistry[layer_name] as Dictionary
		
		# Вимикаємо старі чанки і вмикаємо активні (поточний - 1, поточний, поточний + 1)
		for chunk_key: Variant in layer_buckets.keys():
			var c_idx: int = int(chunk_key)
			var is_visible_now: bool = abs(c_idx - layer_chunk) <= active_chunk_radius
			var objects_in_chunk: Array[CanvasItem] = layer_buckets[c_idx] as Array[CanvasItem]
			for item: CanvasItem in objects_in_chunk:
				if is_instance_valid(item):
					item.visible = is_visible_now

## Жива пам'ять чанків: присипляє мобів поза 3 активними чанками й пробуджує їх із точним перерахунком HP/респавну
func _update_enemy_chunk_memory(active_world_chunk: int) -> void:
	if get_tree() == null:
		return
	var now_sec: float = float(Time.get_ticks_msec()) * 0.001
	for node: Node in get_tree().get_nodes_in_group("Enemy"):
		if not (node is Enemy) or not is_instance_valid(node):
			continue
		var enemy: Enemy = node as Enemy
		var enemy_chunk: int = _pos_to_chunk(enemy.get_home_world_x())
		var should_be_active: bool = abs(enemy_chunk - active_world_chunk) <= active_chunk_radius
		if should_be_active:
			if enemy.is_chunk_hibernated():
				enemy.wake_from_chunk_hibernation(now_sec)
		else:
			if not enemy.is_chunk_hibernated():
				enemy.enter_chunk_hibernation(now_sec)

## Переводить координату X у номер чанку (Чанк 0: від -2000 до +2000)
func _pos_to_chunk(x_pos: float) -> int:
	return int(floor((x_pos + (chunk_width * 0.5)) / chunk_width))
