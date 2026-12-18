class_name ItemData
extends Resource

## Loại ô trang bị tương ứng trên nhân vật.
enum EquipmentSlot {
	NONE,
	HEAD,
	BODY,
	LEGS,
	MAIN_HAND,
}

## Mã định danh duy nhất (dùng để tra cứu, đồng bộ mạng và lưu file Save).
@export var id: StringName = &""
@export var display_name: String = ""
@export var icon: Texture2D
## Kích thước chiếm ô mặc định trên lưới balo (rộng x cao).
@export var grid_size: Vector2i = Vector2i(1, 1)
## Số lượng tối đa trong 1 cụm (1 với trang bị, > 1 với vật phẩm tiêu hao).
@export_range(1, 999) var max_stack: int = 1
@export var equipment_slot: EquipmentSlot = EquipmentSlot.NONE
## Sprite sheet hoặc texture hiển thị lên nhân vật khi trang bị.
@export var equipped_texture: Texture2D
