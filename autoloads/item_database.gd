extends Node

const ITEMS_DIR := "res://data/items/"

## Từ điển tra cứu nhanh: StringName -> ItemData
var _items: Dictionary = {}


func _ready() -> void:
	reload_items()


## Quét toàn bộ file .tres trong res://data/items/ và nạp vào bộ nhớ.
func reload_items() -> void:
	_items.clear()
	var dir := DirAccess.open(ITEMS_DIR)
	if dir == null:
		push_warning("ItemDatabase: Không thể mở thư mục '%s'." % ITEMS_DIR)
		return

	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			# Xử lý hậu tố .remap khi project được export ra bản build
			var clean_name := file_name.trim_suffix(".remap")
			if clean_name.ends_with(".tres"):
				var res := ResourceLoader.load(ITEMS_DIR + clean_name)
				if res is ItemData and res.id != &"":
					if _items.has(res.id):
						push_warning("ItemDatabase: Trùng lặp id '%s' ở file '%s'." % [res.id, clean_name])
					_items[res.id] = res
		file_name = dir.get_next()
	dir.list_dir_end()


## Trả về ItemData theo id, hoặc null nếu không tồn tại.
func get_item(id: StringName) -> ItemData:
	return _items.get(id, null)


## Trả về toàn bộ danh sách id đã nạp.
func get_all_ids() -> Array:
	return _items.keys()
