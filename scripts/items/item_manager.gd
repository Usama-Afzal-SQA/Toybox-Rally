extends Node
class_name ItemManager

const PROJECTILE_SCENE := preload("res://scenes/items/projectile.tscn")

var items: Array[Resource] = [
	preload("res://resources/items/zip_burst.tres"),
	preload("res://resources/items/bubble_guard.tres"),
	preload("res://resources/items/crayon_bolt.tres")
]
var hud: Node

func register_kart(kart: Node) -> void:
	if not kart.item_requested.is_connected(_on_kart_item_requested):
		kart.item_requested.connect(_on_kart_item_requested)

func assign_random_item(kart: Node) -> void:
	var total_weight := 0.0
	for item: Resource in items:
		total_weight += item.pickup_weight
	var roll := randf() * total_weight
	for item: Resource in items:
		roll -= item.pickup_weight
		if roll <= 0.0:
			kart.set_item(item)
			break
	if kart.item_resource == null and not items.is_empty():
		kart.set_item(items[0])
	if hud and hud.has_method("show_item_pickup") and kart.is_player:
		hud.show_item_pickup(kart.item_resource)
	SfxPlayer.play_pickup()

func _on_kart_item_requested(kart: Node) -> void:
	var item: Resource = kart.consume_item()
	if item == null:
		return
	match item.item_id:
		"zip_burst":
			kart.apply_boost(1.35, 1.2)
		"bubble_guard":
			kart.activate_shield(4.0)
		"crayon_bolt":
			_spawn_projectile(kart)
	if hud and hud.has_method("clear_item") and kart.is_player:
		hud.clear_item()

func _spawn_projectile(kart: Node3D) -> void:
	var projectile := PROJECTILE_SCENE.instantiate()
	var forward := -kart.global_transform.basis.z
	kart.get_parent().add_child(projectile)
	projectile.global_position = kart.global_position + forward * 1.8 + Vector3.UP * 0.75
	projectile.launch(kart, forward)
