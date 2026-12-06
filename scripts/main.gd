extends Node2D
## Стартовая сцена-заглушка. Показывает номер сборки в левом нижнем углу.

func _ready() -> void:
	$Version.text = BuildInfo.VERSION
