extends Area2D

@export var speed: float = 600.0
@export var damage: int = 10
var direction: Vector2 = Vector2.ZERO

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	
func _on_body_entered(body: Node) -> void:
	if not is_instance_valid(body): return
	
	# PENTING: Jangan hancurkan peluru jika menyentuh penembak (Player)
	if body.is_in_group("Player"):
		return
		
	# FILTER AKURASI: Cek grup musuh di editor
	if body.is_in_group("Musuh"):
		EventBus.peluru_kena_musuh.emit()
		
	if body.has_method("take_damage"):
		body.take_damage(damage)
	
	queue_free()

func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	queue_free()
