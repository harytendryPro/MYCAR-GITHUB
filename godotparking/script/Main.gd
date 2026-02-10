extends Control

@onready var music = $AudioStreamPlayer

func _ready():
	music.stream.loop = true
	# Lancer la musique
	if music:
		music.play()
	
	# Connexion du bouton quitter
	var btn = get_node_or_null("CanvasLayerUI/BtnQuitter")
	if btn:
		btn.pressed.connect(func(): get_tree().quit())
