extends Node

@export var slot_attente: ColorRect
@export var file_voitures: Array[Node2D] = []

var voitures_en_attente: Array[Node2D] = []
var position_stockage_gauche = Vector2(-200, 449) # Position de base pour la file

func _ready():
	if slot_attente:
		slot_attente.slot_libere.connect(_on_slot_attente_libere)
	
	# Initialisation de la file avec les voitures passées en export
	voitures_en_attente = file_voitures.duplicate()
	
	# Positionner les voitures en file indienne à gauche
	_reorganiser_file(false) 
	
	# Faire avancer la première voiture si le slot est libre au démarrage
	await get_tree().create_timer(0.5).timeout
	if slot_attente and not slot_attente.occupe:
		_avancer_prochaine_voiture()

func _on_slot_attente_libere(slot):
	if slot == slot_attente:
		# Attendre un peu que la voiture précédente soit loin
		await get_tree().create_timer(1.5).timeout
		_avancer_prochaine_voiture()

func _avancer_prochaine_voiture():
	if voitures_en_attente.size() > 0:
		var voiture = voitures_en_attente.pop_front()
		print("[QUEUE] La prochaine voiture avance : ", voiture.name)
		
		var marker = slot_attente.get_node_or_null("Marker2D")
		if marker:
			var target_pos = marker.global_position
			var tween = create_tween()
			tween.tween_property(voiture, "global_position", target_pos, 1.5).set_trans(Tween.TRANS_SINE)
			
			# Réorganiser le reste de la file
			_reorganiser_file(true)

func _reorganiser_file(animated: bool):
	for i in range(voitures_en_attente.size()):
		var voiture = voitures_en_attente[i]
		# On décale de 250 pixels vers la gauche pour chaque voiture
		var target_pos = position_stockage_gauche - Vector2(250 * (i + 1), 0)
		
		if animated:
			var tween = create_tween()
			tween.tween_property(voiture, "global_position", target_pos, 1.0).set_trans(Tween.TRANS_SINE)
		else:
			voiture.global_position = target_pos
