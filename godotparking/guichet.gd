extends Node2D

@onready var btn_liste = $BtnListe
@onready var area2d = $ColorRect/Area2D

# Référence au manager Firestore
var firestore_manager: Node = null
var popup_liste: PanelContainer = null

func _ready():
	# Connexion des signaux de collision avec l'Area2D
	if area2d:
		area2d.body_entered.connect(_on_body_entered)
		area2d.body_exited.connect(_on_body_exited)
		print("[GUICHET] Area2D connecté pour détecter le garagiste")
	else:
		push_warning("[GUICHET] Area2D non trouvé!")
	
	# Connexion du signal du bouton
	btn_liste.pressed.connect(_on_btn_liste_pressed)
	
	# Initialiser le FirestoreManager
	_setup_firestore_manager()

func _setup_firestore_manager():
	# Charger et instancier le FirestoreManager
	var FirestoreManagerScript = load("res://script/FirestoreManager.gd")
	firestore_manager = Node.new()
	firestore_manager.set_script(FirestoreManagerScript)
	firestore_manager.name = "FirestoreManager"
	add_child(firestore_manager)
	
	# Connecter les signaux
	firestore_manager.pannes_loaded.connect(_on_pannes_loaded)
	firestore_manager.error_occurred.connect(_on_firestore_error)
	
	print("[GUICHET] FirestoreManager initialisé")

func _on_body_entered(body):
	# On verifie si c'est bien le garagiste qui entre
	if body.get_script() == load("res://script/GARAGISTE.gd"):
		btn_liste.visible = true

func _on_body_exited(body):
	# On cache le bouton quand il sort
	if body.get_script() == load("res://script/GARAGISTE.gd"):
		btn_liste.visible = false

func _on_btn_liste_pressed():
	print("[GUICHET] Bouton liste cliqué - Chargement des pannes...")
	
	# Afficher un message de chargement
	_show_loading_popup()
	
	# Appeler Firestore pour récupérer les pannes
	firestore_manager.get_pannes_en_attente()

# =============================================================================
# AFFICHAGE DE LA LISTE DES PANNES (DESIGN MODERNE)
# =============================================================================

# Couleurs et Styles
const COLOR_BG = Color("1e272e")         # Fond très sombre (Dark Navy)
const COLOR_ITEM_BG = Color("2f3640")    # Fond des items (Gris/Bleu)
const COLOR_ACCENT = Color("e056fd")     # Accent (mauve/neon pour le jeu) ou Orange
const COLOR_MECHANIC = Color("f39c12")   # Orange mécanicien
const COLOR_TEXT_MAIN = Color("ecf0f1")  # Blanc cassé
const COLOR_TEXT_DIM = Color("95a5a6")   # Gris clair
const COLOR_SUCCESS = Color("2ecc71")    # Vert
const COLOR_DANGER = Color("e74c3c")     # Rouge

func _get_panel_style(bg_color: Color, border_color: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = border_color
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 8
	style.content_margin_left = 15
	style.content_margin_top = 15
	style.content_margin_right = 15
	style.content_margin_bottom = 15
	style.shadow_size = 5
	style.shadow_color = Color(0, 0, 0, 0.3)
	return style

func _create_styled_label(text: String, size: int, color: Color, _bold: bool = false) -> Label:
	var lbl = Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_font_size_override("font_size", size)
	# Note: Pour le gras en GDScript pur sans ressource Font, on triche souvent avec la couleur/taille
	# ou on chargerait une Font si dispo. Ici on reste simple.
	return lbl

func _show_loading_popup():
	_close_popup()
	
	popup_liste = PanelContainer.new()
	popup_liste.add_theme_stylebox_override("panel", _get_panel_style(COLOR_BG, COLOR_MECHANIC))
	
	var label = _create_styled_label("Chargement des données...", 16, COLOR_TEXT_MAIN)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_liste.add_child(label)
	
	_display_popup_center(popup_liste)

func _on_pannes_loaded(pannes: Array):
	print("[GUICHET] Pannes reçues: ", pannes.size())
	_close_popup()
	_create_pannes_popup(pannes)

func _on_firestore_error(message: String):
	print("[GUICHET] ERREUR Firestore: ", message)
	_close_popup()
	
	popup_liste = PanelContainer.new()
	popup_liste.add_theme_stylebox_override("panel", _get_panel_style(COLOR_BG, COLOR_DANGER))
	
	var vbox = VBoxContainer.new()
	
	var label_error = _create_styled_label("Erreur de connexion", 18, COLOR_DANGER)
	label_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(label_error)
	
	var label_msg = _create_styled_label(message, 14, COLOR_TEXT_MAIN)
	label_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(label_msg)
	
	var btn_close = Button.new()
	btn_close.text = "Fermer"
	btn_close.flat = false
	btn_close.custom_minimum_size = Vector2(100, 30)
	btn_close.pressed.connect(_close_popup)
	
	var center_btn = CenterContainer.new()
	center_btn.add_child(btn_close)
	vbox.add_child(center_btn)
	
	popup_liste.add_child(vbox)
	_display_popup_center(popup_liste)

func _create_pannes_popup(pannes: Array):
	popup_liste = PanelContainer.new()
	popup_liste.add_theme_stylebox_override("panel", _get_panel_style(COLOR_BG, COLOR_MECHANIC))
	popup_liste.custom_minimum_size = Vector2(600, 500)
	
	var main_vbox = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 15)
	
	# === HEADER ===
	var header = HBoxContainer.new()
	
	var title = _create_styled_label("FILE D'ATTENTE ATELIER", 22, COLOR_MECHANIC)
	header.add_child(title)
	
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	
	var btn_close = Button.new()
	btn_close.text = "FERMER"
	btn_close.add_theme_color_override("font_color", COLOR_TEXT_MAIN)
	btn_close.add_theme_color_override("font_hover_color", COLOR_DANGER)
	btn_close.flat = true
	btn_close.focus_mode = Control.FOCUS_NONE
	btn_close.pressed.connect(_close_popup)
	header.add_child(btn_close)
	
	main_vbox.add_child(header)
	
	# === HEADER DE COLONNES (Optionnel mais pro) ===
	var header_cols = HBoxContainer.new()
	var col1 = _create_styled_label("N°", 12, COLOR_TEXT_DIM)
	col1.custom_minimum_size.x = 40
	header_cols.add_child(col1)
	
	var col2 = _create_styled_label("VÉHICULE & CLIENT", 12, COLOR_TEXT_DIM)
	col2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_cols.add_child(col2)
	
	var col3 = _create_styled_label("ARRIVÉE", 12, COLOR_TEXT_DIM)
	header_cols.add_child(col3)
	
	main_vbox.add_child(header_cols)
	
	# === LISTE ===
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	var list_vbox = VBoxContainer.new()
	list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vbox.add_theme_constant_override("separation", 10)
	
	if pannes.is_empty():
		var empty = _create_styled_label("Aucune voiture en attente.", 14, COLOR_TEXT_DIM)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list_vbox.add_child(empty)
	else:
		for i in range(pannes.size()):
			var item = _create_panne_item(pannes[i], i + 1)
			list_vbox.add_child(item)
	
	scroll.add_child(list_vbox)
	main_vbox.add_child(scroll)
	
	popup_liste.add_child(main_vbox)
	_display_popup_center(popup_liste)

func _create_panne_item(panne: Dictionary, index: int) -> PanelContainer:
	var item_panel = PanelContainer.new()
	
	# Style distinct pour le premier (en cours) vs les autres
	var is_current = (index == 1)
	var bg = COLOR_ITEM_BG
	var border = Color.TRANSPARENT
	
	if is_current:
		bg = Color("2d3436") # Un peu plus foncé ou distinct
		border = COLOR_SUCCESS # Bordure verte
	
	# StyleBox item
	var style = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_width_bottom = 2
	style.border_width_top = 0
	style.border_width_left = 4 if is_current else 0 # Barre verte à gauche pour le premier
	style.border_width_right = 0
	style.border_color = border
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_right = 4
	style.corner_radius_bottom_left = 4
	style.content_margin_left = 10
	style.content_margin_top = 10
	style.content_margin_right = 10
	style.content_margin_bottom = 10
	
	item_panel.add_theme_stylebox_override("panel", style)
	
	var hbox = HBoxContainer.new()
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	# 1. Numéro
	var num_txt = str(index)
	var num_lbl = Label.new()
	num_lbl.text = num_txt
	num_lbl.add_theme_font_size_override("font_size", 18)
	num_lbl.custom_minimum_size.x = 40
	num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	if is_current:
		num_lbl.add_theme_color_override("font_color", COLOR_SUCCESS)
	else:
		num_lbl.add_theme_color_override("font_color", COLOR_TEXT_DIM)
		
	hbox.add_child(num_lbl)
	
	# 2. Infos principales
	var content_vbox = VBoxContainer.new()
	content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	# Si actif
	if is_current:
		var status_lbl = _create_styled_label("ACTUELLEMENT AU GUICHET", 10, COLOR_SUCCESS)
		content_vbox.add_child(status_lbl)
	
	var title_str = "%s %s" % [panne.get("marque", "Inconnu"), panne.get("modele", "")]
	var title_lbl = _create_styled_label(title_str.to_upper(), 14, COLOR_TEXT_MAIN)
	content_vbox.add_child(title_lbl)
	
	var sub_str = "Immatriculation: %s" % panne.get("immatriculation", "---")
	var sub_lbl = _create_styled_label(sub_str, 11, COLOR_TEXT_DIM)
	content_vbox.add_child(sub_lbl)
	
	hbox.add_child(content_vbox)
	
	# 3. Date / Status
	var meta_vbox = VBoxContainer.new()
	meta_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	
	var date_str = _format_date(panne.get("createdAt", ""))
	var date_lbl = _create_styled_label(date_str, 11, COLOR_TEXT_DIM)
	date_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	meta_vbox.add_child(date_lbl)
	
	hbox.add_child(meta_vbox)
	
	item_panel.add_child(hbox)
	return item_panel

func _display_popup_center(popup_node: Control):
	get_tree().current_scene.add_child(popup_node)
	popup_node.z_index = 100
	
	# Centrer à l'écran
	var viewport_size = get_viewport_rect().size
	popup_node.position = (viewport_size - popup_node.custom_minimum_size) / 2

func _format_date(timestamp_str: String) -> String:
	if timestamp_str == "" or timestamp_str == "N/A":
		return "-"
	
	if "T" in timestamp_str:
		var parts = timestamp_str.split("T")
		var date_part = parts[0]
		var time_part = parts[1].split(".")[0].substr(0, 5)
		
		# Reformater la date
		var date_parts = date_part.split("-")
		if date_parts.size() == 3:
			return "%s/%s/%s %s" % [date_parts[2], date_parts[1], date_parts[0], time_part]
	
	return timestamp_str

func _close_popup():
	if popup_liste and is_instance_valid(popup_liste):
		popup_liste.queue_free()
		popup_liste = null
