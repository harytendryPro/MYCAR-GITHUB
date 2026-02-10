extends Node

# =============================================================================
# FIRESTORE MANAGER - Connexion à Firebase Firestore via API REST
# =============================================================================
# 
# STRUCTURE DE LA BASE DE DONNÉES FIRESTORE:
# 
# 📁 users
#    └── {uid} : contact, createdAt, email, username
#
# 📁 voitures  
#    └── {id} : marque, modele, immatriculation, created_at, id_user, en_reparation
#
# 📁 types_panne
#    └── {id} : nom, description, dureeReparationParSeconde, prix_reparation, created_at
#
# 📁 pannes
#    └── {id} : createdAt, id_user, id_voiture, status
#               status: 'En file d'attente' | 'En cours de traitement' | 'Réparé' | 'payer'
#
# 📁 pannes_detaille
#    └── {id} : id_pannes, status, id_typePanne
#               status: 'en panne' | 'Réparé'
#
# =============================================================================

class_name FirestoreManager

# Configuration Firebase (depuis ton appli mobile)
const PROJECT_ID = "applimobile-mycar"
const API_KEY = "AIzaSyB5y46jMVplbYBrw1m2ATrliqA_QBR8E5s"

# Status possibles pour les pannes
enum PanneStatus {
	EN_FILE_ATTENTE,
	EN_COURS_TRAITEMENT,
	REPARE,
	PAYER
}

const STATUS_STRINGS = {
	PanneStatus.EN_FILE_ATTENTE: "En file d'attente",
	PanneStatus.EN_COURS_TRAITEMENT: "En cours de traitement",
	PanneStatus.REPARE: "Réparé",
	PanneStatus.PAYER: "payer"
}

# Signaux pour communiquer avec le reste du jeu
signal pannes_loaded(pannes: Array)
signal all_pannes_loaded(pannes_by_status: Dictionary)
signal pannes_detaille_loaded(panne_id: String, details: Array)
signal error_occurred(message: String)
signal panne_status_updated(panne_id: String, new_status: String)
signal panne_status_checked(panne_id: String, current_status: String)

# Variables internes - Cache
var voitures_cache: Dictionary = {}
var types_panne_cache: Dictionary = {}
var users_cache: Dictionary = {}
var pannes_detaille_cache: Dictionary = {}

# Variables pour gérer les requêtes asynchrones
var pending_requests: Dictionary = {}

func _ready():
	print("[FIRESTORE] Manager initialisé - Projet: ", PROJECT_ID)

# =============================================================================
# FONCTION PRINCIPALE : Récupérer les pannes "En file d'attente" avec détails
# =============================================================================
func get_pannes_en_attente():
	print("[FIRESTORE] Récupération des pannes en attente...")
	
	# Méthode GET simple : récupérer tous les documents puis filtrer côté client
	# Plus fiable car ne nécessite pas d'index Firestore
	var url = "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents/pannes?key=%s" % [PROJECT_ID, API_KEY]
	
	var request = HTTPRequest.new()
	add_child(request)
	request.request_completed.connect(_on_pannes_received.bind(request))
	
	var error = request.request(url)
	if error != OK:
		error_occurred.emit("Erreur lors de la requête: " + str(error))
		print("[FIRESTORE] ERREUR requête: ", error)

# =============================================================================
# RÉCUPÉRER TOUTES LES PANNES ACTIVES (pour la restauration au démarrage)
# Retourne les pannes groupées par status :
#   "En file d'attente", "En cours de traitement", "Réparé"
# =============================================================================
func get_all_active_pannes():
	print("[FIRESTORE] Récupération de TOUTES les pannes actives (restauration)...")
	var url = "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents/pannes?key=%s" % [PROJECT_ID, API_KEY]
	
	var request = HTTPRequest.new()
	add_child(request)
	request.request_completed.connect(_on_all_pannes_received.bind(request))
	
	var err = request.request(url)
	if err != OK:
		error_occurred.emit("Erreur requête all_pannes: " + str(err))

func _on_all_pannes_received(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, request: HTTPRequest):
	request.queue_free()
	
	if response_code != 200:
		error_occurred.emit("Erreur HTTP all_pannes: " + str(response_code))
		return
	
	var json = JSON.parse_string(body.get_string_from_utf8())
	if json == null:
		error_occurred.emit("Erreur parsing JSON all_pannes")
		return
	
	var all_pannes: Array = []
	if json is Dictionary and json.has("documents"):
		for doc in json["documents"]:
			var panne = _parse_firestore_document(doc)
			var status = panne.get("status", "")
			# On ne prend que les pannes actives (pas "payer")
			if status in ["En file d'attente", "En cours de traitement", "Réparé"]:
				all_pannes.append(panne)
	
	# Trier par date CROISSANTE (plus ancien en premier)
	all_pannes.sort_custom(func(a, b):
		var date_a = str(a.get("createdAt", "1970-01-01"))
		var date_b = str(b.get("createdAt", "1970-01-01"))
		return date_a < date_b
	)
	
	print("[FIRESTORE] Pannes actives trouvées: ", all_pannes.size())
	
	# Collecter les voitures à charger
	var voiture_ids: Array = []
	for panne in all_pannes:
		var id_v = panne.get("id_voiture", "")
		if id_v != "" and id_v not in voiture_ids:
			voiture_ids.append(id_v)
	
	# Stocker pour le chargement des voitures
	pending_requests["all_pannes"] = all_pannes
	pending_requests["all_voitures_ids"] = voiture_ids
	pending_requests["all_voitures_loaded"] = 0
	
	if voiture_ids.size() > 0:
		for id_v in voiture_ids:
			_fetch_voiture_for_all(id_v)
	else:
		_finalize_all_pannes()

func _fetch_voiture_for_all(id_voiture: String):
	# Utilise le cache si déjà chargé
	if voitures_cache.has(id_voiture):
		pending_requests["all_voitures_loaded"] = pending_requests.get("all_voitures_loaded", 0) + 1
		if pending_requests.has("all_voitures_ids") and pending_requests["all_voitures_loaded"] >= pending_requests["all_voitures_ids"].size():
			_finalize_all_pannes()
		return
	
	var url = "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents/voitures/%s?key=%s" % [PROJECT_ID, id_voiture, API_KEY]
	var request = HTTPRequest.new()
	add_child(request)
	request.request_completed.connect(_on_voiture_for_all_received.bind(request, id_voiture))
	request.request(url)

func _on_voiture_for_all_received(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, request: HTTPRequest, id_voiture: String):
	request.queue_free()
	
	if response_code == 200:
		var json = JSON.parse_string(body.get_string_from_utf8())
		if json:
			voitures_cache[id_voiture] = _parse_firestore_document(json)
	else:
		voitures_cache[id_voiture] = {"immatriculation": "N/A", "modele": "N/A", "marque": "N/A", "en_reparation": false}
	
	pending_requests["all_voitures_loaded"] = pending_requests.get("all_voitures_loaded", 0) + 1
	if pending_requests.has("all_voitures_ids") and pending_requests["all_voitures_loaded"] >= pending_requests["all_voitures_ids"].size():
		_finalize_all_pannes()

func _finalize_all_pannes():
	var all_pannes = pending_requests.get("all_pannes", [])
	var grouped: Dictionary = {
		"En file d'attente": [],
		"En cours de traitement": [],
		"Réparé": []
	}
	
	for panne in all_pannes:
		var id_voiture = panne.get("id_voiture", "")
		var voiture = voitures_cache.get(id_voiture, {})
		var enriched = {
			"id": panne.get("id", ""),
			"id_voiture": id_voiture,
			"id_user": panne.get("id_user", ""),
			"immatriculation": voiture.get("immatriculation", "N/A"),
			"modele": voiture.get("modele", "N/A"),
			"marque": voiture.get("marque", "N/A"),
			"en_reparation": voiture.get("en_reparation", false),
			"createdAt": panne.get("createdAt", ""),
			"status": panne.get("status", "")
		}
		var status = panne.get("status", "")
		if grouped.has(status):
			grouped[status].append(enriched)
	
	print("[FIRESTORE] Restauration -> Attente: ", grouped["En file d'attente"].size(),
		", En cours: ", grouped["En cours de traitement"].size(),
		", Réparé: ", grouped["Réparé"].size())
	
	all_pannes_loaded.emit(grouped)
	# Nettoyer les pending_requests de la restauration
	pending_requests.erase("all_pannes")
	pending_requests.erase("all_voitures_ids")
	pending_requests.erase("all_voitures_loaded")

# =============================================================================
# CALLBACK : Réception des pannes
# =============================================================================
func _on_pannes_received(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, request: HTTPRequest):
	request.queue_free()
	
	if response_code != 200:
		var error_msg = "Erreur HTTP: " + str(response_code)
		print("[FIRESTORE] ", error_msg)
		print("[FIRESTORE] Body: ", body.get_string_from_utf8())
		error_occurred.emit(error_msg)
		return
	
	var json_string = body.get_string_from_utf8()
	print("[FIRESTORE] Réponse brute (500 premiers chars): ", json_string.substr(0, 500))
	
	var json = JSON.parse_string(json_string)
	
	if json == null:
		error_occurred.emit("Erreur parsing JSON")
		return
	
	print("[FIRESTORE] Réponse pannes reçue, parsing...")
	
	var pannes = []
	
	# Format GET /collection : retourne {"documents": [...]}
	if json is Dictionary and json.has("documents"):
		for doc in json["documents"]:
			var panne = _parse_firestore_document(doc)
			# Filtrer côté client : seulement "En file d'attente"
			var status = panne.get("status", "")
			print("[FIRESTORE] Panne trouvée - Status: '", status, "'")
			if status == "En file d'attente":
				pannes.append(panne)
	# Format runQuery : retourne [{document: {...}}, ...]
	elif json is Array:
		for item in json:
			if item.has("document"):
				var doc = item["document"]
				var panne = _parse_firestore_document(doc)
				pannes.append(panne)
	
	# Trier par date CROISSANTE (plus ancien en HAUT, plus récent en BAS)
	pannes.sort_custom(func(a, b): 
		var date_a = str(a.get("createdAt", "1970-01-01"))
		var date_b = str(b.get("createdAt", "1970-01-01"))
		return date_a < date_b  # Plus ancien en premier (haut de la liste)
	)
	
	print("[FIRESTORE] ", pannes.size(), " pannes 'En file d'attente' trouvées")
	
	if pannes.is_empty():
		pannes_loaded.emit([])
		return
	
	# Stocker les pannes et commencer à charger les données associées
	pending_requests["pannes"] = pannes
	pending_requests["voitures_ids"] = []
	pending_requests["voitures_loaded"] = 0
	
	# Collecter les IDs de voitures uniques
	for panne in pannes:
		var id_voiture = panne.get("id_voiture", "")
		if id_voiture != "" and id_voiture not in pending_requests["voitures_ids"]:
			pending_requests["voitures_ids"].append(id_voiture)
	
	print("[FIRESTORE] Voitures à charger: ", pending_requests["voitures_ids"])
	
	# Charger les voitures
	if pending_requests["voitures_ids"].size() > 0:
		for id_voiture in pending_requests["voitures_ids"]:
			_fetch_voiture(id_voiture)
	else:
		_finalize_pannes()

# =============================================================================
# Récupérer une voiture par ID
# =============================================================================
func _fetch_voiture(id_voiture: String):
	var url = "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents/voitures/%s?key=%s" % [PROJECT_ID, id_voiture, API_KEY]
	
	var request = HTTPRequest.new()
	add_child(request)
	request.request_completed.connect(_on_voiture_received.bind(request, id_voiture))
	request.request(url)

func _on_voiture_received(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, request: HTTPRequest, id_voiture: String):
	request.queue_free()
	
	if response_code == 200:
		var json = JSON.parse_string(body.get_string_from_utf8())
		if json:
			voitures_cache[id_voiture] = _parse_firestore_document(json)
			print("[FIRESTORE] Voiture chargée: ", id_voiture, " - ", voitures_cache[id_voiture].get("immatriculation", "N/A"))
	else:
		print("[FIRESTORE] Voiture non trouvée: ", id_voiture)
		voitures_cache[id_voiture] = {
			"immatriculation": "N/A", 
			"modele": "N/A", 
			"marque": "N/A",
			"en_reparation": false
		}
	
	pending_requests["voitures_loaded"] = pending_requests.get("voitures_loaded", 0) + 1
	
	# Vérifier si toutes les voitures sont chargées
	if pending_requests.has("voitures_ids") and pending_requests["voitures_loaded"] >= pending_requests["voitures_ids"].size():
		_finalize_pannes()

# =============================================================================
# Finaliser et émettre les données
# =============================================================================
func _finalize_pannes():
	var pannes = pending_requests.get("pannes", [])
	var result = []
	
	for panne in pannes:
		var id_voiture = panne.get("id_voiture", "")
		var voiture = voitures_cache.get(id_voiture, {})
		
		result.append({
			"id": panne.get("id", ""),
			"id_voiture": id_voiture,
			"id_user": panne.get("id_user", ""),
			"immatriculation": voiture.get("immatriculation", "N/A"),
			"modele": voiture.get("modele", "N/A"),
			"marque": voiture.get("marque", "N/A"),
			"en_reparation": voiture.get("en_reparation", false),
			"createdAt": panne.get("createdAt", ""),
			"status": panne.get("status", "En file d'attente")
		})
	
	print("[FIRESTORE] Données finales prêtes: ", result.size(), " entrées")
	pannes_loaded.emit(result)
	pending_requests.clear()

# =============================================================================
# Récupérer les détails d'une panne (pannes_detaille + types_panne)
# =============================================================================
func get_panne_details(panne_id: String):
	print("[FIRESTORE] Récupération des détails pour panne: ", panne_id)
	
	var query = {
		"structuredQuery": {
			"from": [{"collectionId": "pannes_detaille"}],
			"where": {
				"fieldFilter": {
					"field": {"fieldPath": "id_pannes"},
					"op": "EQUAL",
					"value": {"stringValue": panne_id}
				}
			}
		}
	}
	
	var url = "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents:runQuery?key=%s" % [PROJECT_ID, API_KEY]
	
	var headers = ["Content-Type: application/json"]
	var body = JSON.stringify(query)
	
	var request = HTTPRequest.new()
	add_child(request)
	request.request_completed.connect(_on_panne_details_received.bind(request, panne_id))
	request.request(url, headers, HTTPClient.METHOD_POST, body)

func _on_panne_details_received(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, request: HTTPRequest, panne_id: String):
	request.queue_free()
	
	if response_code != 200:
		error_occurred.emit("Erreur chargement détails: " + str(response_code))
		return
	
	var json = JSON.parse_string(body.get_string_from_utf8())
	if json == null:
		return
	
	var details = []
	var type_ids_to_fetch = []
	
	for item in json:
		if item.has("document"):
			var detail = _parse_firestore_document(item["document"])
			details.append(detail)
			var type_id = detail.get("id_typePanne", "")
			if type_id != "" and type_id not in type_ids_to_fetch and not types_panne_cache.has(type_id):
				type_ids_to_fetch.append(type_id)
	
	pannes_detaille_cache[panne_id] = details
	
	# Charger les types de panne manquants
	if type_ids_to_fetch.size() > 0:
		pending_requests["details_panne_id"] = panne_id
		pending_requests["types_to_fetch"] = type_ids_to_fetch
		pending_requests["types_loaded"] = 0
		for type_id in type_ids_to_fetch:
			_fetch_type_panne(type_id)
	else:
		_emit_panne_details(panne_id)

func _fetch_type_panne(type_id: String):
	var url = "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents/types_panne/%s?key=%s" % [PROJECT_ID, type_id, API_KEY]
	
	var request = HTTPRequest.new()
	add_child(request)
	request.request_completed.connect(_on_type_panne_received.bind(request, type_id))
	request.request(url)

func _on_type_panne_received(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, request: HTTPRequest, type_id: String):
	request.queue_free()
	
	if response_code == 200:
		var json = JSON.parse_string(body.get_string_from_utf8())
		if json:
			types_panne_cache[type_id] = _parse_firestore_document(json)
			print("[FIRESTORE] Type panne chargé: ", types_panne_cache[type_id].get("nom", "N/A"))
	else:
		types_panne_cache[type_id] = {
			"nom": "Type inconnu",
			"description": "",
			"dureeReparationParSeconde": 5,
			"prix_reparation": 0
		}
	
	pending_requests["types_loaded"] = pending_requests.get("types_loaded", 0) + 1
	
	if pending_requests.has("types_to_fetch") and pending_requests["types_loaded"] >= pending_requests["types_to_fetch"].size():
		var panne_id = pending_requests.get("details_panne_id", "")
		_emit_panne_details(panne_id)
	
func _emit_panne_details(panne_id: String):
	var details = pannes_detaille_cache.get(panne_id, [])
	var enriched_details = []
	
	for detail in details:
		var type_id = detail.get("id_typePanne", "")
		var type_panne = types_panne_cache.get(type_id, {})
		
		enriched_details.append({
			"id": detail.get("id", ""),
			"status": detail.get("status", "en panne"),
			"type_nom": type_panne.get("nom", "N/A"),
			"type_description": type_panne.get("description", ""),
			"duree_reparation": type_panne.get("dureeReparationParSeconde", 5),
			"prix": type_panne.get("prix_reparation", 0)
		})
	
	pannes_detaille_loaded.emit(panne_id, enriched_details)

# =============================================================================
# MISE À JOUR DU STATUS D'UNE PANNE
# =============================================================================
func update_panne_status(panne_id: String, new_status: String):
	print("[FIRESTORE] Mise à jour status panne ", panne_id, " -> ", new_status)
	
	var url = "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents/pannes/%s?updateMask.fieldPaths=status&key=%s" % [PROJECT_ID, panne_id, API_KEY]
	
	var data = {
		"fields": {
			"status": {"stringValue": new_status}
		}
	}
	
	var headers = ["Content-Type: application/json"]
	var body = JSON.stringify(data)
	
	var request = HTTPRequest.new()
	add_child(request)
	request.request_completed.connect(_on_status_updated.bind(request, panne_id, new_status))
	request.request(url, headers, HTTPClient.METHOD_PATCH, body)

func _on_status_updated(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, request: HTTPRequest, panne_id: String, new_status: String):
	request.queue_free()
	
	if response_code == 200:
		print("[FIRESTORE] Status mis à jour avec succès!")
		panne_status_updated.emit(panne_id, new_status)
	else:
		print("[FIRESTORE] Erreur mise à jour: ", response_code)
		print("[FIRESTORE] ", body.get_string_from_utf8())
		error_occurred.emit("Erreur mise à jour status: " + str(response_code))

# =============================================================================
# VÉRIFICATION DU STATUS ACTUEL D'UNE PANNE (polling sortie)
# =============================================================================
func check_panne_status(panne_id: String):
	if panne_id == "":
		return
	
	var url = "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents/pannes/%s?key=%s" % [PROJECT_ID, panne_id, API_KEY]
	
	var request = HTTPRequest.new()
	add_child(request)
	request.request_completed.connect(_on_panne_status_check.bind(request, panne_id))
	request.request(url)

func _on_panne_status_check(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, request: HTTPRequest, panne_id: String):
	request.queue_free()
	
	if response_code != 200:
		return
	
	var json = JSON.parse_string(body.get_string_from_utf8())
	if json == null:
		return
	
	var doc = _parse_firestore_document(json)
	var current_status = doc.get("status", "")
	
	if current_status != "":
		panne_status_checked.emit(panne_id, current_status)

# =============================================================================
# MISE À JOUR DU STATUS D'UN DÉTAIL DE PANNE (pannes_detaille)
# =============================================================================
func update_panne_detaille_status(detail_id: String, new_status: String):
	print("[FIRESTORE] Mise à jour détail ", detail_id, " -> ", new_status)
	
	var url = "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents/pannes_detaille/%s?updateMask.fieldPaths=status&key=%s" % [PROJECT_ID, detail_id, API_KEY]
	
	var data = {
		"fields": {
			"status": {"stringValue": new_status}
		}
	}
	
	var headers = ["Content-Type: application/json"]
	var body = JSON.stringify(data)
	
	var request = HTTPRequest.new()
	add_child(request)
	request.request_completed.connect(_on_detaille_status_updated.bind(request, detail_id))
	request.request(url, headers, HTTPClient.METHOD_PATCH, body)

func _on_detaille_status_updated(_result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray, request: HTTPRequest, _detail_id: String):
	request.queue_free()
	
	if response_code == 200:
		print("[FIRESTORE] Détail status mis à jour!")
	else:
		print("[FIRESTORE] Erreur: ", response_code)

# =============================================================================
# UTILITAIRES : Parser un document Firestore
# =============================================================================
func _parse_firestore_document(doc: Dictionary) -> Dictionary:
	var result = {}
	
	# Extraire l'ID du document depuis le chemin
	if doc.has("name"):
		var parts = doc["name"].split("/")
		result["id"] = parts[parts.size() - 1]
	
	# Parser les champs
	if doc.has("fields"):
		for field_name in doc["fields"]:
			var field_value = doc["fields"][field_name]
			result[field_name] = _parse_firestore_value(field_value)
	
	return result

func _parse_firestore_value(value: Dictionary):
	if value.has("stringValue"):
		return value["stringValue"]
	elif value.has("integerValue"):
		return int(value["integerValue"])
	elif value.has("doubleValue"):
		return float(value["doubleValue"])
	elif value.has("booleanValue"):
		return value["booleanValue"]
	elif value.has("timestampValue"):
		return value["timestampValue"]
	elif value.has("nullValue"):
		return null
	elif value.has("arrayValue"):
		var arr = []
		if value["arrayValue"].has("values"):
			for v in value["arrayValue"]["values"]:
				arr.append(_parse_firestore_value(v))
		return arr
	elif value.has("mapValue"):
		var map = {}
		if value["mapValue"].has("fields"):
			for k in value["mapValue"]["fields"]:
				map[k] = _parse_firestore_value(value["mapValue"]["fields"][k])
		return map
	return null

# =============================================================================
# HELPER : Obtenir le cache des types de panne
# =============================================================================
func get_types_panne_cache() -> Dictionary:
	return types_panne_cache

func get_voitures_cache() -> Dictionary:
	return voitures_cache

# =============================================================================
# CRÉATION D'UN EVENT DE RÉPARATION (reparations_events)
# Déclenche la notification mobile côté Firebase
# =============================================================================
# Protection anti-doublon : on stocke les panne_ids déjà envoyés
var _events_envoyes: Dictionary = {}  # panne_id -> true

func create_reparation_event(voiture_data: Dictionary):
	var panne_id = voiture_data.get("id", "")
	if panne_id == "":
		print("[FIRESTORE] Event ignoré : panne_id vide")
		return
	
	# Protection anti-doublon
	if _events_envoyes.has(panne_id):
		print("[FIRESTORE] Event déjà envoyé pour panne ", panne_id, " -> ignoré")
		return
	_events_envoyes[panne_id] = true
	
	print("[FIRESTORE] Création event reparation pour panne: ", panne_id)
	
	var url = "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents/reparations_events?key=%s" % [PROJECT_ID, API_KEY]
	
	var data = {
		"fields": {
			"id_panne": {"stringValue": panne_id},
			"id_voiture": {"stringValue": voiture_data.get("id_voiture", "")},
			"id_user": {"stringValue": voiture_data.get("id_user", "")},
			"status": {"stringValue": "Réparé"},
			"marque": {"stringValue": voiture_data.get("marque", "")},
			"modele": {"stringValue": voiture_data.get("modele", "")},
			"immatriculation": {"stringValue": voiture_data.get("immatriculation", "")},
			"lu": {"booleanValue": false},
			"created_at": {"timestampValue": Time.get_datetime_string_from_system(true) + "Z"}
		}
	}
	
	var headers = ["Content-Type: application/json"]
	var body = JSON.stringify(data)
	
	var request = HTTPRequest.new()
	add_child(request)
	request.request_completed.connect(_on_event_created.bind(request, panne_id))
	request.request(url, headers, HTTPClient.METHOD_POST, body)

func _on_event_created(_result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray, request: HTTPRequest, panne_id: String):
	request.queue_free()
	
	if response_code == 200 or response_code == 201:
		print("[FIRESTORE] Event reparation créé avec succès pour panne: ", panne_id)
	else:
		print("[FIRESTORE] Erreur création event: ", response_code)
		# Retirer du cache anti-doublon pour permettre un retry
		_events_envoyes.erase(panne_id)
