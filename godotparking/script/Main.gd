extends Control

func _ready():
	# Connexion du bouton quitter (s'il existe)
	var btn = get_node_or_null("CanvasLayerUI/BtnQuitter")
	if btn:
		btn.pressed.connect(func(): get_tree().quit())
