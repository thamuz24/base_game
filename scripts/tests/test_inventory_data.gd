extends Node


func _ready() -> void:
	print("=== TEST GIAI ĐOẠN 1: CORE DATA & ITEM DATABASE ===")

	# 1. Kiểm tra ItemDatabase
	var ids := ItemDatabase.get_all_ids()
	print("1. ItemDatabase đã nạp (%d items): %s" % [ids.size(), str(ids)])
	assert(ids.size() == 4, "Phải nạp đủ 4 item mẫu")

	var potion := ItemDatabase.get_item(&"potion_hp")
	var sword := ItemDatabase.get_item(&"sword_iron")
	var armor := ItemDatabase.get_item(&"armor_leather")
	var helmet := ItemDatabase.get_item(&"helmet_iron")
	assert(potion != null and sword != null and armor != null and helmet != null)

	# 2. Khởi tạo balo 8x5
	var inv := GridInventoryData.new(8, 5)
	inv.inventory_changed.connect(func(): print("   [Signal] inventory_changed phát ra!"))

	# 3. Nhặt 15 bình máu (max_stack = 10 -> thành 2 cụm: 10 và 5)
	var leftover_potion := inv.try_add_item(potion, 15)
	print("2. Nhặt 15 bình máu -> Còn dư: %d (Tổng cụm trong balo: %d)" % [leftover_potion, inv.items.size()])
	assert(leftover_potion == 0)
	assert(inv.items.size() == 2)

	# 4. Nhặt thêm kiếm (1x3), giáp (2x2), mũ (1x1)
	assert(inv.try_add_item(sword, 1) == 0)
	assert(inv.try_add_item(armor, 1) == 0)
	assert(inv.try_add_item(helmet, 1) == 0)
	_print_grid(inv)

	# 5. Kiểm tra di chuyển & xoay kiếm (1x3 -> 3x1)
	var sword_inst: InventoryItemInstance = null
	for it in inv.items:
		if it.item_data == sword:
			sword_inst = it
			break
	assert(sword_inst != null)

	# Thử đặt kiếm đè lên bình máu tại (0, 0) -> phải false
	var can_overlap := inv.can_place_item(sword_inst, Vector2i(0, 0), false)
	print("3. Thử đặt kiếm đè lên ô (0,0): %s" % str(can_overlap))
	assert(can_overlap == false)

	# Thử di chuyển kiếm xuống 1 ô (trùng lên chính ô cũ của nó) -> phải true
	var self_overlap_pos := sword_inst.grid_pos + Vector2i(0, 1)
	var can_move_self := inv.can_place_item(sword_inst, self_overlap_pos, false)
	print("4. Thử dịch kiếm xuống 1 ô (chồng lên chính nó): %s" % str(can_move_self))
	assert(can_move_self == true)

	# Xoay kiếm 90 độ và đặt ở hàng dưới cùng (x=0, y=4) -> kích thước thành 3x1
	var rotated_ok := inv.place_item(sword_inst, Vector2i(0, 4), true)
	print("5. Xoay kiếm 90 độ và đặt tại (0, 4): %s" % str(rotated_ok))
	assert(rotated_ok == true)
	_print_grid(inv)

	# 6. Xóa mũ khỏi balo
	var helmet_inst := inv.get_item_at(Vector2i(5, 0))
	if helmet_inst != null and helmet_inst.item_data == helmet:
		var removed := inv.remove_item(helmet_inst)
		print("6. Xóa mũ tại (5, 0): %s" % str(removed))
		assert(removed == true)

	# 7. Nhét đầy balo bằng áo giáp 2x2 cho tới khi không còn chỗ
	var armors_added := 0
	while inv.try_add_item(armor, 1) == 0:
		armors_added += 1
	print("7. Đã nhét thêm %d áo giáp 2x2 cho tới khi đầy balo." % armors_added)
	_print_grid(inv)

	var full_slot := inv.find_first_available_slot(armor)
	print("8. Tìm chỗ cho áo giáp khi đầy -> found: %s" % str(full_slot.get("found", false)))
	assert(full_slot.get("found", false) == false)

	print("=== TẤT CẢ KIỂM TRA GIAI ĐOẠN 1 ĐỀU ĐẠT! ===")
	if DisplayServer.get_name() == "headless":
		get_tree().quit()


func _print_grid(inv: GridInventoryData) -> void:
	print("   --- Trạng thái lưới (%dx%d) ---" % [inv.columns, inv.rows])
	for y in range(inv.rows):
		var row_str := "   "
		for x in range(inv.columns):
			var it := inv.get_item_at(Vector2i(x, y))
			if it == null:
				row_str += "[ . ] "
			else:
				var short_id := String(it.item_data.id).substr(0, 3).to_upper()
				row_str += "[%s] " % short_id
		print(row_str)
