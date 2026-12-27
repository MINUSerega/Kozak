extends Node
class_name InventoryComponent

## Модуль сумки (інвентарю), обмеження слотів (32 базові + бонуси спорядження),
## сортування/злиття стаків, панелі швидкого доступу 1–6 (Hotbar) та кулдаунів витратників.

signal inventory_updated
signal inventory_full
signal hotbar_updated

const BASE_INVENTORY_SLOTS: int = 32
const TOTAL_DISPLAY_SLOTS: int = 80
const HOTBAR_SLOT_COUNT: int = 10
const POTION_COOLDOWN_SECONDS: float = 3.0

enum AutoPotionKind { NONE, HP, MP }

## Визначає, чи підтримує предмет автовикористання (зілля ХП або зілля МП)
static func get_auto_potion_kind(item_id: String) -> AutoPotionKind:
	if item_id.is_empty():
		return AutoPotionKind.NONE
	if BuffComponent.is_buff_consumable(item_id):
		return AutoPotionKind.NONE
	var item_db: ItemDB = GameDB.items
	if item_db != null:
		var probe: ItemData = item_db.create_item(item_id, 1)
		if probe == null or probe.type != ItemData.ItemType.CONSUMABLE:
			return AutoPotionKind.NONE
	var lower: String = item_id.to_lower()
	if item_id == "con_0004" or lower.contains("mana") or lower.contains("_mp"):
		return AutoPotionKind.MP
	return AutoPotionKind.HP

## Масив предметів у сумці (посилання також виставлене як Player.inventory для зворотної сумісності)
var items: Array[ItemData] = []
## Прив'язки панелі швидкого доступу 1–6: {} або {"kind": "item"|"skill", "id": String}
var hotbar_slots: Array[Dictionary] = []

var _item_cooldowns: Dictionary = {}
var _item_cooldown_totals: Dictionary = {}
var _bonus_slots_provider: Callable = Callable()

func _ready() -> void:
	ensure_hotbar_initialized()

func set_bonus_slots_provider(cb: Callable) -> void:
	_bonus_slots_provider = cb

func get_bonus_slots() -> int:
	if _bonus_slots_provider.is_valid():
		return maxi(0, int(_bonus_slots_provider.call()))
	return 0

func get_max_slots() -> int:
	return mini(TOTAL_DISPLAY_SLOTS, BASE_INVENTORY_SLOTS + get_bonus_slots())

func get_total_display_slots() -> int:
	return maxi(TOTAL_DISPLAY_SLOTS, get_max_slots())

func get_free_slots() -> int:
	return maxi(0, get_max_slots() - items.size())

func count_item_by_id(item_id: String) -> int:
	var total: int = 0
	for item: ItemData in items:
		if item != null and item.id == item_id:
			total += maxi(1, item.quantity)
	return total

func count_item_stacks_by_id(item_id: String) -> int:
	var stacks: int = 0
	for item: ItemData in items:
		if item != null and item.id == item_id:
			stacks += 1
	return stacks

func get_addable_quantity(item: ItemData, extra_free_slots: int = 0) -> int:
	if item == null or item.quantity <= 0:
		return 0
	var free_slots: int = get_free_slots() + maxi(0, extra_free_slots)
	if not item.is_stackable:
		return item.quantity if free_slots > 0 else 0

	var max_limit: int = maxi(1, item.max_stack_size)
	var room: int = free_slots * max_limit
	for existing_item: ItemData in items:
		if existing_item != null and existing_item.id == item.id and existing_item.quantity < max_limit:
			room += max_limit - existing_item.quantity
	return mini(item.quantity, room)

func can_fit_items(check_items: Array[ItemData], extra_free_slots: int = 0) -> bool:
	var free_slots: int = get_free_slots() + maxi(0, extra_free_slots)
	var partial_room: Dictionary = {}
	for existing_item: ItemData in items:
		if existing_item == null or not existing_item.is_stackable:
			continue
		var existing_limit: int = maxi(1, existing_item.max_stack_size)
		if existing_item.quantity < existing_limit:
			partial_room[existing_item.id] = int(partial_room.get(existing_item.id, 0)) + existing_limit - existing_item.quantity

	for item: ItemData in check_items:
		if item == null or item.quantity <= 0:
			continue
		if not item.is_stackable:
			if free_slots <= 0:
				return false
			free_slots -= 1
			continue

		var remaining: int = item.quantity
		var room: int = int(partial_room.get(item.id, 0))
		var used: int = mini(room, remaining)
		partial_room[item.id] = room - used
		remaining -= used
		if remaining > 0:
			var limit: int = maxi(1, item.max_stack_size)
			var needed_slots: int = int(ceil(float(remaining) / float(limit)))
			if needed_slots > free_slots:
				return false
			free_slots -= needed_slots
			var leftover: int = needed_slots * limit - remaining
			if leftover > 0:
				partial_room[item.id] = int(partial_room.get(item.id, 0)) + leftover
	return true

## Додає предмет у сумку (повертає фактично додану кількість, 0 = сумка повна)
func add_item(new_item: ItemData) -> int:
	if new_item == null or new_item.quantity <= 0:
		return 0

	var to_place: int = mini(new_item.quantity, get_addable_quantity(new_item))
	if to_place <= 0:
		inventory_full.emit()
		return 0

	var remaining: int = to_place
	if new_item.is_stackable:
		var max_limit: int = maxi(1, new_item.max_stack_size)
		for existing_item: ItemData in items:
			if remaining <= 0:
				break
			if existing_item != null and existing_item.id == new_item.id and existing_item.quantity < max_limit:
				var to_add: int = mini(max_limit - existing_item.quantity, remaining)
				existing_item.quantity += to_add
				remaining -= to_add
		while remaining > 0:
			var chunk: int = mini(max_limit, remaining)
			var stack_copy: ItemData = new_item.duplicate() as ItemData
			stack_copy.quantity = chunk
			items.append(stack_copy)
			remaining -= chunk
	else:
		var item_copy: ItemData = new_item.duplicate() as ItemData
		item_copy.quantity = maxi(1, to_place)
		items.append(item_copy)

	inventory_updated.emit()
	if to_place < new_item.quantity:
		inventory_full.emit()
	return to_place

func remove_item_by_id(item_id: String, amount: int) -> bool:
	if amount <= 0 or count_item_by_id(item_id) < amount:
		return false

	var remaining: int = amount
	for i: int in range(items.size() - 1, -1, -1):
		var item: ItemData = items[i]
		if item == null or item.id != item_id:
			continue
		if item.quantity > remaining:
			item.quantity -= remaining
			remaining = 0
			break
		else:
			remaining -= item.quantity
			items.remove_at(i)
			if remaining <= 0:
				break

	inventory_updated.emit()
	return true

func delete_items(indices: Array[int]) -> int:
	if indices.is_empty():
		return 0
	var unique_valid: Array[int] = []
	for idx: int in indices:
		if idx >= 0 and idx < items.size() and not unique_valid.has(idx):
			unique_valid.append(idx)
	if unique_valid.is_empty():
		return 0
	unique_valid.sort()
	unique_valid.reverse()
	for idx: int in unique_valid:
		items.remove_at(idx)
	inventory_updated.emit()
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave()
	return unique_valid.size()

func delete_item_quantity(inventory_index: int, qty_to_delete: int) -> int:
	if inventory_index < 0 or inventory_index >= items.size() or qty_to_delete <= 0:
		return 0
	var item: ItemData = items[inventory_index]
	if item == null:
		return 0
	var removed: int = mini(qty_to_delete, maxi(1, item.quantity))
	if removed >= item.quantity:
		items.remove_at(inventory_index)
	else:
		item.quantity -= removed
	inventory_updated.emit()
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave()
	return removed

func swap_items(from_index: int, to_index: int) -> bool:
	if from_index < 0 or from_index >= items.size():
		return false
	if from_index == to_index or to_index < 0:
		return false

	if to_index < items.size():
		var temp: ItemData = items[from_index]
		items[from_index] = items[to_index]
		items[to_index] = temp
	else:
		var moved: ItemData = items[from_index]
		items.remove_at(from_index)
		items.append(moved)

	inventory_updated.emit()
	return true

## Ущільнення стаків і двостороннє сортування (0=Рідкість, 1=Тип, 2=Назва, 3=Ціна, 4=Кількість)
func sort_items(sort_mode: int, descending: bool = true) -> void:
	var merged: Array[ItemData] = []
	for item: ItemData in items:
		if item == null:
			continue
		if item.is_stackable:
			var remaining: int = item.quantity
			for existing: ItemData in merged:
				if existing.id == item.id and existing.quantity < existing.max_stack_size:
					var can_add: int = mini(existing.max_stack_size - existing.quantity, remaining)
					existing.quantity += can_add
					remaining -= can_add
					if remaining <= 0:
						break
			if remaining > 0:
				item.quantity = remaining
				merged.append(item)
		else:
			merged.append(item)

	merged.sort_custom(func(a: ItemData, b: ItemData) -> bool:
		var cmp: int = 0
		match sort_mode:
			0:
				cmp = int(a.rarity) - int(b.rarity)
			1:
				cmp = int(a.type) - int(b.type)
				if cmp == 0:
					cmp = int(a.rarity) - int(b.rarity)
			2:
				cmp = b.get_localized_name().naturalnocasecmp_to(a.get_localized_name())
			3:
				cmp = (a.price * a.quantity) - (b.price * b.quantity)
			4:
				cmp = a.quantity - b.quantity
			_:
				cmp = b.get_localized_name().naturalnocasecmp_to(a.get_localized_name())

		if cmp != 0:
			return (cmp > 0) if descending else (cmp < 0)
		var name_cmp: int = a.get_localized_name().naturalnocasecmp_to(b.get_localized_name())
		return (name_cmp < 0) if descending else (name_cmp > 0)
	)

	# Оновлюємо на місці (in-place), щоб зберегти посилання Player.inventory
	items.clear()
	items.append_array(merged)
	inventory_updated.emit()

# ==============================================================================
# ПАНЕЛЬ ШВИДКОГО ДОСТУПУ (HOTBAR 1–6) ТА КУЛДАУНИ ВИТРАТНИКІВ
# ==============================================================================
func ensure_hotbar_initialized() -> void:
	while hotbar_slots.size() < HOTBAR_SLOT_COUNT:
		hotbar_slots.append({})
	if hotbar_slots.size() > HOTBAR_SLOT_COUNT:
		hotbar_slots.resize(HOTBAR_SLOT_COUNT)

func get_hotbar_slot(slot_idx: int) -> Dictionary:
	ensure_hotbar_initialized()
	if slot_idx < 0 or slot_idx >= HOTBAR_SLOT_COUNT:
		return {}
	return hotbar_slots[slot_idx]

func set_hotbar_item(slot_idx: int, item_id: String) -> bool:
	ensure_hotbar_initialized()
	if slot_idx < 0 or slot_idx >= HOTBAR_SLOT_COUNT or item_id.is_empty():
		return false
	var item_db: ItemDB = GameDB.items
	if item_db != null:
		var probe: ItemData = item_db.create_item(item_id, 1)
		if probe == null or probe.type != ItemData.ItemType.CONSUMABLE:
			return false

	var preserved_auto: bool = false
	for i: int in range(HOTBAR_SLOT_COUNT):
		if i != slot_idx and str(hotbar_slots[i].get("kind", "")) == "item" and str(hotbar_slots[i].get("id", "")) == item_id:
			preserved_auto = preserved_auto or bool(hotbar_slots[i].get("auto", false))
			hotbar_slots[i] = {}

	var entry: Dictionary = {"kind": "item", "id": item_id}
	if preserved_auto and get_auto_potion_kind(item_id) != AutoPotionKind.NONE:
		entry["auto"] = true
	hotbar_slots[slot_idx] = entry
	hotbar_updated.emit()
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave()
	return true

func set_hotbar_skill(slot_idx: int, skill_id: String, skills_comp: SkillComponent) -> bool:
	ensure_hotbar_initialized()
	if slot_idx < 0 or slot_idx >= HOTBAR_SLOT_COUNT or skill_id.is_empty():
		return false
	if skills_comp == null or not skills_comp.is_skill_unlocked(skill_id):
		return false

	for i: int in range(HOTBAR_SLOT_COUNT):
		if i != slot_idx and str(hotbar_slots[i].get("kind", "")) == "skill" and str(hotbar_slots[i].get("id", "")) == skill_id:
			hotbar_slots[i] = {}

	hotbar_slots[slot_idx] = {"kind": "skill", "id": skill_id}
	hotbar_updated.emit()
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave()
	return true

func assign_skill_to_first_free_slot(skill_id: String, skills_comp: SkillComponent) -> int:
	ensure_hotbar_initialized()
	if skill_id.is_empty() or skills_comp == null or not skills_comp.is_skill_unlocked(skill_id):
		return -1
	for i: int in range(HOTBAR_SLOT_COUNT):
		if str(hotbar_slots[i].get("kind", "")) == "skill" and str(hotbar_slots[i].get("id", "")) == skill_id:
			return i
	for i: int in range(HOTBAR_SLOT_COUNT):
		if hotbar_slots[i].is_empty():
			if set_hotbar_skill(i, skill_id, skills_comp):
				return i
			return -1
	if set_hotbar_skill(0, skill_id, skills_comp):
		return 0
	return -1

func assign_item_to_first_free_slot(item_id: String) -> int:
	ensure_hotbar_initialized()
	if item_id.is_empty():
		return -1
	for i: int in range(HOTBAR_SLOT_COUNT):
		if str(hotbar_slots[i].get("kind", "")) == "item" and str(hotbar_slots[i].get("id", "")) == item_id:
			return i
	for i: int in range(HOTBAR_SLOT_COUNT):
		if hotbar_slots[i].is_empty():
			if set_hotbar_item(i, item_id):
				return i
			return -1
	if set_hotbar_item(0, item_id):
		return 0
	return -1

func swap_hotbar_slots(from_idx: int, to_idx: int) -> void:
	ensure_hotbar_initialized()
	if from_idx < 0 or from_idx >= HOTBAR_SLOT_COUNT or to_idx < 0 or to_idx >= HOTBAR_SLOT_COUNT or from_idx == to_idx:
		return
	var tmp: Dictionary = hotbar_slots[from_idx]
	hotbar_slots[from_idx] = hotbar_slots[to_idx]
	hotbar_slots[to_idx] = tmp
	hotbar_updated.emit()
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave()

func clear_hotbar_slot(slot_idx: int) -> void:
	ensure_hotbar_initialized()
	if slot_idx < 0 or slot_idx >= HOTBAR_SLOT_COUNT:
		return
	if hotbar_slots[slot_idx].is_empty():
		return
	hotbar_slots[slot_idx] = {}
	hotbar_updated.emit()
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave()

## Перевіряє, чи увімкнено авто-використання (Авто-ХП / Авто-МП) на вказаному слоті панелі
func is_hotbar_slot_auto(slot_idx: int) -> bool:
	ensure_hotbar_initialized()
	if slot_idx < 0 or slot_idx >= HOTBAR_SLOT_COUNT:
		return false
	var slot_d: Dictionary = hotbar_slots[slot_idx]
	if str(slot_d.get("kind", "")) != "item":
		return false
	return bool(slot_d.get("auto", false))

## Перемикає Авто-ХП / Авто-МП на слоті панелі (водночас активний лише один слот одного типу)
func toggle_hotbar_slot_auto(slot_idx: int) -> bool:
	ensure_hotbar_initialized()
	if slot_idx < 0 or slot_idx >= HOTBAR_SLOT_COUNT:
		return false
	var slot_d: Dictionary = hotbar_slots[slot_idx]
	if str(slot_d.get("kind", "")) != "item":
		return false
	var item_id: String = str(slot_d.get("id", ""))
	var auto_kind: AutoPotionKind = get_auto_potion_kind(item_id)
	if auto_kind == AutoPotionKind.NONE:
		return false

	var next_state: bool = not bool(slot_d.get("auto", false))
	if next_state:
		for i: int in range(HOTBAR_SLOT_COUNT):
			if i == slot_idx:
				continue
			var other: Dictionary = hotbar_slots[i]
			if str(other.get("kind", "")) == "item" and bool(other.get("auto", false)):
				if get_auto_potion_kind(str(other.get("id", ""))) == auto_kind:
					other.erase("auto")
		slot_d["auto"] = true
	else:
		slot_d.erase("auto")

	hotbar_updated.emit()
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave()
	return next_state

func bind_default_starter_skill_if_empty(skills_comp: SkillComponent) -> void:
	ensure_hotbar_initialized()
	for slot_d: Dictionary in hotbar_slots:
		if not slot_d.is_empty():
			return
	if skills_comp != null and skills_comp.is_skill_unlocked("skl_0001"):
		hotbar_slots[0] = {"kind": "skill", "id": "skl_0001"}
		hotbar_updated.emit()

func start_item_cooldown(item_id: String, duration: float = POTION_COOLDOWN_SECONDS) -> void:
	if item_id.is_empty() or duration <= 0.0:
		return
	_item_cooldowns[item_id] = duration
	_item_cooldown_totals[item_id] = duration

func get_item_cooldown_remaining(item_id: String) -> float:
	return maxf(0.0, float(_item_cooldowns.get(item_id, 0.0)))

func get_item_cooldown_duration(item_id: String) -> float:
	return maxf(0.01, float(_item_cooldown_totals.get(item_id, POTION_COOLDOWN_SECONDS)))

func has_active_item_cooldowns() -> bool:
	return not _item_cooldowns.is_empty()

func tick_item_cooldowns(delta: float) -> void:
	if _item_cooldowns.is_empty():
		return
	var finished_ids: Array[String] = []
	for key: Variant in _item_cooldowns.keys():
		var item_id: String = str(key)
		var rem: float = float(_item_cooldowns[item_id]) - delta
		if rem <= 0.0:
			finished_ids.append(item_id)
		else:
			_item_cooldowns[item_id] = rem
	if not finished_ids.is_empty():
		for item_id: String in finished_ids:
			_item_cooldowns.erase(item_id)
		hotbar_updated.emit()

# ==============================================================================
# СЕРІАЛІЗАЦІЯ (Save-Ready для SaveManager та Steam Cloud)
# ==============================================================================
func serialize_items() -> Array[Dictionary]:
	var inv_array: Array[Dictionary] = []
	for item: ItemData in items:
		if item != null:
			var item_entry: Dictionary = {
				"id": item.id,
				"quantity": item.quantity
			}
			if item is EquipmentData:
				var eq_item: EquipmentData = item as EquipmentData
				if eq_item.enchant_level > 0:
					item_entry["enchant_level"] = eq_item.enchant_level
			inv_array.append(item_entry)
	return inv_array

func deserialize_items(raw_inv: Variant) -> void:
	items.clear()
	var item_db: ItemDB = GameDB.items
	if raw_inv is Array and item_db != null:
		for entry: Variant in raw_inv as Array:
			if entry is Dictionary:
				var entry_dict: Dictionary = entry as Dictionary
				var item_id: String = str(entry_dict.get("id", ""))
				var qty: int = maxi(1, int(entry_dict.get("quantity", 1)))
				var item_obj: ItemData = item_db.create_item(item_id, qty)
				if item_obj != null:
					if item_obj is EquipmentData:
						(item_obj as EquipmentData).enchant_level = clampi(int(entry_dict.get("enchant_level", 0)), 0, EquipmentData.MAX_ENCHANT_LEVEL)
					items.append(item_obj)
	inventory_updated.emit()

func serialize_hotbar() -> Array[Dictionary]:
	ensure_hotbar_initialized()
	return hotbar_slots.duplicate(true)

func deserialize_hotbar(raw_hotbar: Variant) -> void:
	ensure_hotbar_initialized()
	if raw_hotbar is Array:
		var raw_hb: Array = raw_hotbar as Array
		for i: int in range(HOTBAR_SLOT_COUNT):
			if i < raw_hb.size() and raw_hb[i] is Dictionary:
				var slot_d: Dictionary = raw_hb[i] as Dictionary
				var k: String = str(slot_d.get("kind", ""))
				var target_id: String = str(slot_d.get("id", ""))
				if (k == "item" or k == "skill") and not target_id.is_empty():
					var restored: Dictionary = {"kind": k, "id": target_id}
					if k == "item" and bool(slot_d.get("auto", false)) and get_auto_potion_kind(target_id) != AutoPotionKind.NONE:
						restored["auto"] = true
					hotbar_slots[i] = restored
				else:
					hotbar_slots[i] = {}
			else:
				hotbar_slots[i] = {}
	hotbar_updated.emit()
