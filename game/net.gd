class_name Net extends Node
var host := true
func tick(_dt: float) -> void: pass
func saw(_k: String, _d: Array) -> void: pass
func saw_bolt(_b: Battle.Bolt) -> void: pass
func gain(_s: Soldier, _w: String, _n: int) -> void: pass
func input(_s: Soldier) -> void: pass
func seat_all() -> void: pass
