extends ColorRect

signal slot_libere(slot)

@export_enum("Attente", "Reparation", "Sortie") var type_slot: String = "Attente"
@export var suivant: ColorRect 
@export var reparation1: ColorRect
@export var reparation2: ColorRect
@export var temps_reparation: float = 3.0

var occupe: bool = false
var voiture_actuelle: Node2D = null
var en_cours_de_reparation: bool = false
var reparation_terminee: bool = false

func _ready():
	if has_node("Area2D"):
		var area = $Area2D
		area.body_entered.connect(_on_body_entered)
		area.area_entered.connect(_on_area_entered)
		
		await get_tree().create_timer(0.1).timeout
		for body in area.get_overlapping_bodies():
			_on_body_entered(body)
		for a in area.get_overlapping_areas():
			_on_area_entered(a)
	
	# Si on a un slot suivant, on écoute quand il se libère
	if suivant:
		suivant.slot_libere.connect(_on_suivant_libere)

func _on_area_entered(area):
	if "voiture" in area.name.to_lower():
		voiture_actuelle = area
		occupe = true
		reparation_terminee = false # Nouvelle voiture = nouvelle réparation à faire
		print("[INFO] Voiture détectée sur ", name, " : ", area.name)
		
		if type_slot == "Sortie":
			print("[INFO] Voiture prête à être rendue sur ", name)

func _on_body_entered(body):
	if body.name == "Node2D" or body.name == "GARAGISTE":
		var centre_slot = global_position + (size / 2)
		if type_slot == "Attente":
			check_for_car()
			if occupe:
				show_attente_popup("Slot d'attente\nEnvoyer vers :", centre_slot)
			else:
				show_popup("Le slot est vide", centre_slot)
		elif type_slot == "Reparation":
			if occupe and not en_cours_de_reparation and not reparation_terminee:
				show_reparation_popup(centre_slot)
			elif reparation_terminee:
				show_popup("Déjà réparé ! En attente de sortie...", centre_slot)
				_auto_move_to_exit() # On réessaye de sortir au cas où
			elif en_cours_de_reparation:
				show_popup("Réparation en cours...", centre_slot)
			else:
				show_popup("En attente d'un véhicule", centre_slot)
		elif type_slot == "Sortie":
			if occupe:
				show_rendre_popup(centre_slot)
			else:
				show_popup("Zone de sortie", centre_slot)
		else:
			show_popup("Slot de " + type_slot, centre_slot)

func _on_suivant_libere(_slot_qui_vient_de_se_vider):
	# Si on attendait de sortir, c'est le moment !
	if reparation_terminee and occupe and not en_cours_de_reparation:
		print("[RETRY] La sortie est libre, ", name, " tente d'envoyer sa voiture.")
		_auto_move_to_exit()

func check_for_car():
	if not occupe:
		for area in $Area2D.get_overlapping_areas():
			if "voiture" in area.name.to_lower():
				voiture_actuelle = area
				occupe = true
				return

func show_attente_popup(message: String, pos: Vector2):
	var panel = PanelContainer.new()
	var vbox = VBoxContainer.new()
	
	var header = HBoxContainer.new()
	var label = Label.new()
	label.text = message
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(label)
	
	var btn_close = Button.new()
	btn_close.text = " X "
	btn_close.pressed.connect(func(): panel.queue_free())
	header.add_child(btn_close)
	vbox.add_child(header)
	
	var btn1 = Button.new()
	btn1.text = "Slot Réparation 1"
	btn1.pressed.connect(func(): _on_dest_selected(reparation1, panel))
	vbox.add_child(btn1)
	
	var btn2 = Button.new()
	btn2.text = "Slot Réparation 2"
	btn2.pressed.connect(func(): _on_dest_selected(reparation2, panel))
	vbox.add_child(btn2)
	
	panel.add_child(vbox)
	get_parent().add_child(panel)
	panel.z_index = 100
	panel.global_position = pos - Vector2(100, 60)

func show_reparation_popup(pos: Vector2):
	var panel = PanelContainer.new()
	var vbox = VBoxContainer.new()
	
	var header = HBoxContainer.new()
	var label = Label.new()
	label.text = "Réparation"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(label)
	
	var btn_close = Button.new()
	btn_close.text = " X "
	btn_close.pressed.connect(func(): panel.queue_free())
	header.add_child(btn_close)
	vbox.add_child(header)
	
	var btn_reparer = Button.new()
	btn_reparer.text = "Réparer la voiture"
	btn_reparer.pressed.connect(func(): _start_repair_process(panel))
	vbox.add_child(btn_reparer)
	
	panel.add_child(vbox)
	get_parent().add_child(panel)
	panel.z_index = 100
	panel.global_position = pos - Vector2(75, 40)

func _start_repair_process(panel_to_close):
	panel_to_close.queue_free()
	en_cours_de_reparation = true
	
	# Création de la barre de progression
	var progress_panel = PanelContainer.new()
	var progress_bar = ProgressBar.new()
	progress_bar.custom_minimum_size = Vector2(150, 20)
	progress_bar.max_value = 1.0
	progress_bar.value = 0.0
	progress_bar.show_percentage = true
	
	progress_panel.add_child(progress_bar)
	get_parent().add_child(progress_panel)
	progress_panel.z_index = 100
	progress_panel.global_position = global_position + (size / 2) - Vector2(75, 10)
	
	# Animation de la barre
	var tween = create_tween()
	tween.tween_property(progress_bar, "value", 1.0, temps_reparation)
	
	await tween.finished
	progress_panel.queue_free()
	en_cours_de_reparation = false
	reparation_terminee = true # La voiture est prête à partir
	
	print("[DEBUG] Fin du timer - Mise à jour de l'image pour: ", voiture_actuelle.name)
	
	if voiture_actuelle:
		if voiture_actuelle.has_method("set_reparee"):
			voiture_actuelle.set_reparee(true)
		else:
			# Fallback : si le script n'est pas trouvé, on essaye de changer le Sprite directement
			var sprite = voiture_actuelle.get_node_or_null("Sprite2D")
			if sprite:
				sprite.texture = load("res://IMAGE/voiture/voitureReparer.png")
				print("[DEBUG] Image changée via fallback direct sur Sprite2D")
		
	print("[INFO] Réparation terminée sur ", name)
	
	# Tentative d'envoi vers la sortie
	_auto_move_to_exit()

func show_rendre_popup(pos: Vector2):
	var panel = PanelContainer.new()
	var vbox = VBoxContainer.new()
	
	var header = HBoxContainer.new()
	var label = Label.new()
	label.text = "Fin de service"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(label)
	
	var btn_close = Button.new()
	btn_close.text = " X "
	btn_close.pressed.connect(func(): panel.queue_free())
	header.add_child(btn_close)
	vbox.add_child(header)
	
	var btn_rendre = Button.new()
	btn_rendre.text = "Rendre"
	btn_rendre.pressed.connect(func(): _on_rendre_pressed(panel))
	vbox.add_child(btn_rendre)
	
	panel.add_child(vbox)
	get_parent().add_child(panel)
	panel.z_index = 100
	panel.global_position = pos - Vector2(50, 40)

func _on_rendre_pressed(panel_node):
	panel_node.queue_free()
	if voiture_actuelle:
		var voiture = voiture_actuelle
		voiture_actuelle = null
		occupe = false
		
		# On signale que la sortie est libre pour les slots de réparation qui attendent
		slot_libere.emit(self)
		
		# Animation de sortie vers la droite (ex: +500 pixels)
		var cible_sortie = voiture.global_position + Vector2(500, 0)
		var tween = create_tween()
		tween.tween_property(voiture, "global_position", cible_sortie, 1.5).set_trans(Tween.TRANS_SINE)
		
		# Destruction de la voiture après l'animation
		tween.finished.connect(func(): 
			if is_instance_valid(voiture):
				voiture.queue_free()
				print("[INFO] Voiture rendue et supprimée.")
		)

func _auto_move_to_exit(show_error: bool = false):
	if suivant and not suivant.occupe:
		avancer_voiture_specifique(suivant)
	elif show_error:
		show_popup("Sortie bloquée !", global_position + (size / 2))
		print("[WARN] Sortie occupée pour ", name)

func _on_dest_selected(dest, panel_node):
	if dest and voiture_actuelle and not dest.occupe:
		print("[ACTION] Bouton pressé, envoi vers ", dest.name)
		avancer_voiture_specifique(dest)
		panel_node.queue_free()
	elif not dest:
		show_popup("Erreur: Dest. non assignée", global_position)
	elif dest.occupe:
		show_popup("Slot occupé !", global_position)

func show_popup(message: String, pos: Vector2):
	var panel = PanelContainer.new()
	var label = Label.new()
	label.text = message
	panel.add_child(label)
	get_parent().add_child(panel)
	panel.z_index = 100
	panel.global_position = pos - Vector2(50, 20)
	get_tree().create_timer(1.2).timeout.connect(panel.queue_free)

func avancer_voiture_specifique(destination):
	if voiture_actuelle and destination:
		var voiture = voiture_actuelle
		var marker = destination.get_node_or_null("Marker2D")
		if not marker: return
		
		var cible = marker.global_position
		print("[MOVE] De ", voiture.global_position, " vers ", cible)
		
		voiture_actuelle = null
		occupe = false
		reparation_terminee = false # Reset l'état de réparation pour ce slot
		slot_libere.emit(self) # Signal pour prévenir le gestionnaire de file
		destination.voiture_actuelle = voiture
		destination.occupe = true
		
		var tween = create_tween()
		tween.tween_property(voiture, "global_position", cible, 0.8).set_trans(Tween.TRANS_SINE)

func avancer_voiture():
	if suivant:
		avancer_voiture_specifique(suivant)
