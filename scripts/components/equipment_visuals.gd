extends Node
class_name EquipmentVisuals

## Окремі @export посилання (якщо залишити порожніми — автоматично знаходяться у Skeleton2D гравця)
@export_category("Спрайти екіпірування на Skeleton2D")
@export var sprite_weapon: Sprite2D
@export var sprite_offhand: Sprite2D
@export var sprite_helmet: Sprite2D
@export var sprite_hair: Sprite2D
@export var sprite_armor_torso: Sprite2D
@export var sprite_boot_r: Sprite2D
@export var sprite_boot_l: Sprite2D

# Збережені базові текстури для відновлення при знятті предмета
var _default_textures: Dictionary = {}

func _ready() -> void:
	_auto_bind_skeleton_sprites()
	_cache_default_textures()

## Автоматичний пошук вузлів спрайтів усередині універсального Skeleton2D
func _auto_bind_skeleton_sprites() -> void:
	var owner_node: Node = get_parent()
	if owner_node == null:
		return

	var skeleton: Node = owner_node.get_node_or_null("Visuals/Skeleton2D")
	if skeleton == null:
		return

	# Основна зброя встановлюється у передню руку (Bone_Hand_L)
	if sprite_weapon == null:
		var front_hand: Node = skeleton.find_child("Bone_Hand_L", true, false)
		if front_hand != null:
			sprite_weapon = front_hand.get_node_or_null("Sprite_Weapon") as Sprite2D
			if sprite_weapon == null:
				sprite_weapon = front_hand.get_node_or_null("Sprite_Weapon_L") as Sprite2D
			if sprite_weapon == null:
				sprite_weapon = Sprite2D.new()
				sprite_weapon.name = "Sprite_Weapon_L"
				sprite_weapon.z_index = 2
				sprite_weapon.position = Vector2(20.0, 20.0)
				sprite_weapon.scale = Vector2(0.45, 0.45)
				front_hand.add_child(sprite_weapon)

	# Друга рука / щит (Bone_Hand_R)
	if sprite_offhand == null:
		var back_hand: Node = skeleton.find_child("Bone_Hand_R", true, false)
		if back_hand != null:
			sprite_offhand = back_hand.get_node_or_null("Sprite_Offhand") as Sprite2D
			if sprite_offhand == null:
				sprite_offhand = back_hand.get_node_or_null("Sprite_Weapon") as Sprite2D

	if sprite_helmet == null:
		sprite_helmet = skeleton.find_child("Sprite_Helmet", true, false) as Sprite2D
	if sprite_hair == null:
		sprite_hair = skeleton.find_child("Sprite_Hair", true, false) as Sprite2D
	if sprite_armor_torso == null:
		sprite_armor_torso = skeleton.find_child("Sprite_Armor_Torso", true, false) as Sprite2D
	if sprite_boot_r == null:
		sprite_boot_r = skeleton.find_child("Sprite_Boot_R", true, false) as Sprite2D
	if sprite_boot_l == null:
		sprite_boot_l = skeleton.find_child("Sprite_Boot_L", true, false) as Sprite2D

func _cache_default_textures() -> void:
	_default_textures["weapon"] = sprite_weapon.texture if sprite_weapon != null else null
	_default_textures["offhand"] = sprite_offhand.texture if sprite_offhand != null else null
	_default_textures["helmet"] = sprite_helmet.texture if sprite_helmet != null else null
	_default_textures["hair"] = sprite_hair.texture if sprite_hair != null else null
	_default_textures["armor_torso"] = sprite_armor_torso.texture if sprite_armor_torso != null else null
	_default_textures["boot_r"] = sprite_boot_r.texture if sprite_boot_r != null else null
	_default_textures["boot_l"] = sprite_boot_l.texture if sprite_boot_l != null else null

## Повна синхронізація візуалу персонажа зі словником одягненого екіпірування Player
func sync_equipment(equipped_items: Dictionary) -> void:
	_apply_slot_texture(
		sprite_weapon,
		equipped_items.get(EquipmentData.EquipmentSlot.WEAPON) as EquipmentData,
		_default_textures.get("weapon") as Texture2D
	)
	_apply_slot_texture(
		sprite_offhand,
		equipped_items.get(EquipmentData.EquipmentSlot.OFFHAND) as EquipmentData,
		_default_textures.get("offhand") as Texture2D
	)
	_apply_slot_texture(
		sprite_helmet,
		equipped_items.get(EquipmentData.EquipmentSlot.HEAD) as EquipmentData,
		_default_textures.get("helmet") as Texture2D
	)
	_apply_slot_texture(
		sprite_armor_torso,
		equipped_items.get(EquipmentData.EquipmentSlot.CHEST) as EquipmentData,
		_default_textures.get("armor_torso") as Texture2D
	)

	var feet_item: EquipmentData = equipped_items.get(EquipmentData.EquipmentSlot.FEET) as EquipmentData
	_apply_slot_texture(sprite_boot_r, feet_item, _default_textures.get("boot_r") as Texture2D)
	_apply_slot_texture(sprite_boot_l, feet_item, _default_textures.get("boot_l") as Texture2D)

	if sprite_hair != null:
		var has_helmet: bool = equipped_items.has(EquipmentData.EquipmentSlot.HEAD)
		sprite_hair.visible = not has_helmet

## Зміна зачіски та її кольору (для створення персонажа, перукаря та генерації NPC)
func set_hairstyle(hair_texture: Texture2D, hair_color: Color = Color.WHITE) -> void:
	if sprite_hair == null:
		return
	sprite_hair.texture = hair_texture
	sprite_hair.modulate = hair_color

func _apply_slot_texture(target_sprite: Sprite2D, equip_data: EquipmentData, fallback_texture: Texture2D) -> void:
	if target_sprite == null or not is_instance_valid(target_sprite):
		return

	var equip_tex: Texture2D = equip_data.get_equipment_texture() if equip_data != null else null
	if equip_tex != null:
		target_sprite.texture = equip_tex
		target_sprite.visible = true
	else:
		target_sprite.texture = fallback_texture
		target_sprite.visible = (fallback_texture != null)
