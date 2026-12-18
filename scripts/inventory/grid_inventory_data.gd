class_name GridInventoryData
extends Resource

signal inventory_changed
signal item_added(item: InventoryItemInstance)
signal item_removed(item: InventoryItemInstance)

@export var columns: int = 8
@export var rows: int = 5

var items: Array[InventoryItemInstance] = []
## Ma trận 2 chiều [x][y] lưu tham chiếu tới InventoryItemInstance đang chiếm ô (null nếu trống).
var grid_matrix: Array = []


func _init(p_columns: int = 8, p_rows: int = 5) -> void:
	columns = p_columns
	rows = p_rows
	initialize_grid()


## Khởi tạo lại ma trận lưới rỗng với kích thước columns x rows.
func initialize_grid() -> void:
	items.clear()
	grid_matrix.clear()
	for x in range(columns):
		var col: Array = []
		col.resize(rows)
		grid_matrix.append(col)


## Trả về kích thước chiếm ô theo trạng thái rotated truyền vào.
func _get_size_for_rotation(item_data: ItemData, rotated: bool) -> Vector2i:
	if rotated:
		return Vector2i(item_data.grid_size.y, item_data.grid_size.x)
	return item_data.grid_size


## Ghi hoặc xóa tham chiếu của item trên vùng lưới [pos, pos + size).
func _set_cells(item: InventoryItemInstance, pos: Vector2i, size: Vector2i, value: InventoryItemInstance) -> void:
	for x in range(pos.x, pos.x + size.x):
		for y in range(pos.y, pos.y + size.y):
			grid_matrix[x][y] = value


## Trả về vật phẩm đang nằm tại ô pos (null nếu ngoài biên hoặc ô trống).
func get_item_at(pos: Vector2i) -> InventoryItemInstance:
	if pos.x < 0 or pos.y < 0 or pos.x >= columns or pos.y >= rows:
		return null
	return grid_matrix[pos.x][pos.y]


## Kiểm tra xem có thể đặt item tại target_pos với trạng thái xoay rotated hay không.
func can_place_item(item: InventoryItemInstance, target_pos: Vector2i, rotated: bool) -> bool:
	if item == null or item.item_data == null:
		return false

	var size: Vector2i = _get_size_for_rotation(item.item_data, rotated)

	# Kiểm tra biên lưới
	if target_pos.x < 0 or target_pos.y < 0:
		return false
	if target_pos.x + size.x > columns or target_pos.y + size.y > rows:
		return false

	# Kiểm tra va chạm ô (bỏ qua chính item đang được di chuyển)
	for x in range(target_pos.x, target_pos.x + size.x):
		for y in range(target_pos.y, target_pos.y + size.y):
			var occupant: Variant = grid_matrix[x][y]
			if occupant != null and occupant != item:
				return false

	return true


## Tìm ô trống đầu tiên phù hợp cho item_data (ưu tiên chiều dọc, sau đó thử xoay ngang).
func find_first_available_slot(item_data: ItemData) -> Dictionary:
	if item_data == null:
		return { "found": false }

	var probe := InventoryItemInstance.new(item_data, 1)
	var is_square: bool = item_data.grid_size.x == item_data.grid_size.y

	for y in range(rows):
		for x in range(columns):
			var pos := Vector2i(x, y)
			if can_place_item(probe, pos, false):
				return { "found": true, "pos": pos, "rotated": false }
			if not is_square and can_place_item(probe, pos, true):
				return { "found": true, "pos": pos, "rotated": true }

	return { "found": false }


## Đặt mới hoặc di chuyển item tới target_pos với trạng thái xoay rotated.
func place_item(item: InventoryItemInstance, target_pos: Vector2i, rotated: bool) -> bool:
	if not can_place_item(item, target_pos, rotated):
		return false

	var is_new_item: bool = not items.has(item)

	# Nếu đang di chuyển vật phẩm đã có trong balo, xóa dấu vết ở các ô cũ trước.
	if not is_new_item:
		_set_cells(item, item.grid_pos, item.get_effective_size(), null)

	item.grid_pos = target_pos
	item.is_rotated = rotated
	_set_cells(item, item.grid_pos, item.get_effective_size(), item)

	if is_new_item:
		items.append(item)
		item_added.emit(item)

	inventory_changed.emit()
	return true


## Xóa một vật phẩm khỏi balo và giải phóng các ô nó đang chiếm.
func remove_item(item: InventoryItemInstance) -> bool:
	if item == null or not items.has(item):
		return false

	_set_cells(item, item.grid_pos, item.get_effective_size(), null)
	items.erase(item)
	item_removed.emit(item)
	inventory_changed.emit()
	return true


## Thêm số lượng vật phẩm vào balo (ưu tiên gộp stack cũ, phần dư tạo cụm mới ở ô trống).
## Trả về số lượng còn dư không thể nhét vào balo (0 nghĩa là đã nhặt hết).
func try_add_item(item_data: ItemData, amount: int = 1) -> int:
	if item_data == null or amount <= 0:
		return amount

	var remaining: int = amount
	var changed: bool = false

	# Bước 1: Gộp vào các cụm đang có nếu max_stack > 1
	if item_data.max_stack > 1:
		for existing in items:
			if existing.item_data == item_data and existing.quantity < item_data.max_stack:
				var space_left: int = item_data.max_stack - existing.quantity
				var to_add: int = mini(remaining, space_left)
				existing.quantity += to_add
				remaining -= to_add
				changed = true
				if remaining <= 0:
					break

	# Bước 2: Phần dư còn lại thì tìm ô trống để tạo cụm mới
	while remaining > 0:
		var slot: Dictionary = find_first_available_slot(item_data)
		if not slot.get("found", false):
			break

		var batch_qty: int = mini(remaining, item_data.max_stack)
		var new_item := InventoryItemInstance.new(item_data, batch_qty)
		if place_item(new_item, slot["pos"], slot["rotated"]):
			remaining -= batch_qty
			changed = false # place_item đã emit inventory_changed rồi
		else:
			break

	if changed:
		inventory_changed.emit()

	return remaining
