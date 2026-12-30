extends Node
class_name MountComponent

## Компонент їздових маунтів (Save-Ready): керує колекцією відкритих маунтів, посадкою/спішуванням,
## бонусами швидкості в StatsComponent та плавною анімацією скакуна + вершника на сцені.

signal mount_state_changed(is_mounted: bool, mount_id: String)
signal mount_unlocked(mount_id: String)

const DEFAULT_MOUNT_ID: String = "mnt_0001"
const STAT_SOURCE_ID: String = "mount_active"

## Список відкритих гравцем маунтів (стартовий гнідий кінь відкритий одразу)
var unlocked_mounts: Array[String] = [DEFAULT_MOUNT_ID]
## Обраний активний маунт
var active_mount_id: String = DEFAULT_MOUNT_ID
## Чи сидить герой верхи просто зараз
var is_mounted: bool = false

var _player: Player = null
var _mount_root: Node2D = null
var _body_root: Node2D = null
var _mount_sprite: Sprite2D = null
var _shadow_poly: Polygon2D = null

var _base_visuals_pos: Vector2 = Vector2(0.0, -158.0)
var _base_hp_pos_y: float = -312.0
var _captured_bases: bool = false

var _ride_blend: float = 0.0
var _ride_tween: Tween = null
var _gallop_phase: float = 0.0
var _idle_phase: float = 0.0
var _hoof_timer: float = 0.06
var _prev_vel_x: float = 0.0
var _current_mount_data: MountData = null

## Прив'язка компонента до власника Player
func bind_player(player: Player) -> void:
	_player = player
	if _player == null or not is_instance_valid(_player):
		return
	if not _captured_bases:
		if _player.visuals != null:
			_base_visuals_pos = _player.visuals.position
		if _player.overhead_health_bar != null:
			_base_hp_pos_y = _player.overhead_health_bar.position.y
		_captured_bases = true
	_ensure_visual_nodes()
	_sync_mount_visual_texture()
	_apply_mounted_state_visuals(true)

func is_mount_unlocked(mount_id: String) -> bool:
	return unlocked_mounts.has(mount_id)

func unlock_mount(mount_id: String) -> bool:
	if mount_id.is_empty():
		return false
	if GameDB.mounts != null and not GameDB.mounts.has_mount(mount_id):
		return false
	if unlocked_mounts.has(mount_id):
		return false
	unlocked_mounts.append(mount_id)
	if active_mount_id.is_empty():
		active_mount_id = mount_id
	mount_unlocked.emit(mount_id)
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave()
	return true

func get_active_mount_data() -> MountData:
	if GameDB.mounts == null:
		return null
	var data: MountData = GameDB.mounts.get_mount(active_mount_id)
	if data == null and not unlocked_mounts.is_empty():
		data = GameDB.mounts.get_mount(unlocked_mounts[0])
	return data

## Перемикання посадки / спішування (повертає новий стан is_mounted)
func toggle_mount() -> bool:
	if is_mounted:
		dismount(false)
		return false
	return mount(active_mount_id)

## Посадка верхи на вказаного або активного маунта
func mount(mount_id: String = "") -> bool:
	if _player == null or not is_instance_valid(_player) or _player.is_dead:
		return false
	if _player.is_attacking:
		return false

	var target_id: String = mount_id if not mount_id.is_empty() else active_mount_id
	if target_id.is_empty() and not unlocked_mounts.is_empty():
		target_id = unlocked_mounts[0]
	if target_id.is_empty() or not unlocked_mounts.has(target_id):
		return false

	_player.cancel_gathering()
	active_mount_id = target_id
	_current_mount_data = get_active_mount_data()
	is_mounted = true

	_apply_stat_modifiers()
	_ensure_visual_nodes()
	_sync_mount_visual_texture()
	_animate_ride_blend(1.0, 0.18)
	_spawn_mount_dust_burst()
	AudioManager.play_sfx("mount_summon")

	mount_state_changed.emit(true, active_mount_id)
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave()
	return true

## Спішування (silent = true при смерті або завантаженні сейву)
func dismount(silent: bool = false) -> void:
	if not is_mounted:
		return
	is_mounted = false
	_remove_stat_modifiers()
	if silent:
		_ride_blend = 0.0
		_apply_mounted_state_visuals(true)
	else:
		_animate_ride_blend(0.0, 0.15)
		_spawn_mount_dust_burst()
		AudioManager.play_sfx("mount_dismount")

	mount_state_changed.emit(false, active_mount_id)
	if not silent:
		var save_mgr: SaveManager = SaveManager.get_instance()
		if save_mgr != null:
			save_mgr.request_autosave()

## Плавне оновлення анімації галопу, дихання, положення вершника в сідлі та пилу з-під копит
func tick_visuals(delta: float, velocity_x: float, facing_dir: float, on_floor: bool) -> void:
	if _player == null or not is_instance_valid(_player) or _mount_root == null:
		return

	var active_visual: bool = is_mounted or _ride_blend > 0.005
	_mount_root.visible = active_visual
	if not active_visual:
		_prev_vel_x = velocity_x
		return

	var dir_sign: float = -1.0 if facing_dir < 0.0 else 1.0
	_mount_root.scale.x = dir_sign

	var speed_abs: float = absf(velocity_x)
	var saddle_y: float = _current_mount_data.saddle_offset_y if _current_mount_data != null else -64.0
	var bob_y: float = 0.0
	var tilt_rad: float = 0.0
	var body_scale: Vector2 = Vector2.ONE

	if on_floor and speed_abs > 25.0:
		# Ритмічний галоп / рись: висота підскоку й частота масштабуються від реальної швидкості
		var stride_freq: float = clampf(speed_abs / 26.0, 7.5, 16.0)
		_gallop_phase += delta * stride_freq
		var bounce: float = absf(sin(_gallop_phase))
		bob_y = -bounce * clampf(speed_abs / 32.0, 4.5, 11.5)

		# Легкий нахил корпусу коня при розгоні, гальмуванні та кроці галопу
		var accel_x: float = (velocity_x - _prev_vel_x) / maxf(0.001, delta)
		var forward_accel: float = accel_x * dir_sign
		var lean_accel: float = clampf(forward_accel * 0.000032, -0.055, 0.065)
		tilt_rad = sin(_gallop_phase) * 0.055 + lean_accel
		var stretch: float = sin(_gallop_phase * 2.0) * 0.032
		body_scale = Vector2(1.0 + stretch, 1.0 - stretch * 0.85)

		# Пил з-під копит і ритмічний стукіт копит
		_hoof_timer -= delta
		if _hoof_timer <= 0.0:
			_hoof_timer = clampf(74.0 / maxf(120.0, speed_abs), 0.16, 0.34)
			AudioManager.play_sfx("hoofstep")
			if _player.get_tree() != null and _player.get_tree().current_scene != null:
				CombatVFX.spawn_footstep_dust(_player.get_tree().current_scene, _player.global_position + Vector2(-dir_sign * 22.0, 0.0), dir_sign)
	else:
		# Спокійне дихання коня на місці
		_idle_phase += delta * 2.4
		var breathe: float = sin(_idle_phase)
		bob_y = -breathe * 1.8
		tilt_rad = lerpf(_body_root.rotation if _body_root != null else 0.0, 0.0, clampf(delta * 10.0, 0.0, 1.0))
		body_scale = Vector2(1.0 - breathe * 0.014, 1.0 + breathe * 0.018)
		_hoof_timer = 0.08

	_prev_vel_x = velocity_x

	if _body_root != null:
		_body_root.position.y = bob_y * _ride_blend
		_body_root.rotation = tilt_rad * _ride_blend
		_body_root.scale = Vector2.ONE.lerp(body_scale, _ride_blend)
		_body_root.modulate.a = clampf(_ride_blend * 1.4, 0.0, 1.0)
	if _shadow_poly != null:
		_shadow_poly.scale.x = lerpf(0.75, 1.0, _ride_blend) * (1.0 - absf(bob_y) * 0.012)
		_shadow_poly.modulate.a = _ride_blend

	# Синхронно піднімаємо вершника в сідло та рухаємо його в такт із конем
	var rider_offset_y: float = (saddle_y + bob_y * 0.92) * _ride_blend
	if _player.visuals != null:
		_player.visuals.position.y = _base_visuals_pos.y + rider_offset_y
	if _player.overhead_health_bar != null:
		var bar_shift: float = saddle_y * _ride_blend
		_player.overhead_health_bar.position.y = _base_hp_pos_y + bar_shift

## Повертає множник інерції руху (на коні трохи важчий, благородний розгін і гальмування)
func get_acceleration_multiplier() -> float:
	return 0.78 if is_mounted else 1.0

func _apply_stat_modifiers() -> void:
	if _player == null or _player.stats == null:
		return
	_player.stats.remove_all_modifiers_from_source(STAT_SOURCE_ID)
	var data: MountData = _current_mount_data if _current_mount_data != null else get_active_mount_data()
	var spd_bonus: float = data.speed_bonus if data != null else 150.0
	var arm_bonus: float = data.armor_bonus if data != null else 0.0
	if spd_bonus != 0.0:
		_player.stats.add_modifier("movement_speed", STAT_SOURCE_ID, spd_bonus)
	if arm_bonus != 0.0:
		_player.stats.add_modifier("armor", STAT_SOURCE_ID, arm_bonus)

func _remove_stat_modifiers() -> void:
	if _player != null and _player.stats != null:
		_player.stats.remove_all_modifiers_from_source(STAT_SOURCE_ID)

func _animate_ride_blend(target: float, duration: float) -> void:
	if _ride_tween != null and _ride_tween.is_valid():
		_ride_tween.kill()
	_ride_tween = create_tween()
	_ride_tween.tween_method(_set_ride_blend, _ride_blend, target, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _set_ride_blend(val: float) -> void:
	_ride_blend = clampf(val, 0.0, 1.0)
	_apply_mounted_state_visuals(false)

func _apply_mounted_state_visuals(snap_instant: bool) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if snap_instant:
		_ride_blend = 1.0 if is_mounted else 0.0
	if _mount_root != null:
		_mount_root.visible = is_mounted or _ride_blend > 0.005
	var saddle_y: float = _current_mount_data.saddle_offset_y if _current_mount_data != null else -64.0
	if _player.visuals != null:
		_player.visuals.position.y = _base_visuals_pos.y + saddle_y * _ride_blend
	if _player.overhead_health_bar != null:
		_player.overhead_health_bar.position.y = _base_hp_pos_y + saddle_y * _ride_blend

func _ensure_visual_nodes() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if _mount_root != null and is_instance_valid(_mount_root):
		return

	_mount_root = _player.get_node_or_null("MountVisual") as Node2D
	if _mount_root == null:
		_mount_root = Node2D.new()
		_mount_root.name = "MountVisual"
		_mount_root.z_index = -4
		_mount_root.visible = false
		_player.add_child(_mount_root)

	_shadow_poly = _mount_root.get_node_or_null("MountShadow") as Polygon2D
	if _shadow_poly == null:
		_shadow_poly = Polygon2D.new()
		_shadow_poly.name = "MountShadow"
		_shadow_poly.color = Color(0.0, 0.0, 0.0, 0.34)
		_shadow_poly.polygon = PackedVector2Array([
			Vector2(-74, -2), Vector2(-46, -8), Vector2(46, -8), Vector2(74, -2),
			Vector2(50, 4), Vector2(-50, 4)
		])
		_mount_root.add_child(_shadow_poly)

	_body_root = _mount_root.get_node_or_null("BodyRoot") as Node2D
	if _body_root == null:
		_body_root = Node2D.new()
		_body_root.name = "BodyRoot"
		_mount_root.add_child(_body_root)

	_mount_sprite = _body_root.get_node_or_null("MountSprite") as Sprite2D
	if _mount_sprite == null:
		_mount_sprite = Sprite2D.new()
		_mount_sprite.name = "MountSprite"
		_body_root.add_child(_mount_sprite)

func _sync_mount_visual_texture() -> void:
	if _mount_sprite == null:
		return
	var data: MountData = _current_mount_data if _current_mount_data != null else get_active_mount_data()
	var target_h: float = data.visual_height_px if data != null else 195.0
	var tex: Texture2D = data.get_sprite_texture() if data != null else null
	if tex != null:
		_mount_sprite.texture = tex
		var tex_h: float = maxf(1.0, float(tex.get_height()))
		var sc: float = target_h / tex_h
		_mount_sprite.scale = Vector2(sc, sc)
		_mount_sprite.position = Vector2(6.0, -target_h * 0.5 + 8.0)
	else:
		_mount_sprite.texture = null

func _spawn_mount_dust_burst() -> void:
	if _player == null or _player.get_tree() == null or _player.get_tree().current_scene == null:
		return
	CombatVFX.spawn_footstep_dust(_player.get_tree().current_scene, _player.global_position + Vector2(-24.0, 0.0), -1.0)
	CombatVFX.spawn_footstep_dust(_player.get_tree().current_scene, _player.global_position + Vector2(24.0, 0.0), 1.0)

# ==============================================================================
# СЕРІАЛІЗАЦІЯ (Save-Ready для SaveManager та Steam Cloud)
# ==============================================================================
func to_dict() -> Dictionary:
	return {
		"unlocked_mounts": unlocked_mounts.duplicate(),
		"active_mount_id": active_mount_id,
		"is_mounted": is_mounted
	}

func from_dict(data: Dictionary) -> void:
	unlocked_mounts.clear()
	var raw_list: Variant = data.get("unlocked_mounts", [DEFAULT_MOUNT_ID])
	if raw_list is Array:
		for item_v: Variant in raw_list as Array:
			var m_id: String = str(item_v).strip_edges()
			if not m_id.is_empty() and not unlocked_mounts.has(m_id):
				unlocked_mounts.append(m_id)
	if unlocked_mounts.is_empty():
		unlocked_mounts.append(DEFAULT_MOUNT_ID)

	var saved_active: String = str(data.get("active_mount_id", DEFAULT_MOUNT_ID)).strip_edges()
	active_mount_id = saved_active if unlocked_mounts.has(saved_active) else unlocked_mounts[0]
	_current_mount_data = get_active_mount_data()

	var want_mounted: bool = bool(data.get("is_mounted", false))
	if want_mounted and _player != null and not _player.is_dead:
		is_mounted = true
		_apply_stat_modifiers()
		_ensure_visual_nodes()
		_sync_mount_visual_texture()
		_apply_mounted_state_visuals(true)
	else:
		is_mounted = false
		_remove_stat_modifiers()
		_apply_mounted_state_visuals(true)
	mount_state_changed.emit(is_mounted, active_mount_id)
