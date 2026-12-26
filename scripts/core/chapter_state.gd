extends RefCounted
enum Stage { GATHER, PASTURE, WATER, LOST, RETURN, COMPLETE }
var stage: int = Stage.GATHER
const TITLES := [
	"Rassemble le troupeau",
	"Conduis les brebis au pâturage",
	"Conduis-les à l’eau",
	"Retrouve la brebis égarée",
	"Ramène les dix brebis à l’enclos",
	"Chapitre terminé !",
]
const HINTS := [
	"Approche les neuf brebis, puis appuie sur E ou ESPACE.",
	"Rejoins les grands arbres au nord avec les neuf brebis.",
	"Rejoins le bassin bleu à l’ouest avec ton troupeau.",
	"Explore les rochers à l’est. Appelle la brebis avec E.",
	"Retourne à l’enclos ocre au sud avec les dix brebis.",
	"Fidèle dans les petites choses. R pour recommencer.",
]

func evaluate(recruited: int, nearby: int, at_goal: bool) -> bool:
	var previous := stage
	match stage:
		Stage.GATHER:
			if recruited >= 9:
				stage = Stage.PASTURE
		Stage.PASTURE, Stage.WATER:
			if at_goal and nearby >= 9:
				stage += 1
		Stage.LOST:
			if recruited >= 10:
				stage = Stage.RETURN
		Stage.RETURN:
			if at_goal and nearby >= 10:
				stage = Stage.COMPLETE
	return previous != stage
