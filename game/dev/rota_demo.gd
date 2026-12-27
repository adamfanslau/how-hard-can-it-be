extends Node
## For a clip of the rota (`make rota-shots`): the week after two shifts, the
## second of them just finished. Its stamp comes down; then the choice goes
## along the week, tries a shift that is not open yet, and comes back.

const ROTA: PackedScene = preload("res://ui/rota.tscn")
## Each step: how long to wait, then how far to move (0 presses Clock in).
const STEPS: Array[Array] = [
	[2.4, 1], [0.8, 0], [1.3, 1], [0.7, 0], [1.2, -1], [0.5, -1], [0.5, -1], [1.0, -1], [1.0, 1]
]


func _ready() -> void:
	Progress.pretend(2)
	Progress.fresh = Shift.ORDER[1]
	var rota: Rota = ROTA.instantiate()
	add_child(rota)
	for step: Array in STEPS:
		await get_tree().create_timer(step[0]).timeout
		if step[1] == 0:
			# Only ever on a card that is shut: an open one would leave the rota.
			if not Progress.is_open(rota.chosen()):
				rota.enter()
		else:
			rota.step(step[1])
