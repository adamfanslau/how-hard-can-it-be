class_name CrateGrip
extends Interactable
## Where the hero takes hold of a crate, to push it and to pull it
## (`Handling.grab`). The crate adds one to itself.

## How far from a side of the crate the hero may stand and still take hold.
const SLACK: float = 0.45

var crate: Crate


func _init() -> void:
	reach = 1.1


func can_interact(hero: Hero) -> bool:
	if not enabled or not Handling.grab or hero.carrying != null or not hero.is_on_floor():
		return false
	return hero.gripping() == crate or side(hero) != Vector3.ZERO


func prompt_for(hero: Hero) -> String:
	return "Let go" if hero.gripping() == crate else "Take hold of the crate"


func interact(hero: Hero) -> void:
	if hero.gripping() == crate:
		hero.release()
	else:
		hero.grip(crate, side(hero))


## The way the hero would push from where it stands, or nothing if it is not
## beside one of the crate's sides.
func side(hero: Hero) -> Vector3:
	var offset: Vector3 = crate.global_position - hero.global_position
	var along: Vector3 = (
		Vector3(signf(offset.x), 0.0, 0.0)
		if absf(offset.x) > absf(offset.z)
		else Vector3(0.0, 0.0, signf(offset.z))
	)
	if crate.is_pushed_from(hero.global_position, along, Hero.RADIUS, SLACK):
		return along
	return Vector3.ZERO
