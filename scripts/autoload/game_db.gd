extends Node

## Сигнал повного перезавантаження всіх CSV-баз (після F1 reload)
signal databases_reloaded

## Єдині типізовані точки доступу до всіх баз даних проєкту
var items: ItemDB = null
var monsters: MonsterDB = null
var npcs: NpcDB = null
var recipes: RecipeDB = null
var codex: CodexDB = null
var quests: QuestDB = null
var achievements: AchievementDB = null
var daily_rewards: DailyRewardDB = null
var skills: SkillDB = null
var mounts: MountDB = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	items = ItemDB.new()
	items.name = "ItemDB"
	add_child(items)

	monsters = MonsterDB.new()
	monsters.name = "MonsterDB"
	add_child(monsters)

	npcs = NpcDB.new()
	npcs.name = "NpcDB"
	add_child(npcs)

	recipes = RecipeDB.new()
	recipes.name = "RecipeDB"
	add_child(recipes)

	codex = CodexDB.new()
	codex.name = "CodexDB"
	add_child(codex)

	quests = QuestDB.new()
	quests.name = "QuestDB"
	add_child(quests)

	achievements = AchievementDB.new()
	achievements.name = "AchievementDB"
	add_child(achievements)

	daily_rewards = DailyRewardDB.new()
	daily_rewards.name = "DailyRewardDB"
	add_child(daily_rewards)

	skills = SkillDB.new()
	skills.name = "SkillDB"
	add_child(skills)

	mounts = MountDB.new()
	mounts.name = "MountDB"
	add_child(mounts)

	# У debug-режимі автоматично перевіряємо цілісність усіх таблиць та зв'язків при старті гри
	if OS.is_debug_build():
		validate_all(true)

## Гаряче перезавантаження всіх 5 CSV-баз, скидання кешу текстур та повторна валідація
func reload_all() -> Array[String]:
	ItemData.clear_texture_cache()
	if items != null:
		items.reload_database()
	if monsters != null:
		monsters.reload_database()
	if npcs != null:
		npcs.reload_database()
	if recipes != null:
		recipes.reload_database()
	if codex != null:
		codex.reload_database()
	if quests != null:
		quests.reload_database()
	if achievements != null:
		achievements.reload_database()
	if daily_rewards != null:
		daily_rewards.reload_database()
	if skills != null:
		skills.reload_database()
	if mounts != null:
		mounts.reload_database()

	var issues: Array[String] = validate_all(true)
	databases_reloaded.emit()
	return issues

## Повна крос-таблична перевірка всіх баз даних та промокодів (повертає масив знайдених проблем)
func validate_all(log_warnings: bool = false) -> Array[String]:
	var issues: Array[String] = []

	if items != null:
		issues.append_array(items.validate())
	if monsters != null:
		issues.append_array(monsters.validate(items))
	if npcs != null:
		issues.append_array(npcs.validate(items))
	if recipes != null:
		issues.append_array(recipes.validate(items))
	if codex != null:
		issues.append_array(codex.validate(items))
	if quests != null:
		issues.append_array(quests.validate(items, monsters, npcs))
	if achievements != null:
		issues.append_array(achievements.validate())
	if daily_rewards != null:
		issues.append_array(daily_rewards.validate(items))
	if skills != null:
		issues.append_array(skills.validate())
	if mounts != null:
		issues.append_array(mounts.validate())

	# Додаткова перевірка предметів у реєстрі промокодів
	if items != null:
		for promo_key: Variant in PromoCodeManager.PROMO_REGISTRY.keys():
			var entry_val: Variant = PromoCodeManager.PROMO_REGISTRY[promo_key]
			if not (entry_val is Dictionary):
				continue
			var entry_dict: Dictionary = entry_val as Dictionary
			var items_val: Variant = entry_dict.get("items", [])
			if items_val is Array:
				for raw_spec: Variant in (items_val as Array):
					if raw_spec is Dictionary:
						var spec_id: String = str((raw_spec as Dictionary).get("id", ""))
						if not spec_id.is_empty() and not items.has_item(spec_id):
							issues.append("PromoCodeManager: Промокод '%s' посилається на неіснуючий предмет '%s'." % [str(promo_key), spec_id])

	if log_warnings:
		for msg: String in issues:
			push_warning("[GameDB Validation] " + msg)

	return issues

## Коротка зведена статистика завантажених записів (для Адмін-панелі F1)
func get_summary_text() -> String:
	var i_cnt: int = items.get_count() if items != null else 0
	var m_cnt: int = monsters.get_count() if monsters != null else 0
	var n_cnt: int = npcs.get_count() if npcs != null else 0
	var r_cnt: int = recipes.get_count() if recipes != null else 0
	var c_cnt: int = codex.get_count() if codex != null else 0
	var q_cnt: int = quests.get_count() if quests != null else 0
	var a_cnt: int = achievements.get_count() if achievements != null else 0
	var d_cnt: int = daily_rewards.get_count() if daily_rewards != null else 0
	var s_cnt: int = skills.get_count() if skills != null else 0
	var mt_cnt: int = mounts.get_count() if mounts != null else 0
	return "Items: %d | Mobs: %d | NPCs: %d | Recipes: %d | Codex: %d | Quests: %d | Ach: %d | Daily: %d | Skills: %d | Mounts: %d" % [i_cnt, m_cnt, n_cnt, r_cnt, c_cnt, q_cnt, a_cnt, d_cnt, s_cnt, mt_cnt]
