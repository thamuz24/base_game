# Hệ thống Balo Lưới Đa Kích Thước (Spatial Grid Inventory)

Hệ thống cho phép lưu trữ vật phẩm với nhiều kích thước khác nhau (ví dụ: bình máu `1x1`, kiếm dài `1x3`, áo giáp `2x2`), hỗ trợ xoay 90 độ, tự động tìm vị trí trống và tối ưu thao tác cảm ứng trên Mobile.

---

## 1. Kiến trúc Dữ liệu (Tách biệt hoàn toàn khỏi UI)

### A. `ItemData` (kế thừa `Resource`)
Định nghĩa thông số tĩnh của một loại vật phẩm (lưu thành các file `.tres` trong `res://data/items/`).
* `id: StringName` — Mã định danh duy nhất (dùng để đồng bộ mạng và lưu file Save).
* `display_name: String` — Tên hiển thị.
* `icon: Texture2D` — Hình ảnh hiển thị trong balo.
* `grid_size: Vector2i` — Kích thước chiếm ô mặc định (ví dụ: `Vector2i(1, 3)`).
* `max_stack: int` — Số lượng tối đa trong 1 ô/cụm (thường là `1` với trang bị, `> 1` với vật phẩm tiêu hao `1x1`).
* `equipment_slot: EquipmentSlot` — Enum (`NONE`, `HEAD`, `BODY`, `LEGS`, `MAIN_HAND`).
* `equipped_texture: Texture2D` — Sprite sheet hoặc texture hiển thị lên nhân vật khi trang bị.

### B. `InventoryItemInstance` (kế thừa `RefCounted` hoặc `Resource`)
Đại diện cho một vật phẩm cụ thể đang nằm trong balo của người chơi.
* `item_data: ItemData` — Tham chiếu tới dữ liệu gốc.
* `grid_pos: Vector2i` — Tọa độ ô góc trên-trái trong lưới balo.
* `is_rotated: bool` — Trạng thái xoay 90 độ.
* `quantity: int` — Số lượng hiện tại.
* **Hàm phụ trợ `get_effective_size() -> Vector2i`:**
  * Nếu `is_rotated == false`: trả về `item_data.grid_size`.
  * Nếu `is_rotated == true`: trả về `Vector2i(item_data.grid_size.y, item_data.grid_size.x)`.

### C. `GridInventoryData` (kế thừa `Resource`)
Quản lý toàn bộ trạng thái của một chiếc balo.
* `columns: int` (ví dụ: `8`) và `rows: int` (ví dụ: `5`).
* `items: Array[InventoryItemInstance]` — Danh sách các vật phẩm đang chứa.
* `grid_matrix: Array` — Mảng 2 chiều `[x][y]` lưu tham chiếu tới `InventoryItemInstance` đang chiếm giữ ô đó (`null` nếu ô trống).
* **Signals:** `inventory_changed()`, `item_added(item)`, `item_removed(item)`.

---

## 2. Các thuật toán cốt lõi

1. **`can_place_item(item: InventoryItemInstance, target_pos: Vector2i, rotated: bool) -> bool`:**
   * Tính `size` dựa trên tham số `rotated`.
   * Kiểm tra biên: `target_pos.x >= 0`, `target_pos.y >= 0`, `target_pos.x + size.x <= columns`, `target_pos.y + size.y <= rows`.
   * Duyệt qua toàn bộ các ô `(x, y)` trong vùng hình chữ nhật `[target_pos, target_pos + size)`. Nếu có bất kỳ ô nào khác `null` **và** khác chính `item` đang được di chuyển $\rightarrow$ trả về `false`.

2. **`find_first_available_slot(item_data: ItemData) -> Dictionary`:**
   * Dùng khi nhân vật nhặt đồ dưới đất.
   * Duyệt `y` từ `0` đến `rows - 1`, `x` từ `0` đến `columns - 1`:
     * Kiểm tra đặt theo chiều dọc (`rotated = false`). Nếu hợp lệ, trả về `{ "found": true, "pos": Vector2i(x, y), "rotated": false }`.
     * Nếu vật phẩm không phải hình vuông (`grid_size.x != grid_size.y`), kiểm tra tiếp chiều ngang (`rotated = true`). Nếu hợp lệ, trả về `{ "found": true, "pos": Vector2i(x, y), "rotated": true }`.
   * Nếu không còn chỗ, trả về `{ "found": false }`.

---

## 3. Tối ưu Giao diện & Trải nghiệm Cảm ứng (Mobile UX)

Trên màn hình điện thoại nhỏ, ngón tay người dùng sẽ che khuất vị trí thả vật phẩm. UI cần xử lý như sau:
* **Cấu trúc `GridInventoryUI`:**
  * `BackgroundGrid` (`GridContainer`): Vẽ các ô nền vuông cố định (ví dụ `32x32 px` theo tỉ lệ pixel art).
  * `HighlightLayer` (`Control`): Vẽ các ô màu bán trong suốt (Xanh lá = đặt được, Đỏ = bị vướng) ngay bên dưới vị trí vật phẩm đang kéo.
  * `ItemsLayer` (`Control`): Chứa các node hiển thị icon vật phẩm đặt tự do theo tọa độ `grid_pos * cell_size` và xoay góc `90°` nếu `is_rotated == true`.
* **Thao tác điều khiển Mobile:**
  * Khi người chơi chạm và giữ (Drag) một vật phẩm, tự động hiện nút **"Xoay (Rotate)"** ở góc thuận tiện cho ngón tay còn lại bấm vào để xoay vật phẩm ngay trong lúc đang kéo.
  * Hỗ trợ chạm đúp (Double-tap) vào vật phẩm để tự động mặc nhanh vào ô trang bị tương ứng hoặc sử dụng vật phẩm tiêu hao.