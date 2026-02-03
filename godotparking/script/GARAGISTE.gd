extends CharacterBody2D

@export var vitesse = 150.0 
@onready var camera = $Camera2D
@onready var anim = $AnimatedSprite2D

func _physics_process(_delta):
	# 1. Gestion du mouvement
	var direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direction * vitesse
	move_and_slide()
	
	# --- AJOUT: Limitation du déplacement ---
	if has_node("ZoneDeplacement"):
		var z = $ZoneDeplacement
		var r = z.get_global_rect()
		# On compense le décalage (offset) visuel du personnage
		var offset = anim.position
		global_position.x = clamp(global_position.x, r.position.x - offset.x, r.end.x - offset.x)
		global_position.y = clamp(global_position.y, r.position.y - offset.y, r.end.y - offset.y)
	# ----------------------------------------

	# 2. Gestion des animations (on ne touche plus à la rotation)
	update_animation(direction)

func _process(_delta):
	# 3. Gestion du zoom smooth
	var zoom_cible = Vector2(1.2, 1.2)
	if velocity.length() > 0:
		zoom_cible = Vector2(1.1, 1.1) 
	else:
		zoom_cible = Vector2(1.2, 1.2)
	
	camera.zoom = camera.zoom.lerp(zoom_cible, 0.05)

func update_animation(direction):
	if direction.length() == 0:
		anim.stop()
		# On remet l'image de départ quand on s'arrête
		anim.frame = 0
		return

	anim.play()
	
	# Calcul de l'angle pour choisir la bonne animation parmi tes 4 créées
	var angle = rad_to_deg(direction.angle())
	
	if angle > -45 and angle <= 45:
		anim.animation = "walk_right"
	elif angle > 45 and angle <= 135:
		anim.animation = "walk_down"
	elif angle > -135 and angle <= -45:
		anim.animation = "walk_up"
	else:
		# Attention : ton animation s'appelle "walkleft" sans underscore
		anim.animation = "walkleft"
