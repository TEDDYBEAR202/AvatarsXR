extends Label3D
## name_label.gd
## Script simple para el NameLabel dentro de cada avatar
## NO usa PlayerData ni busca cámara
## El MultiplayerSceneBase es quien controla el texto y visibilidad

func _ready() -> void:
	# Configurar apariencia
	font_size = 64
	outline_size = 8
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	# Empieza oculto y vacío
	# _share_name en MultiplayerSceneBase lo activa cuando recibe el nombre por red
	visible = false
	text = ""
