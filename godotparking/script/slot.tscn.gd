extends ColorRect

signal slot_libere(slot)

@export_enum("Attente", "Reparation", "Sortie") var type_slot: String = "Attente"
@export var suivant: ColorRect 
@export var reparation1: ColorRect
@export var reparation2: ColorRect
@export var reparation3: ColorRect
@export var temps_reparation: float = 3.0

var occupe: bool = false
var voiture_actuelle: Node2D = null
var en_cours_de_reparation: bool = false
var reparation_terminee: bool = false

# Détails de panne chargés depuis Firestore (pour les slots de réparation)
var details_panne: Array = []  # Array de Dictionary enrichis
var details_loaded: bool = false
var repair_popup_panel: PanelContainer = null  # Référence au popup réparation ouvert
var firestore_manager_ref: Node = null  # Référence au FirestoreManager du GameManager

# Polling pour détecter le status "payer" sur le slot de sortie
var _sortie_poll_timer: Timer = null
const SORTIE_POLL_INTERVAL = 5.0  # Vérifier toutes les 5 secondes
var _sortie_depart_en_cours: bool = false  # Verrou anti-doublon départ

# Style constants (mêmes que guichet.gd)
const COLOR_BG = Color("1e272e")
const COLOR_ITEM_BG = Color("2f3640")
const COLOR_MECHANIC = Color("f39c12")
const COLOR_TEXT_MAIN = Color("ecf0f1")
const COLOR_TEXT_DIM = Color("95a5a6")
const COLOR_SUCCESS = Color("2ecc71")
const COLOR_DANGER = Color("e74c3c")

func _ready():
	if has_node("Area2D"):
		var area = $Area2D
		area.body_entered.connect(_on_body_entered)
		area.area_entered.connect(_on_area_entered)
		
		# Scan initial pour les slots de réparation/sortie uniquement
		# Le slot d'attente est géré exclusivement par le GameManager
		if type_slot != "Attente":
			await get_tree().create_timer(0.1).timeout
			for body in area.get_overlapping_bodies():
				_on_body_entered(body)
			for a in area.get_overlapping_areas():
				_on_area_entered(a)
	
	if suivant:
		suivant.slot_libere.connect(_on_suivant_libere)

func _on_area_entered(area):
	if "voiture" in area.name.to_lower():
		# === PROTECTION SLOT D'ATTENTE ===
		# Le GameManager gère lui-même occupe/voiture_actuelle pour le slot d'attente.
		if type_slot == "Attente":
			print("[SLOT] Area2D détectée sur Attente (ignorée, gérée par GameManager) : ", area.name)
			return
		
		# === PROTECTION SLOT DE RÉPARATION ===
		# Le slot de réparation est marqué occupé par avancer_voiture_specifique().
		# On ignore les détections Area2D pour éviter les faux positifs quand
		# une voiture passe au-dessus en route vers un autre slot.
		if type_slot == "Reparation":
			# Si le slot est déjà occupé par une AUTRE voiture, ignorer
			if occupe and voiture_actuelle != area:
				print("[SLOT] Voiture passante ignorée sur ", name, " : ", area.name)
				return
			# Si le slot n'est pas marqué occupé par le code, ignorer aussi
			# (la voiture doit être envoyée explicitement via le popup)
			if not occupe:
				print("[SLOT] Voiture non assignée à ", name, ", ignorée : ", area.name)
				return
		
		voiture_actuelle = area
		occupe = true
		print("[SLOT] Voiture détectée sur ", name, " : ", area.name)
		
		if type_slot == "Sortie":
			reparation_terminee = true
			print("[SLOT] Voiture prête à être rendue sur ", name)
			# Mise à jour automatique : pannes.status -> "Réparé"
			_update_panne_status_repare()
			# Démarrer le polling pour détecter le paiement (status -> "payer")
			_start_sortie_polling()
		elif type_slot == "Reparation":
			# Slot de réparation : réinitialiser pour charger les détails depuis BDD
			reparation_terminee = false
			details_panne = []
			details_loaded = false
			print("[SLOT] Voiture placée en réparation : ", area.name)

func _on_body_entered(body):
	if body.name == "Node2D" or body.name == "GARAGISTE":
		var centre_slot = global_position + (size / 2)
		if type_slot == "Attente":
			check_for_car()
			if occupe:
				_show_attente_popup(centre_slot)
			else:
				_show_styled_popup("Le slot est vide", centre_slot)
		elif type_slot == "Reparation":
			if occupe and not en_cours_de_reparation and not reparation_terminee:
				_show_reparation_details_popup(centre_slot)
			elif reparation_terminee:
				_show_styled_popup("Toutes les reparations terminees", centre_slot)
				_auto_move_to_exit()
			elif en_cours_de_reparation:
				_show_styled_popup("Reparation en cours...", centre_slot)
			else:
				_show_styled_popup("En attente d'un vehicule", centre_slot)
		elif type_slot == "Sortie":
			if occupe:
				_show_rendre_popup(centre_slot)
			else:
				_show_styled_popup("Zone de sortie", centre_slot)

func _on_suivant_libere(_slot_qui_vient_de_se_vider):
	if reparation_terminee and occupe and not en_cours_de_reparation:
		print("[SLOT] Sortie libre, ", name, " envoie sa voiture.")
		_auto_move_to_exit()

func check_for_car():
	# Pour le slot d'attente, le GameManager gère directement occupe/voiture_actuelle.
	# On ne scanne PAS les Area2D physiques pour éviter les conflits.
	if type_slot == "Attente":
		# occupe est déjà positionné par le GameManager, on ne fait rien de plus
		return
	if not occupe:
		for area in $Area2D.get_overlapping_areas():
			if "voiture" in area.name.to_lower():
				voiture_actuelle = area
				occupe = true
				return

# =============================================================================
# HELPER : Récupérer le GameManager
# =============================================================================
func _get_game_manager() -> Node:
	var gm = get_parent().get_node_or_null("GameManager")
	return gm

# =============================================================================
# HELPER : Récupérer l'immatriculation de la voiture actuelle
# =============================================================================
func _get_immat() -> String:
	if voiture_actuelle and "immatriculation" in voiture_actuelle:
		return voiture_actuelle.immatriculation
	return "---"

# =============================================================================
# STYLES UTILITAIRES
# =============================================================================
func _make_panel_style(bg: Color, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_width_left = 2
	s.border_width_top = 2
	s.border_width_right = 2
	s.border_width_bottom = 2
	s.border_color = border
	s.corner_radius_top_left = 6
	s.corner_radius_top_right = 6
	s.corner_radius_bottom_left = 6
	s.corner_radius_bottom_right = 6
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	s.shadow_size = 4
	s.shadow_color = Color(0, 0, 0, 0.3)
	return s

func _make_button(text: String, btn_color: Color, callback: Callable) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(220, 35)
	
	var style_normal = StyleBoxFlat.new()
	style_normal.bg_color = btn_color
	style_normal.corner_radius_top_left = 4
	style_normal.corner_radius_top_right = 4
	style_normal.corner_radius_bottom_left = 4
	style_normal.corner_radius_bottom_right = 4
	style_normal.content_margin_left = 10
	style_normal.content_margin_right = 10
	style_normal.content_margin_top = 6
	style_normal.content_margin_bottom = 6
	btn.add_theme_stylebox_override("normal", style_normal)
	
	var style_hover = style_normal.duplicate()
	style_hover.bg_color = btn_color.lightened(0.15)
	btn.add_theme_stylebox_override("hover", style_hover)
	
	btn.add_theme_color_override("font_color", COLOR_TEXT_MAIN)
	btn.add_theme_font_size_override("font_size", 13)
	btn.pressed.connect(callback)
	return btn

func _make_label(text: String, font_size: int, lbl_color: Color) -> Label:
	var lbl = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", lbl_color)
	return lbl

# =============================================================================
# POPUP SLOT D'ATTENTE
# =============================================================================
func _show_attente_popup(pos: Vector2):
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_BG, COLOR_MECHANIC))
	panel.custom_minimum_size = Vector2(260, 0)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	
	# Header avec titre + fermer
	var header = HBoxContainer.new()
	var title = _make_label("SLOT D'ATTENTE", 16, COLOR_MECHANIC)
	header.add_child(title)
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var btn_close = Button.new()
	btn_close.text = "X"
	btn_close.flat = true
	btn_close.add_theme_color_override("font_color", COLOR_TEXT_DIM)
	btn_close.pressed.connect(func(): panel.queue_free())
	header.add_child(btn_close)
	vbox.add_child(header)
	
	# Info voiture
	var immat = _get_immat()
	var info_lbl = _make_label("Vehicule : " + immat, 12, COLOR_TEXT_MAIN)
	vbox.add_child(info_lbl)
	
	var sub_lbl = _make_label("Envoyer vers :", 11, COLOR_TEXT_DIM)
	vbox.add_child(sub_lbl)
	
	# Bouton Réparation 1
	var slot1_libre = reparation1 and not reparation1.occupe
	var btn1_text = "Slot Reparation 1" + (" (libre)" if slot1_libre else " (occupe)")
	var btn1_color = COLOR_SUCCESS if slot1_libre else Color("555555")
	var btn1 = _make_button(btn1_text, btn1_color, func(): _on_dest_selected(reparation1, panel))
	vbox.add_child(btn1)
	
	# Bouton Réparation 2
	var slot2_libre = reparation2 and not reparation2.occupe
	var btn2_text = "Slot Reparation 2" + (" (libre)" if slot2_libre else " (occupe)")
	var btn2_color = COLOR_SUCCESS if slot2_libre else Color("555555")
	var btn2 = _make_button(btn2_text, btn2_color, func(): _on_dest_selected(reparation2, panel))
	vbox.add_child(btn2)
	
	# Bouton Réparation 3
	var slot3_libre = reparation3 and not reparation3.occupe
	var btn3_text = "Slot Reparation 3" + (" (libre)" if slot3_libre else " (occupe)")
	var btn3_color = COLOR_SUCCESS if slot3_libre else Color("555555")
	var btn3 = _make_button(btn3_text, btn3_color, func(): _on_dest_selected(reparation3, panel))
	vbox.add_child(btn3)
	
	panel.add_child(vbox)
	get_parent().add_child(panel)
	panel.z_index = 100
	panel.global_position = pos - Vector2(130, 100)

# =============================================================================
# POPUP RÉPARATION DÉTAILLÉE (avec pannes_detaille + types_panne)
# =============================================================================

func _get_firestore_manager() -> Node:
	if firestore_manager_ref and is_instance_valid(firestore_manager_ref):
		return firestore_manager_ref
	var gm = _get_game_manager()
	if gm:
		firestore_manager_ref = gm.get_node_or_null("FirestoreManagerGame")
	return firestore_manager_ref

func _show_reparation_details_popup(pos: Vector2):
	# Fermer un ancien popup s'il existe
	if repair_popup_panel and is_instance_valid(repair_popup_panel):
		repair_popup_panel.queue_free()
	
	# Récupérer l'id de la panne depuis la voiture
	var panne_id = ""
	if voiture_actuelle and "panne_id" in voiture_actuelle:
		panne_id = voiture_actuelle.panne_id
	
	if panne_id == "":
		_show_styled_popup("Aucune panne associee", pos)
		return
	
	# Afficher un popup de chargement
	repair_popup_panel = PanelContainer.new()
	repair_popup_panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_BG, COLOR_MECHANIC))
	repair_popup_panel.custom_minimum_size = Vector2(380, 0)
	
	var loading_lbl = _make_label("Chargement des details...", 14, COLOR_TEXT_MAIN)
	loading_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	repair_popup_panel.add_child(loading_lbl)
	
	get_parent().add_child(repair_popup_panel)
	repair_popup_panel.z_index = 100
	repair_popup_panel.global_position = pos - Vector2(190, 100)
	
	# Charger les détails depuis Firestore
	var fm = _get_firestore_manager()
	if fm:
		# Connecter le signal (une seule fois)
		if not fm.pannes_detaille_loaded.is_connected(_on_details_loaded):
			fm.pannes_detaille_loaded.connect(_on_details_loaded)
		fm.get_panne_details(panne_id)
	else:
		push_warning("[SLOT] FirestoreManager non trouvé!")
		_show_styled_popup("Erreur: pas de connexion BDD", pos)

func _on_details_loaded(panne_id: String, details: Array):
	# Vérifier que c'est bien pour notre voiture
	var our_panne_id = ""
	if voiture_actuelle and "panne_id" in voiture_actuelle:
		our_panne_id = voiture_actuelle.panne_id
	
	if panne_id != our_panne_id:
		return  # Pas pour nous
	
	details_panne = details
	details_loaded = true
	
	print("[SLOT] Détails reçus pour panne ", panne_id, " : ", details.size(), " détails")
	
	# Reconstruire le popup avec les vrais détails
	_build_details_popup()

func _build_details_popup():
	# Fermer l'ancien popup (loading ou ancien détail)
	if repair_popup_panel and is_instance_valid(repair_popup_panel):
		var old_pos = repair_popup_panel.global_position
		repair_popup_panel.queue_free()
		repair_popup_panel = null
		# Recréer à la même position
		_create_details_panel(old_pos)
	else:
		var centre_slot = global_position + (size / 2)
		_create_details_panel(centre_slot - Vector2(190, 100))

func _create_details_panel(pos: Vector2):
	repair_popup_panel = PanelContainer.new()
	repair_popup_panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_BG, COLOR_MECHANIC))
	repair_popup_panel.custom_minimum_size = Vector2(400, 0)
	
	var main_vbox = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 10)
	
	# === HEADER ===
	var header = HBoxContainer.new()
	var title = _make_label("DIAGNOSTIC REPARATION", 16, COLOR_MECHANIC)
	header.add_child(title)
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var btn_close = Button.new()
	btn_close.text = "X"
	btn_close.flat = true
	btn_close.add_theme_color_override("font_color", COLOR_TEXT_DIM)
	btn_close.pressed.connect(func():
		if repair_popup_panel and is_instance_valid(repair_popup_panel):
			repair_popup_panel.queue_free()
			repair_popup_panel = null
	)
	header.add_child(btn_close)
	main_vbox.add_child(header)
	
	# === INFO VÉHICULE ===
	var immat = _get_immat()
	var info_lbl = _make_label("Vehicule : " + immat, 13, COLOR_TEXT_MAIN)
	main_vbox.add_child(info_lbl)
	
	# === COMPTEUR ===
	var nb_repares = 0
	var nb_total = details_panne.size()
	for d in details_panne:
		if d.get("status", "") == "Réparé":
			nb_repares += 1
	var compteur_lbl = _make_label("Progression : %d / %d reparation(s)" % [nb_repares, nb_total], 11, COLOR_TEXT_DIM)
	main_vbox.add_child(compteur_lbl)
	
	# === SCROLL POUR LES DÉTAILS ===
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(380, min(details_panne.size() * 80, 300))
	
	var list_vbox = VBoxContainer.new()
	list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vbox.add_theme_constant_override("separation", 8)
	
	if details_panne.is_empty():
		var empty = _make_label("Aucun detail de panne trouve.", 12, COLOR_TEXT_DIM)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list_vbox.add_child(empty)
	else:
		for i in range(details_panne.size()):
			var detail = details_panne[i]
			var item = _create_detail_item(detail, i)
			list_vbox.add_child(item)
	
	scroll.add_child(list_vbox)
	main_vbox.add_child(scroll)
	
	repair_popup_panel.add_child(main_vbox)
	get_parent().add_child(repair_popup_panel)
	repair_popup_panel.z_index = 100
	repair_popup_panel.global_position = pos

func _create_detail_item(detail: Dictionary, index: int) -> PanelContainer:
	var item_panel = PanelContainer.new()
	
	var is_repare = (detail.get("status", "") == "Réparé")
	var bg = COLOR_ITEM_BG if not is_repare else Color("1e3a2f")
	var border = Color.TRANSPARENT if not is_repare else COLOR_SUCCESS
	
	var style = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_width_left = 3 if is_repare else 0
	style.border_width_top = 0
	style.border_width_right = 0
	style.border_width_bottom = 1
	style.border_color = border if is_repare else Color("3a3a4a")
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	style.content_margin_left = 10
	style.content_margin_top = 8
	style.content_margin_right = 10
	style.content_margin_bottom = 8
	item_panel.add_theme_stylebox_override("panel", style)
	
	var hbox = HBoxContainer.new()
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 10)
	
	# Infos du type de panne
	var info_vbox = VBoxContainer.new()
	info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	var type_nom = detail.get("type_nom", "Type inconnu")
	var nom_lbl = _make_label(type_nom.to_upper(), 13, COLOR_TEXT_MAIN)
	info_vbox.add_child(nom_lbl)
	
	var duree = detail.get("duree_reparation", 5)
	var duree_lbl = _make_label("Duree : %d seconde(s)" % duree, 10, COLOR_TEXT_DIM)
	info_vbox.add_child(duree_lbl)
	
	var prix = detail.get("prix", 0)
	if prix > 0:
		var prix_lbl = _make_label("Prix : %s Ar" % str(prix), 10, COLOR_MECHANIC)
		info_vbox.add_child(prix_lbl)
	
	hbox.add_child(info_vbox)
	
	# Bouton ou statut
	if is_repare:
		var done_lbl = _make_label("Deja repare", 11, COLOR_SUCCESS)
		done_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		done_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		done_lbl.custom_minimum_size = Vector2(110, 35)
		hbox.add_child(done_lbl)
	else:
		var detail_id = detail.get("id", "")
		var btn = _make_button("Reparer", COLOR_MECHANIC, func(): _start_detail_repair(detail_id, index, duree))
		btn.custom_minimum_size = Vector2(110, 35)
		hbox.add_child(btn)
	
	item_panel.add_child(hbox)
	return item_panel

# =============================================================================
# RÉPARATION D'UN DÉTAIL DE PANNE
# =============================================================================

func _start_detail_repair(detail_id: String, index: int, duree: int):
	# Fermer le popup des détails
	if repair_popup_panel and is_instance_valid(repair_popup_panel):
		repair_popup_panel.queue_free()
		repair_popup_panel = null
	
	en_cours_de_reparation = true
	
	# Barre de progression
	var progress_panel = PanelContainer.new()
	progress_panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_BG, COLOR_MECHANIC))
	
	var pvbox = VBoxContainer.new()
	pvbox.add_theme_constant_override("separation", 6)
	
	var type_nom = "Reparation"
	if index < details_panne.size():
		type_nom = details_panne[index].get("type_nom", "Reparation")
	
	var plbl = _make_label(type_nom, 13, COLOR_MECHANIC)
	plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pvbox.add_child(plbl)
	
	var plbl2 = _make_label("En cours... (%ds)" % duree, 10, COLOR_TEXT_DIM)
	plbl2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pvbox.add_child(plbl2)
	
	var progress_bar = ProgressBar.new()
	progress_bar.custom_minimum_size = Vector2(200, 18)
	progress_bar.max_value = 1.0
	progress_bar.value = 0.0
	progress_bar.show_percentage = true
	
	var bar_bg = StyleBoxFlat.new()
	bar_bg.bg_color = Color("2f3640")
	bar_bg.corner_radius_top_left = 4
	bar_bg.corner_radius_top_right = 4
	bar_bg.corner_radius_bottom_left = 4
	bar_bg.corner_radius_bottom_right = 4
	progress_bar.add_theme_stylebox_override("background", bar_bg)
	
	var bar_fill = StyleBoxFlat.new()
	bar_fill.bg_color = COLOR_SUCCESS
	bar_fill.corner_radius_top_left = 4
	bar_fill.corner_radius_top_right = 4
	bar_fill.corner_radius_bottom_left = 4
	bar_fill.corner_radius_bottom_right = 4
	progress_bar.add_theme_stylebox_override("fill", bar_fill)
	
	pvbox.add_child(progress_bar)
	progress_panel.add_child(pvbox)
	get_parent().add_child(progress_panel)
	progress_panel.z_index = 100
	progress_panel.global_position = global_position + (size / 2) - Vector2(110, 30)
	
	# Animation selon la durée réelle
	var actual_duree = float(duree) if duree > 0 else 3.0
	var tween = create_tween()
	tween.tween_property(progress_bar, "value", 1.0, actual_duree)
	
	await tween.finished
	progress_panel.queue_free()
	en_cours_de_reparation = false
	
	# Mettre à jour le détail en BDD -> "Réparé"
	var fm = _get_firestore_manager()
	if fm and detail_id != "":
		fm.update_panne_detaille_status(detail_id, "Réparé")
		print("[SLOT] Detail ", detail_id, " -> Réparé (BDD)")
	
	# Mettre à jour localement
	if index < details_panne.size():
		details_panne[index]["status"] = "Réparé"
	
	# Vérifier si TOUS les détails sont réparés
	var all_repaired = true
	for d in details_panne:
		if d.get("status", "") != "Réparé":
			all_repaired = false
			break
	
	if all_repaired:
		print("[SLOT] TOUTES les pannes reparees ! Vehicule pret a sortir.")
		reparation_terminee = true
		
		# Changer l'image de la voiture
		if voiture_actuelle:
			if voiture_actuelle.has_method("set_reparee"):
				voiture_actuelle.set_reparee(true)
		
		# Déplacer automatiquement vers la sortie
		_auto_move_to_exit()
	else:
		# Réouvrir le popup avec les détails mis à jour
		var centre_slot = global_position + (size / 2)
		_create_details_panel(centre_slot - Vector2(190, 100))

# =============================================================================
# MISE À JOUR pannes.status -> "Réparé" + EVENT NOTIFICATION
# Conditions : voiture sur slot sortie + toutes pannes_detaille réparées + pas déjà "Réparé"
# =============================================================================

var _event_envoye_pour_panne: String = ""  # Anti-doublon local au slot

func _update_panne_status_repare():
	if not voiture_actuelle or not "panne_id" in voiture_actuelle:
		return
	
	var pid = voiture_actuelle.panne_id
	if pid == "":
		return
	
	# CONDITION 1 : On est bien sur le slot de sortie (vérifié par l'appelant)
	# CONDITION 2 : Le statut actuel ne doit PAS déjà être "Réparé"
	var current_status = ""
	if "panne_data" in voiture_actuelle:
		current_status = voiture_actuelle.panne_data.get("status", "")
	
	if current_status == "Réparé":
		print("[SLOT SORTIE] Panne ", pid, " déjà Réparé, pas de double envoi")
		return
	
	# Anti-doublon local
	if _event_envoye_pour_panne == pid:
		print("[SLOT SORTIE] Event déjà traité pour panne ", pid)
		return
	_event_envoye_pour_panne = pid
	
	# CONDITION 3 : Vérifier que TOUTES les pannes_detaille sont "Réparé"
	# On charge les détails depuis Firestore pour valider
	var fm = _get_firestore_manager()
	if not fm:
		print("[SLOT SORTIE] Pas de FirestoreManager, mise à jour directe")
		_execute_repare_actions(pid)
		return
	
	# Charger les détails pour vérification
	if not fm.pannes_detaille_loaded.is_connected(_on_sortie_details_loaded):
		fm.pannes_detaille_loaded.connect(_on_sortie_details_loaded)
	fm.get_panne_details(pid)

func _on_sortie_details_loaded(panne_id: String, details: Array):
	# Vérifier que c'est pour notre voiture
	if not voiture_actuelle or not "panne_id" in voiture_actuelle:
		return
	if panne_id != voiture_actuelle.panne_id:
		return
	
	# Déconnecter le signal pour ne pas le recevoir en boucle
	var fm = _get_firestore_manager()
	if fm and fm.pannes_detaille_loaded.is_connected(_on_sortie_details_loaded):
		fm.pannes_detaille_loaded.disconnect(_on_sortie_details_loaded)
	
	# Vérifier que TOUS les détails sont "Réparé"
	var all_repaired = true
	for d in details:
		if d.get("status", "") != "Réparé":
			all_repaired = false
			print("[SLOT SORTIE] Detail '", d.get("type_nom", "?"), "' pas encore réparé : ", d.get("status", "?"))
			break
	
	if not all_repaired:
		print("[SLOT SORTIE] Toutes les pannes ne sont pas réparées, pas de notification")
		_event_envoye_pour_panne = ""  # Reset pour permettre un retry
		return
	
	# TOUTES les conditions sont remplies -> exécuter les 2 actions
	_execute_repare_actions(voiture_actuelle.panne_id)

func _execute_repare_actions(pid: String):
	var gm = _get_game_manager()
	var fm = _get_firestore_manager()
	
	# ACTION 1 : Mettre à jour pannes.status -> "Réparé"
	if gm and gm.has_method("update_panne_status_in_db"):
		gm.update_panne_status_in_db(voiture_actuelle, "Réparé")
		print("[SLOT SORTIE] ACTION 1 : pannes.status -> 'Réparé' pour ", pid)
	
	# Mettre à jour localement pour éviter les doublons
	if voiture_actuelle and "panne_data" in voiture_actuelle:
		voiture_actuelle.panne_data["status"] = "Réparé"
	
	# ACTION 2 : Écrire l'event Firestore (reparations_events)
	if fm and fm.has_method("create_reparation_event"):
		var event_data = {}
		if voiture_actuelle and "panne_data" in voiture_actuelle:
			event_data = voiture_actuelle.panne_data.duplicate()
		else:
			event_data = {"id": pid}
		fm.create_reparation_event(event_data)
		print("[SLOT SORTIE] ACTION 2 : Event reparations_events créé pour ", pid)

# =============================================================================
# POLLING SORTIE : Détecter le status "payer" depuis l'appli mobile
# Quand le client paie, la voiture part automatiquement sans cliquer
# =============================================================================
func _start_sortie_polling():
	# Ne démarrer que pour le slot de sortie
	if type_slot != "Sortie":
		return
	
	# Arrêter un ancien timer s'il existe
	_stop_sortie_polling()
	
	_sortie_poll_timer = Timer.new()
	_sortie_poll_timer.wait_time = SORTIE_POLL_INTERVAL
	_sortie_poll_timer.autostart = true
	_sortie_poll_timer.timeout.connect(_poll_sortie_status)
	add_child(_sortie_poll_timer)
	
	# Connecter le signal de réponse
	var fm = _get_firestore_manager()
	if fm and not fm.panne_status_checked.is_connected(_on_sortie_status_checked):
		fm.panne_status_checked.connect(_on_sortie_status_checked)
	
	print("[SLOT SORTIE] Polling 'payer' démarré (toutes les ", SORTIE_POLL_INTERVAL, "s)")

func _stop_sortie_polling():
	if _sortie_poll_timer and is_instance_valid(_sortie_poll_timer):
		_sortie_poll_timer.stop()
		_sortie_poll_timer.queue_free()
		_sortie_poll_timer = null
	
	var fm = _get_firestore_manager()
	if fm and fm.panne_status_checked.is_connected(_on_sortie_status_checked):
		fm.panne_status_checked.disconnect(_on_sortie_status_checked)

func _poll_sortie_status():
	if not occupe or not voiture_actuelle:
		_stop_sortie_polling()
		return
	
	if not "panne_id" in voiture_actuelle or voiture_actuelle.panne_id == "":
		return
	
	var fm = _get_firestore_manager()
	if fm and fm.has_method("check_panne_status"):
		fm.check_panne_status(voiture_actuelle.panne_id)

func _on_sortie_status_checked(panne_id: String, current_status: String):
	# Vérifier que c'est bien pour NOTRE voiture sur CE slot
	if type_slot != "Sortie":
		return
	if not voiture_actuelle or not "panne_id" in voiture_actuelle:
		return
	if panne_id != voiture_actuelle.panne_id:
		return
	
	print("[SLOT SORTIE] Status actuel de panne ", panne_id, " : ", current_status)
	
	# Si le status est "payer" -> départ automatique !
	if current_status == "payer":
		print("[SLOT SORTIE] === PAIEMENT DETECTE ! Départ automatique ===")
		_stop_sortie_polling()
		_auto_depart_payer()

func _auto_depart_payer():
	# Verrou anti-doublon
	if _sortie_depart_en_cours:
		return
	_sortie_depart_en_cours = true
	
	if not voiture_actuelle:
		_sortie_depart_en_cours = false
		return
	
	var voiture = voiture_actuelle
	var immat = _get_immat()
	
	# Afficher un message temporaire
	var centre = global_position + (size / 2)
	_show_styled_popup("Paiement recu ! Depart...", centre)
	
	# Libérer le slot
	voiture_actuelle = null
	occupe = false
	reparation_terminee = false
	_event_envoye_pour_panne = ""
	
	# Notifier le GameManager
	var gm = _get_game_manager()
	if gm and gm.has_method("on_voiture_rendue"):
		gm.on_voiture_rendue(voiture)
	
	slot_libere.emit(self)
	
	# Animation : la voiture part en ligne droite vers la droite
	var cible_sortie = voiture.global_position + Vector2(600, 0)
	var tween = create_tween()
	tween.tween_property(voiture, "global_position", cible_sortie, 2.0).set_trans(Tween.TRANS_SINE)
	
	tween.finished.connect(func():
		if is_instance_valid(voiture):
			voiture.queue_free()
			print("[SLOT SORTIE] Voiture ", immat, " partie après paiement !")
		_sortie_depart_en_cours = false
	)

# =============================================================================
# POPUP SORTIE (informatif uniquement — le départ est automatique via "payer")
# =============================================================================
func _show_rendre_popup(pos: Vector2):
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_BG, COLOR_SUCCESS))
	panel.custom_minimum_size = Vector2(260, 0)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	
	var header = HBoxContainer.new()
	var title = _make_label("SORTIE", 16, COLOR_SUCCESS)
	header.add_child(title)
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var btn_close = Button.new()
	btn_close.text = "X"
	btn_close.flat = true
	btn_close.add_theme_color_override("font_color", COLOR_TEXT_DIM)
	btn_close.pressed.connect(func(): panel.queue_free())
	header.add_child(btn_close)
	vbox.add_child(header)
	
	var immat = _get_immat()
	var info_lbl = _make_label("Vehicule : " + immat, 13, COLOR_TEXT_MAIN)
	vbox.add_child(info_lbl)
	
	var status_lbl = _make_label("Status : Repare", 12, COLOR_MECHANIC)
	vbox.add_child(status_lbl)
	
	var wait_lbl = _make_label("En attente du paiement...", 11, COLOR_TEXT_DIM)
	vbox.add_child(wait_lbl)
	
	panel.add_child(vbox)
	get_parent().add_child(panel)
	panel.z_index = 100
	panel.global_position = pos - Vector2(130, 70)

# =============================================================================
# POPUP SIMPLE (message temporaire)
# =============================================================================
func _show_styled_popup(message: String, pos: Vector2):
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_ITEM_BG, COLOR_TEXT_DIM))
	
	var label = _make_label(message, 12, COLOR_TEXT_MAIN)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)
	
	get_parent().add_child(panel)
	panel.z_index = 100
	panel.global_position = pos - Vector2(80, 20)
	get_tree().create_timer(1.5).timeout.connect(func():
		if is_instance_valid(panel):
			panel.queue_free()
	)

# =============================================================================
# DÉPLACEMENT DE VOITURE
# =============================================================================
func _auto_move_to_exit(show_error: bool = false):
	if suivant and not suivant.occupe:
		avancer_voiture_specifique(suivant)
	elif show_error:
		_show_styled_popup("Sortie occupee !", global_position + (size / 2))

func _on_dest_selected(dest, panel_node):
	if dest and voiture_actuelle and not dest.occupe:
		print("[SLOT] Envoi vers ", dest.name)
		
		# Mettre à jour le status en BDD -> "En cours de traitement"
		var gm = _get_game_manager()
		if gm and gm.has_method("update_panne_status_in_db"):
			gm.update_panne_status_in_db(voiture_actuelle, "En cours de traitement")
		
		avancer_voiture_specifique(dest)
		panel_node.queue_free()
	elif not dest:
		_show_styled_popup("Destination non assignee", global_position + (size / 2))
	elif dest.occupe:
		_show_styled_popup("Slot occupe !", global_position + (size / 2))

func avancer_voiture_specifique(destination):
	if voiture_actuelle and destination:
		var voiture = voiture_actuelle
		var marker = destination.get_node_or_null("Marker2D")
		if not marker: return
		
		var cible = marker.global_position
		print("[SLOT] Déplacement de ", voiture.global_position, " vers ", cible)
		
		voiture_actuelle = null
		occupe = false
		reparation_terminee = false
		slot_libere.emit(self)
		destination.voiture_actuelle = voiture
		destination.occupe = true
		
		var tween = create_tween()
		tween.tween_property(voiture, "global_position", cible, 0.8).set_trans(Tween.TRANS_SINE)

func avancer_voiture():
	if suivant:
		avancer_voiture_specifique(suivant)
