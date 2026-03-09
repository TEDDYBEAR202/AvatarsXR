class_name MultiplayerSceneBase
extends XRToolsSceneBase

# Local avatar
var _avatar : XRAvatarBase

# Dictionary of peers to their MALE avatar
var _peers_male := {}

# Dictionary of peers to their FEMALE avatar
var _peers_female := {}

# Dictionary of peers to active avatar (el que se muestra)
var _peers := {}


func scene_loaded(user_data = null):
	super(user_data)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	_avatar = _add_avatar_pair(multiplayer.get_unique_id())
	_peer_entering_zone.rpc_id(1, multiplayer.get_unique_id())
	await get_tree().create_timer(0.5).timeout
	_share_player_info.rpc(multiplayer.get_unique_id(), PlayerData.player_name, PlayerData.avatar_scene)


func scene_pre_exiting(user_data = null):
	super(user_data)
	if _avatar:
		for p in _peers:
			_avatar.set_visibility_for(p, false)
	_peer_exiting_zone.rpc_id(1, multiplayer.get_unique_id())


@rpc("any_peer", "call_local", "reliable")
func _peer_entering_zone(p_peer : int) -> void:
	if p_peer != 1:
		_peers_in_zone.rpc_id(p_peer, _peers.keys())
	for p in _peers:
		_peer_entered_zone.rpc_id(p, p_peer)


@rpc("authority", "call_remote", "reliable")
func _peers_in_zone(p_peers_in_zone) -> void:
	for p : int in p_peers_in_zone:
		_add_avatar_pair(p)
		_avatar.set_visibility_for(p, true)


@rpc("authority", "call_local", "reliable")
func _peer_entered_zone(p_peer : int) -> void:
	if p_peer != multiplayer.get_unique_id():
		_avatar.set_visibility_for(p_peer, true)
	_add_avatar_pair(p_peer)
	await get_tree().create_timer(0.3).timeout
	_share_player_info.rpc_id(p_peer, multiplayer.get_unique_id(), PlayerData.player_name, PlayerData.avatar_scene)


@rpc("any_peer", "call_local", "reliable")
func _peer_exiting_zone(p_peer : int) -> void:
	for p in _peers:
		_peer_exited_zone.rpc_id(p, p_peer)


@rpc("authority", "call_local", "reliable")
func _peer_exited_zone(p_peer : int) -> void:
	_avatar.set_visibility_for(p_peer, false)
	_remove_avatar_pair(p_peer)


func _on_peer_disconnected(p_peer : int) -> void:
	if not _peers.has(p_peer):
		return
	_avatar.set_visibility_for(p_peer, false)
	_remove_avatar_pair(p_peer)


# === SISTEMA DE NOMBRES Y AVATAR ===
@rpc("any_peer", "call_local", "reliable")
func _share_player_info(peer_id: int, nombre: String, avatar_path: String) -> void:
	print("📛 Info de peer %d: nombre=%s avatar=%s" % [peer_id, nombre, avatar_path])

	# Activar el avatar correcto para este peer
	_switch_avatar(peer_id, avatar_path)

	# Poner nombre en el avatar activo
	var active = _peers.get(peer_id)
	if not active:
		return
	var label = active.get_node_or_null("NameLabel")
	if label:
		label.text = nombre
		label.visible = (peer_id != multiplayer.get_unique_id())


# Muestra el avatar correcto y oculta el otro
func _switch_avatar(peer_id: int, avatar_path: String) -> void:
	var is_female = avatar_path == "res://extrAvatars/female/female_avatar.tscn"

	var male_av : XRAvatarBase = _peers_male.get(peer_id)
	var female_av : XRAvatarBase = _peers_female.get(peer_id)

	if not male_av or not female_av:
		return

	if is_female:
		male_av.visible = false
		female_av.visible = true
		_peers[peer_id] = female_av
	else:
		female_av.visible = false
		male_av.visible = true
		_peers[peer_id] = male_av

	# Si es el avatar local, reconectar el driver
	if peer_id == multiplayer.get_unique_id():
		_avatar = _peers[peer_id]
		$XROrigin3D/PlayerBodyAvatar.avatar = _avatar


# Crea el par de avatares (male + female) para un peer
func _add_avatar_pair(p_peer: int) -> XRAvatarBase:
	# Si ya existe, devolver el activo
	if _peers.has(p_peer):
		return _peers[p_peer]

	# Instanciar avatar masculino
	var male_scene = load("res://extrAvatars/male/boy.tscn")
	var male_inst : XRAvatarBase = male_scene.instantiate()
	male_inst.name = str(p_peer)
	male_inst.set_multiplayer_authority(p_peer)
	$Avatars.add_child(male_inst)
	_peers_male[p_peer] = male_inst

	# Instanciar avatar femenino con nombre diferente para no colisionar
	var female_scene = load("res://extrAvatars/female/female_avatar.tscn")
	var female_inst : XRAvatarBase = female_scene.instantiate()
	female_inst.name = str(p_peer) + "_f"
	female_inst.set_multiplayer_authority(p_peer)
	$Avatars.add_child(female_inst)
	_peers_female[p_peer] = female_inst

	# Por defecto mostrar masculino y ocultar femenino
	female_inst.visible = false
	_peers[p_peer] = male_inst

	# Si es el avatar local conectar el driver
	if male_inst.is_multiplayer_authority():
		# Conectar el que corresponde según PlayerData
		var is_female = PlayerData.avatar_scene == "res://extrAvatars/female/female_avatar.tscn"
		if is_female:
			male_inst.visible = false
			female_inst.visible = true
			_peers[p_peer] = female_inst
			_avatar = female_inst
		else:
			_avatar = male_inst
		$XROrigin3D/PlayerBodyAvatar.avatar = _peers[p_peer]

	return _peers[p_peer]


func _remove_avatar_pair(p_peer: int) -> void:
	var male_av = _peers_male.get(p_peer)
	var female_av = _peers_female.get(p_peer)
	if male_av:
		_peers_male.erase(p_peer)
		male_av.queue_free()
	if female_av:
		_peers_female.erase(p_peer)
		female_av.queue_free()
	_peers.erase(p_peer)


func _create_avatar(_peer: int) -> XRAvatarBase:
	return null
