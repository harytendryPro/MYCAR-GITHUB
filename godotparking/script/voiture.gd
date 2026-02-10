extends Area2D

# On définit un nom de classe pour que le slot puisse la reconnaître facilement
class_name Voiture

@export var reparee: bool = false

# Données de la panne associée (remplies par GameManager)
var panne_data: Dictionary = {}
var panne_id: String = ""
var immatriculation: String = ""

# Chemins des images
const IMG_DETRUIT = "res://IMAGE/voiture/voitureDetruit.png"
const IMG_REPARER = "res://IMAGE/voiture/voitureReparer.png"

func _ready():
	appliquer_texture(IMG_DETRUIT)

# Initialise la voiture avec les données d'une panne Firestore
func setup_from_panne(data: Dictionary):
	panne_data = data
	panne_id = data.get("id", "")
	immatriculation = data.get("immatriculation", "???")
	
	# Créer/mettre à jour le label d'immatriculation au-dessus de la voiture
	_setup_immatriculation_label()
	
	print("[VOITURE] Configurée : ", immatriculation, " (panne: ", panne_id, ")")

func _setup_immatriculation_label():
	# Supprimer l'ancien label s'il existe
	var old_label = get_node_or_null("ImmatLabel")
	if old_label:
		old_label.queue_free()
	
	# Panel de fond pour le label
	var panel = PanelContainer.new()
	panel.name = "ImmatLabel"
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color("1a1a2e")
	style.border_width_bottom = 1
	style.border_width_top = 1
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_color = Color("f39c12")
	style.corner_radius_top_left = 3
	style.corner_radius_top_right = 3
	style.corner_radius_bottom_left = 3
	style.corner_radius_bottom_right = 3
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	panel.add_theme_stylebox_override("panel", style)
	
	var label = Label.new()
	label.text = immatriculation
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color("ecf0f1"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	panel.add_child(label)
	add_child(panel)
	
	# Positionner au-dessus du sprite
	panel.position = Vector2(-40, -55)

func set_reparee(etat: bool):
	reparee = etat
	if reparee:
		appliquer_texture(IMG_REPARER)
		print("[VOITURE] ", immatriculation, " -> RÉPARÉE")
	else:
		appliquer_texture(IMG_DETRUIT)

func appliquer_texture(chemin: String):
	var sprite = get_node_or_null("Sprite2D")
	if sprite:
		sprite.texture = load(chemin)
	else:
		print("[VOITURE] ERREUR : Impossible de trouver le Sprite2D sur ", name)

