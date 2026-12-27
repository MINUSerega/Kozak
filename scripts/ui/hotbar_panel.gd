extends PanelContainer
class_name HotbarPanel

## Панель швидкого доступу 1–6 (банки HP/MP + майбутні активні скіли зброї).
## Верстка й позиція панелі зберігаються у ui/game_ui.tscn (вузол HUDHotbar).

var _player: Player = null
var _slots_box: HBoxContainer = null
var _slots: Array[HotbarSlotUI] = []
var _item_templates: Dictionary = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bind_or_create_slots()
	var loc: LocalizationManager = LocalizationManager.get_instance()
	if loc != null and not loc.language_changed.is_connected(_on_language_changed):
		loc.language_changed.connect(_on_language_changed)

func _exit_tree() -> void:
	var loc: LocalizationManager = LocalizationManager.get_instance()
	if loc != null and loc.language_changed.is_connected(_on_language_changed):
		loc.language_changed.disconnect(_on_language_changed)

func _bind_or_create_slots() -> void:
	_slots_box = get_node_or_null("HotbarSlots") as HBoxContainer
	if _slots_box == null:
		_slots_box = HBoxContainer.new()
		_slots_box.name = "HotbarSlots"
		_slots_box.add_theme_constant_override("separation", 6)
		_slots_box.alignment = BoxContainer.ALIGNMENT_CENTER
		add_child(_slots_box)

	_slots.clear()
	for child: Node in _slots_box.get_children():
		if child is HotbarSlotUI:
			_slots.append(child as HotbarSlotUI)

	while _slots.size() < Player.HOTBAR_SLOT_COUNT:
		var slot_ui: HotbarSlotUI = HotbarSlotUI.new()
		slot_ui.name = "HotbarSlot%d" % (_slots.size() + 1)
		_slots_box.add_child(slot_ui)
		_slots.append(slot_ui)

	for i: int in range(_slots.size()):
		var slot_ui: HotbarSlotUI = _slots[i]
		slot_ui.slot_index = i
		if not slot_ui.slot_activated.is_connected(_on_slot_activated):
			slot_ui.slot_activated.connect(_on_slot_activated)
		if not slot_ui.slot_auto_toggle_requested.is_connected(_on_slot_auto_toggle_requested):
			slot_ui.slot_auto_toggle_requested.connect(_on_slot_auto_toggle_requested)
		if not slot_ui.slot_clear_requested.is_connected(_on_slot_clear_requested):
			slot_ui.slot_clear_requested.connect(_on_slot_clear_requested)
		if not slot_ui.item_assigned.is_connected(_on_item_assigned):
			slot_ui.item_assigned.connect(_on_item_assigned)
		if not slot_ui.skill_assigned.is_connected(_on_skill_assigned):
			slot_ui.skill_assigned.connect(_on_skill_assigned)
		if not slot_ui.hotbar_swap_requested.is_connected(_on_hotbar_swap_requested):
			slot_ui.hotbar_swap_requested.connect(_on_hotbar_swap_requested)
		slot_ui.set_empty()

## Прив'язка панелі до активного гравця
func bind_player(player: Player) -> void:
	if _player == player:
		refresh_slots()
		return
	if _player != null and is_instance_valid(_player):
		if _player.hotbar_updated.is_connected(refresh_slots):
			_player.hotbar_updated.disconnect(refresh_slots)
		if _player.hotbar_slot_auto_triggered.is_connected(_on_hotbar_slot_auto_triggered):
			_player.hotbar_slot_auto_triggered.disconnect(_on_hotbar_slot_auto_triggered)
		if _player.inventory_updated.is_connected(refresh_slots):
			_player.inventory_updated.disconnect(refresh_slots)
		if _player.mana_changed.is_connected(_on_player_mana_changed):
			_player.mana_changed.disconnect(_on_player_mana_changed)

	_player = player
	if _player != null and is_instance_valid(_player):
		if not _player.hotbar_updated.is_connected(refresh_slots):
			_player.hotbar_updated.connect(refresh_slots)
		if not _player.hotbar_slot_auto_triggered.is_connected(_on_hotbar_slot_auto_triggered):
			_player.hotbar_slot_auto_triggered.connect(_on_hotbar_slot_auto_triggered)
		if not _player.inventory_updated.is_connected(refresh_slots):
			_player.inventory_updated.connect(refresh_slots)
		if not _player.mana_changed.is_connected(_on_player_mana_changed):
			_player.mana_changed.connect(_on_player_mana_changed)

	refresh_slots()

## Виклик слота з клавіатури (клавіші 1–6) або UI
func trigger_slot(slot_idx: int) -> bool:
	if _player == null or not is_instance_valid(_player) or _player.is_dead:
		return false
	if slot_idx < 0 or slot_idx >= _slots.size():
		return false
	var used: bool = _player.use_hotbar_slot(slot_idx)
	if used:
		_slots[slot_idx].play_trigger_flash()
	return used

## Повне оновлення іконок, лічильників та кулдаунів усіх 6 слотів
func refresh_slots() -> void:
	if _slots.is_empty():
		return
	if _player == null or not is_instance_valid(_player):
		for s: HotbarSlotUI in _slots:
			s.set_empty()
		return

	for i: int in range(_slots.size()):
		var entry: Dictionary = _player.get_hotbar_slot(i)
		var kind: String = str(entry.get("kind", ""))
		var target_id: String = str(entry.get("id", ""))

		if kind == "item" and not target_id.is_empty():
			var tmpl: ItemData = _get_or_cache_item_template(target_id)
			var total_qty: int = _player.count_item_by_id(target_id)
			var is_auto: bool = _player.is_hotbar_slot_auto(i)
			_slots[i].set_bound_item(tmpl, total_qty, is_auto)
			var rem: float = _player.get_item_cooldown_remaining(target_id)
			var dur: float = _player.get_item_cooldown_duration(target_id)
			_slots[i].update_cooldown(rem, dur)
		elif kind == "skill" and not target_id.is_empty() and GameDB.skills != null and _player.skills != null:
			var skill: SkillData = GameDB.skills.get_skill(target_id)
			if skill != null and _player.skills.is_skill_unlocked(target_id):
				var rank: int = _player.skills.get_skill_rank(target_id)
				var has_mp: bool = _player.current_mana >= skill.mana_cost
				_slots[i].set_bound_skill(skill, rank, has_mp)
				_slots[i].update_cooldown(
					_player.skills.get_cooldown_remaining(target_id),
					_player.skills.get_cooldown_total(target_id)
				)
			else:
				_slots[i].set_empty()
		else:
			_slots[i].set_empty()

func _on_player_mana_changed(cur_mp: float, _max_mp: float) -> void:
	if _player == null or not is_instance_valid(_player) or GameDB.skills == null:
		return
	for i: int in range(_slots.size()):
		var entry: Dictionary = _player.get_hotbar_slot(i)
		if str(entry.get("kind", "")) == "skill":
			var sid: String = str(entry.get("id", ""))
			var skill: SkillData = GameDB.skills.get_skill(sid)
			if skill != null:
				_slots[i].set_skill_mana_ready(cur_mp >= skill.mana_cost)

func _process(_delta: float) -> void:
	if not visible or _player == null or not is_instance_valid(_player):
		return
	if not _player.has_active_hotbar_cooldowns():
		return
	for i: int in range(_slots.size()):
		var entry: Dictionary = _player.get_hotbar_slot(i)
		var kind: String = str(entry.get("kind", ""))
		var target_id: String = str(entry.get("id", ""))
		if target_id.is_empty():
			continue
		if kind == "item":
			_slots[i].update_cooldown(
				_player.get_item_cooldown_remaining(target_id),
				_player.get_item_cooldown_duration(target_id)
			)
		elif kind == "skill" and _player.skills != null:
			_slots[i].update_cooldown(
				_player.skills.get_cooldown_remaining(target_id),
				_player.skills.get_cooldown_total(target_id)
			)

func _get_or_cache_item_template(item_id: String) -> ItemData:
	if _item_templates.has(item_id):
		return _item_templates[item_id] as ItemData
	var item_db: ItemDB = GameDB.items
	if item_db == null:
		return null
	var created: ItemData = item_db.create_item(item_id, 1)
	if created != null:
		_item_templates[item_id] = created
	return created

func _on_slot_activated(slot_idx: int) -> void:
	trigger_slot(slot_idx)

func _on_slot_auto_toggle_requested(slot_idx: int) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	_player.toggle_hotbar_slot_auto(slot_idx)
	AudioManager.play_sfx("ui_click")
	if slot_idx >= 0 and slot_idx < _slots.size():
		_slots[slot_idx].play_trigger_flash()

func _on_hotbar_slot_auto_triggered(slot_idx: int) -> void:
	if slot_idx >= 0 and slot_idx < _slots.size():
		_slots[slot_idx].play_trigger_flash()

func _on_slot_clear_requested(slot_idx: int) -> void:
	if _player != null and is_instance_valid(_player):
		_player.clear_hotbar_slot(slot_idx)

func _on_item_assigned(slot_idx: int, item_id: String) -> void:
	if _player != null and is_instance_valid(_player):
		_player.set_hotbar_item(slot_idx, item_id)

func _on_skill_assigned(slot_idx: int, skill_id: String) -> void:
	if _player != null and is_instance_valid(_player):
		_player.set_hotbar_skill(slot_idx, skill_id)

func _on_hotbar_swap_requested(from_idx: int, to_idx: int) -> void:
	if _player != null and is_instance_valid(_player):
		_player.swap_hotbar_slots(from_idx, to_idx)

func _on_language_changed(_locale: String) -> void:
	refresh_slots()
