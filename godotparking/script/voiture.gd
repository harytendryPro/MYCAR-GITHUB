extends Area2D

# On définit un nom de classe pour que le slot puisse la reconnaître facilement
class_name Voiture

@export var reparee: bool = false

# Chemins des images
const IMG_DETRUIT = "res://IMAGE/voiture/voitureDetruit.png"
const IMG_REPARER = "res://IMAGE/voiture/voitureReparer.png"

func _ready():
	# Au démarrage, on s'assure d'être en état "détruit" par défaut
	appliquer_texture(IMG_DETRUIT)

func set_reparee(etat: bool):
	reparee = etat
	if reparee:
		appliquer_texture(IMG_REPARER)
		print("[VOITURE] L'image passe en REPARER")
	else:
		appliquer_texture(IMG_DETRUIT)

func appliquer_texture(chemin: String):
	var sprite = get_node_or_null("Sprite2D")
	if sprite:
		sprite.texture = load(chemin)
	else:
		print("[VOITURE] ERREUR : Impossible de trouver le Sprite2D sur ", name)
