class_name Handle
extends Interactable
## The place on a bigger part where the hero uses it: a valve's wheel. The
## part adds one to itself and says what it does. A handle knows nothing of
## the part it is on: two scripts that name each other are not always let go
## of when the game quits.

signal used(hero: Hero)

## Asked whether it can be used now, and what the prompt should say: set by
## the part. Each is given the hero.
var usable: Callable
var words: Callable


func can_interact(hero: Hero) -> bool:
	return enabled and (not usable.is_valid() or usable.call(hero))


func prompt_for(hero: Hero) -> String:
	return words.call(hero) if words.is_valid() else prompt


func interact(hero: Hero) -> void:
	used.emit(hero)
