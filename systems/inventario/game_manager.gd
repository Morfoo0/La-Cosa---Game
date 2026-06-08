extends Node

signal flor_recolectada(total: int)

var flores := 0

func recolectar_flor():
	flores += 1
	flor_recolectada.emit(flores)
	print("Flores: %d" % flores)
