extends StaticBody3D
# Всё, на что можно нажать E.

var prompt = "Использовать"
var action = Callable()

func interact():
	if action.is_valid():
		action.call()
