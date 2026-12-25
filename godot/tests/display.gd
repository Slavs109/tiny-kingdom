extends SceneTree
const World=preload("res://world.gd")

func _initialize():
	for pair in [[-1,60],[48,30],[59.94,60],[90,60],[119.9,120],[144,120]]:
		if World.screen_limit(pair[0])!=pair[1]:
			quit(1)
			return
	for row in [[120,95,120],[120,75,60],[60,58,60],[60,32,30],[30,30,30]]:
		if World.sustainable(row[0],row[1])!=row[2]:
			quit(1)
			return
	print("Display policy passed 11 checks")
	quit()
