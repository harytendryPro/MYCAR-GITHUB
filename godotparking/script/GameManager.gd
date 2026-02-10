extends Node

# =============================================================================
# GAME MANAGER - Gestion dynamique des voitures depuis Firestore
# Avec RESTAURATION au démarrage (persistance via BDD)
# =============================================================================

@export var slot_attente: ColorRect
@export var slot_reparation1: ColorRect
@export var slot_reparation2: ColorRect
@export var slot_reparation3: ColorRect
@export var slot_sortie: ColorRect

# Anciens exports pour compatibilité (seront ignorés)
@export var file_voitures: Array[Node2D] = []

# Scène voiture à instancier
var voiture_scene: PackedScene = preload("res://voiture.tscn")

# Firestore Manager (créé dynamiquement)
var firestore_manager: Node = null

# File d'attente : DONNÉES seulement (pas de nodes visuels)
# Les voitures en file n'existent PAS visuellement — elles sont juste des Dictionary
var file_attente_data: Array = []  # Array de Dictionary (panne data)
var pannes_connues: Dictionary = {}  # id_panne -> true (pour éviter les doublons)

# La voiture actuellement sur le slot d'attente (la seule visible)
var voiture_sur_slot_attente: Node2D = null

# Verrou pour empêcher les appels concurrents à _essayer_avancer()
var _en_cours_avancement: bool = false

# Polling : intervalle de rafraîchissement (en secondes)
const POLL_INTERVAL = 8.0
var poll_timer: Timer = null

# Flag : la restauration initiale est-elle terminée ?
var restoration_done: bool = false

func _ready():
	# Supprimer les voitures statiques placées manuellement dans la scène
	_remove_static_cars()
	
	# Connecter le signal du slot d'attente
	if slot_attente:
		slot_attente.slot_libere.connect(_on_slot_attente_libere)
		print("[GAME] Slot d'attente connecté : ", slot_attente.name)
	else:
		push_warning("[GAME] AUCUN slot d'attente assigné !")
	
	# Créer et configurer le FirestoreManager
	_setup_firestore()
	
	# === ÉTAPE 1 : RESTAURATION depuis la BDD ===
	# On charge TOUTES les pannes actives pour replacer les voitures
	await get_tree().create_timer(1.0).timeout
	print("[GAME] === RESTAURATION : chargement de l'état sauvegardé ===")
	firestore_manager.get_all_active_pannes()

func _remove_static_cars():
	for voiture_path in file_voitures:
		if voiture_path and is_instance_valid(voiture_path):
			print("[GAME] Suppression voiture statique : ", voiture_path.name)
			voiture_path.queue_free()
	file_voitures.clear()

func _setup_firestore():
	var FirestoreScript = load("res://script/FirestoreManager.gd")
	firestore_manager = Node.new()
	firestore_manager.set_script(FirestoreScript)
	firestore_manager.name = "FirestoreManagerGame"
	add_child(firestore_manager)
	
	firestore_manager.pannes_loaded.connect(_on_pannes_from_firestore)
	firestore_manager.all_pannes_loaded.connect(_on_restoration_data)
	firestore_manager.error_occurred.connect(_on_firestore_error)
	firestore_manager.panne_status_updated.connect(_on_panne_status_updated)
	
	print("[GAME] FirestoreManager créé")

func _start_polling():
	if poll_timer:
		return  # Déjà démarré
	poll_timer = Timer.new()
	poll_timer.wait_time = POLL_INTERVAL
	poll_timer.autostart = true
	poll_timer.timeout.connect(_fetch_pannes)
	add_child(poll_timer)
	print("[GAME] Polling démarré (toutes les ", POLL_INTERVAL, "s)")

func _fetch_pannes():
	if firestore_manager:
		firestore_manager.get_pannes_en_attente()

# =============================================================================
# RESTAURATION AU DÉMARRAGE
# =============================================================================

func _on_restoration_data(pannes_by_status: Dictionary):
	print("[GAME] === DONNÉES DE RESTAURATION REÇUES ===")
	
	var en_cours: Array = pannes_by_status.get("En cours de traitement", [])
	var repare: Array = pannes_by_status.get("Réparé", [])
	var en_attente: Array = pannes_by_status.get("En file d'attente", [])
	
	print("[GAME] En cours de traitement : ", en_cours.size())
	print("[GAME] Réparé : ", repare.size())
	print("[GAME] En file d'attente : ", en_attente.size())
	
	# 1) Placer les voitures "En cours de traitement" sur les slots de réparation
	var slots_reparation = []
	if slot_reparation1:
		slots_reparation.append(slot_reparation1)
		print("[GAME] Slot réparation 1 disponible : ", slot_reparation1.name)
	if slot_reparation2:
		slots_reparation.append(slot_reparation2)
		print("[GAME] Slot réparation 2 disponible : ", slot_reparation2.name)
	if slot_reparation3:
		slots_reparation.append(slot_reparation3)
		print("[GAME] Slot réparation 3 disponible : ", slot_reparation3.name)
	else:
		print("[GAME] ATTENTION : slot_reparation3 est NULL !")
	
	print("[GAME] Total slots réparation : ", slots_reparation.size())
	
	for i in range(en_cours.size()):
		if i < slots_reparation.size():
			var panne = en_cours[i]
			var slot = slots_reparation[i]
			_place_voiture_on_slot(panne, slot, false)
			print("[GAME] Restauré sur réparation: ", panne.get("immatriculation", "?"), " -> ", slot.name)
		else:
			# Plus de slots de réparation dispo, remettre en file d'attente
			en_attente.insert(0, en_cours[i])
			print("[GAME] Slot réparation plein, remis en file: ", en_cours[i].get("immatriculation", "?"))
	
	# 2) Placer les voitures "Réparé" sur le slot de sortie (1 seule à la fois)
	if repare.size() > 0 and slot_sortie:
		var panne_sortie = repare[0]
		_place_voiture_on_slot(panne_sortie, slot_sortie, true)
		print("[GAME] Restauré sur sortie: ", panne_sortie.get("immatriculation", "?"))
		
		# Si d'autres voitures sont "Réparé" mais le slot est pris,
		# elles resteront en BDD et apparaîtront quand le slot se libère
		# (géré par le flux normal)
		for j in range(1, repare.size()):
			print("[GAME] Voiture Réparé en attente de sortie: ", repare[j].get("immatriculation", "?"))
			pannes_connues[repare[j].get("id", "")] = null  # Marquer comme connue sans spawn
	
	# 3) Les voitures "En file d'attente" -> stockées comme DATA (pas de node visible)
	for panne in en_attente:
		var pid = panne.get("id", "")
		if pid != "" and not pannes_connues.has(pid):
			file_attente_data.append(panne)
			pannes_connues[pid] = true
			print("[GAME] File attente (data) : ", panne.get("immatriculation", "?"))
	
	# Restauration terminée, démarrer le polling normal
	restoration_done = true
	print("[GAME] === RESTAURATION TERMINÉE ===")
	print("[GAME] File d'attente : ", file_attente_data.size(), " voiture(s) en data")
	
	# Court délai puis avancer la première voiture si le slot attente est libre
	await get_tree().create_timer(0.5).timeout
	_essayer_avancer()
	
	# Démarrer le polling pour les nouvelles pannes
	_start_polling()

func _place_voiture_on_slot(panne: Dictionary, slot: ColorRect, is_reparee: bool):
	var pid = panne.get("id", "")
	if pid == "" or pannes_connues.has(pid):
		return
	
	# Instancier la voiture
	var voiture_node = voiture_scene.instantiate()
	voiture_node.name = "voiture_" + pid.substr(0, 8)
	
	# Positionner sur le Marker2D du slot
	get_parent().add_child(voiture_node)
	
	await get_tree().process_frame
	
	# Configurer les données
	if voiture_node.has_method("setup_from_panne"):
		voiture_node.setup_from_panne(panne)
	
	# Appliquer la texture réparée si nécessaire
	if is_reparee and voiture_node.has_method("set_reparee"):
		voiture_node.set_reparee(true)
	
	# Positionner sur le marker du slot
	var marker = slot.get_node_or_null("Marker2D")
	if marker:
		voiture_node.global_position = marker.global_position
	else:
		voiture_node.global_position = slot.global_position + (slot.size / 2)
	
	# Marquer le slot comme occupé
	slot.voiture_actuelle = voiture_node
	slot.occupe = true
	
	# Pour les slots de réparation restaurés, les détails ne sont PAS encore chargés
	# Le garagiste pourra cliquer pour voir/reprendre les réparations
	if not is_reparee:
		slot.reparation_terminee = false
		slot.en_cours_de_reparation = false
		slot.details_panne = []
		slot.details_loaded = false
	else:
		slot.reparation_terminee = true
		slot.en_cours_de_reparation = false
	
	# Enregistrer comme connue
	pannes_connues[pid] = true

# =============================================================================
# RÉCEPTION DES PANNES (polling normal, après restauration)
# =============================================================================

func _on_pannes_from_firestore(pannes: Array):
	if not restoration_done:
		return  # Ignorer pendant la restauration
	
	var count_new = 0
	for panne in pannes:
		var pid = panne.get("id", "")
		if pid != "" and not pannes_connues.has(pid):
			file_attente_data.append(panne)
			pannes_connues[pid] = true
			count_new += 1
			print("[GAME] Nouvelle panne en file (data) : ", panne.get("immatriculation", "???"))
	
	if count_new > 0:
		print("[GAME] ", count_new, " nouvelles pannes ajoutées à la file")
		_essayer_avancer()

func _on_firestore_error(msg: String):
	print("[GAME] Erreur Firestore : ", msg)

func _on_panne_status_updated(panne_id: String, new_status: String):
	print("[GAME] Panne ", panne_id, " -> status: ", new_status)

# =============================================================================
# GESTION DE LA FILE D'ATTENTE — UNE SEULE VOITURE VISIBLE À LA FOIS
# =============================================================================
# Les voitures en file sont des DONNÉES (Dictionary) stockées dans file_attente_data.
# Aucune node visuelle n'est créée tant que la voiture n'est pas la #1.
# Quand le slot d'attente est libre, on instancie LA voiture #1 et on l'anime.
# =============================================================================

func _on_slot_attente_libere(slot):
	if slot == slot_attente:
		print("[GAME] Slot d'attente libéré !")
		voiture_sur_slot_attente = null
		# Attendre un peu puis essayer d'avancer la prochaine
		await get_tree().create_timer(1.0).timeout
		_essayer_avancer()

func _essayer_avancer():
	# Verrou : empêcher les appels concurrents (await crée des fenêtres de race condition)
	if _en_cours_avancement:
		return
	
	# Si le slot d'attente est occupé, ne rien faire
	if slot_attente and slot_attente.occupe:
		print("[GAME] Slot attente occupé, on attend")
		return
	
	# Si il y a déjà une voiture visuelle sur le slot, ne rien faire
	if voiture_sur_slot_attente and is_instance_valid(voiture_sur_slot_attente):
		print("[GAME] Voiture encore présente sur slot attente, on attend")
		return
	
	# Si pas de données en attente, rien à faire
	if file_attente_data.is_empty():
		print("[GAME] Plus aucune panne en file d'attente")
		return
	
	_en_cours_avancement = true
	
	# Prendre la #1 (la plus ancienne)
	var panne_data = file_attente_data.pop_front()
	var pid = panne_data.get("id", "")
	var immat = panne_data.get("immatriculation", "???")
	
	print("[GAME] >>> Avancement panne #1 : ", immat, " (", pid, ")")
	
	# VERROUILLER le slot IMMÉDIATEMENT (avant le tween !)
	slot_attente.occupe = true
	
	# Créer la voiture MAINTENANT (elle n'existait pas visuellement avant)
	var voiture_node = voiture_scene.instantiate()
	voiture_node.name = "voiture_" + pid.substr(0, 8)
	
	# Position de départ : hors écran à gauche
	voiture_node.position = Vector2(-300, 449)
	get_parent().add_child(voiture_node)
	
	await get_tree().process_frame
	
	if voiture_node.has_method("setup_from_panne"):
		voiture_node.setup_from_panne(panne_data)
	
	# Référencer comme voiture sur le slot
	voiture_sur_slot_attente = voiture_node
	slot_attente.voiture_actuelle = voiture_node
	
	# Animer vers le Marker2D du slot d'attente
	var marker = slot_attente.get_node_or_null("Marker2D")
	if marker:
		var target_pos = marker.global_position
		var tween = create_tween()
		tween.tween_property(voiture_node, "global_position", target_pos, 1.5).set_trans(Tween.TRANS_SINE)
		await tween.finished
	
	print("[GAME] Voiture ", immat, " est sur le slot d'attente (file restante: ", file_attente_data.size(), ")")
	_en_cours_avancement = false

# =============================================================================
# API PUBLIQUE : Appelée par les slots pour mettre à jour Firestore
# =============================================================================

func update_panne_status_in_db(voiture_node: Node, new_status: String):
	if voiture_node and voiture_node.has_method("setup_from_panne"):
		var pid = voiture_node.panne_id
		if pid != "" and firestore_manager:
			firestore_manager.update_panne_status(pid, new_status)
			print("[GAME] Mise à jour BDD : panne ", pid, " -> ", new_status)

# Appelée par SlotSortie quand la voiture est rendue au client
func on_voiture_rendue(voiture_node: Node):
	if voiture_node:
		var pid = voiture_node.panne_id if voiture_node.has_method("setup_from_panne") else ""
		if pid != "":
			pannes_connues.erase(pid)
			# Le status "Réparé" + l'event sont déjà gérés par _update_panne_status_repare()
			# On ne fait PAS de doublon ici
		print("[GAME] Voiture rendue : ", voiture_node.name)
