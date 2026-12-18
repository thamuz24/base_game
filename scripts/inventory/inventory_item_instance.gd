class_name InventoryItemInstance
extends RefCounted

## Tham chiếu tới dữ liệu gốc của vật phẩm.
var item_data: ItemData
## Tọa độ ô góc trên-trái trong lưới balo.
var grid_pos: Vector2i = Vector2i.ZERO
## Trạng thái xoay 90 độ.
var is_rotated: bool = false
## Số lượng hiện tại trong cụm.
var quantity: int = 1


func _init(p_data: ItemData = null, p_quantity: int = 1) -> void:
	item_data = p_data
	quantity = p_quantity


## Trả về kích thước thực tế trên lưới sau khi tính trạng thái xoay 90 độ.
func get_effective_size() -> Vector2i:
	if item_data == null:
		return Vector2i.ONE
	if is_rotated:
		return Vector2i(item_data.grid_size.y, item_data.grid_size.x)
	return item_data.grid_size
