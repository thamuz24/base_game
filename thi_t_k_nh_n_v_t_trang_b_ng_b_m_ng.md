# Hệ thống Nhân vật Trang bị Trực quan & Đồng bộ Mạng

Tài liệu mô tả cách tổ chức node nhân vật 2D Pixel Art để hiển thị trang phục/vũ khí thay đổi theo thời gian thực và đồng bộ mượt mà giữa chế độ Offline và Online.

---

## 1. Cấu trúc Scene `Player.tscn` (Modular Layered Paper-Doll)

Thay vì vẽ sẵn mọi tổ hợp quần áo và vũ khí, nhân vật được chia thành các lớp `Sprite2D` xếp chồng lên nhau và dùng chung một bộ điều khiển hoạt ảnh:

```text
Player (CharacterBody2D)
├── CollisionShape2D            # Va chạm vật lý dưới chân nhân vật (Top-Down)
├── VisualRig (Node2D)          # Lật scale.x = -1 khi quay trái (hoặc đổi hướng 4/8 chiều)
│   ├── BodySprite (Sprite2D)   # Lớp 0: Cơ thể gốc (da, mắt)
│   ├── PantsSprite (Sprite2D)  # Lớp 1: Quần
│   ├── ArmorSprite (Sprite2D)  # Lớp 2: Áo giáp
│   ├── HelmetSprite (Sprite2D) # Lớp 3: Mũ / Tóc
│   └── WeaponPivot (Node2D)    # Đặt tại tâm vai, xoay theo góc ngắm của Joystick/Chuột
│       └── WeaponSocket (Marker2D) # Vị trí bàn tay cầm vũ khí
│           └── WeaponVisual (Sprite2D) # Hình ảnh vũ khí đang trang bị
│               └── HitboxComponent (Area2D) # Vùng gây sát thương khi vung vũ khí
├── AnimationPlayer             # Điều khiển frame_coords đồng bộ cho tất cả Sprite2D
├── EquipmentManager (Node)     # Lưu trạng thái đồ đang mặc & cập nhật Texture cho VisualRig
├── MultiplayerSynchronizer     # Đồng bộ vị trí, trạng thái animation & ID trang bị qua mạng
└── Camera2D                    # Chỉ kích hoạt (enabled = true) với nhân vật của local player
```

### Nguyên tắc đồng bộ Animation giữa các lớp quần áo:
* Tất cả các Sprite Sheet của `Body`, `Pants`, `Armor`, `Helmet` phải có **cùng kích thước lưới frame (Hframes x Vframes)** và cùng thứ tự hành động (Idle, Walk, Attack).
* Trong `AnimationPlayer`, tạo track điều khiển thuộc tính `frame_coords` đồng thời cho cả 4 node `Sprite2D`. Khi thay đổi trang phục, chỉ cần gán lại `texture = item_data.equipped_texture` là quần áo mới tự động khớp 100% chuyển động chân tay.

---

## 2. Cơ chế Đồng bộ Offline & Online (`NetworkManager`)

Sử dụng chung một luồng xử lý mạng duy nhất để tránh trùng lặp code:

1. **Khởi tạo kết nối (`NetworkManager.gd`):**
   * **Chế độ Offline:**
     ```gdscript
     var peer = OfflineMultiplayerPeer.new()
     multiplayer.multiplayer_peer = peer
     ```
   * **Chế độ Online (Host):**
     ```gdscript
     var peer = ENetMultiplayerPeer.new()
     peer.create_server(PORT, MAX_PLAYERS)
     multiplayer.multiplayer_peer = peer
     ```
   * **Chế độ Online (Client):**
     ```gdscript
     var peer = ENetMultiplayerPeer.new()
     peer.create_client(ip_address, PORT)
     multiplayer.multiplayer_peer = peer
     ```

2. **Đồng bộ Trang bị & Ngoại hình qua mạng:**
   * `EquipmentManager` lưu danh sách ID các món đồ đang mặc dưới dạng biến đồng bộ (ví dụ: `equipped_ids: Dictionary = { "HEAD": &"", "BODY": &"", "LEGS": &"", "MAIN_HAND": &"" }`).
   * Khi người chơi mặc hoặc tháo đồ:
     * Client gửi yêu cầu lên Server qua hàm `@rpc("any_peer", "call_local", "reliable")`.
     * Server xác nhận món đồ có trong balo của người chơi đó, cập nhật `equipped_ids` và phát RPC `@rpc("authority", "call_local", "reliable")` tới tất cả các máy trong phòng.
     * Các máy nhận được `equipped_ids` mới sẽ tra cứu trong `ItemDatabase` (Autoload) để lấy `equipped_texture` và cập nhật lên `VisualRig` của nhân vật tương ứng.

3. **Lưu trữ dữ liệu (`SaveManager.gd`):**
   * Chỉ lưu dữ liệu thô (Primitive types) sang file JSON tại `user://player_save.json`:
     * Vị trí nhân vật (`x, y`).
     * Danh sách vật phẩm trong balo: mảng các object `{ "id": "sword_iron", "x": 0, "y": 0, "rot": false, "qty": 1 }`.
     * Danh sách ID trang bị đang mặc trên người.
   * Khi tải game, `SaveManager` đọc lại JSON và dùng `ItemDatabase` để tái tạo lại toàn bộ `InventoryItemInstance` và `EquipmentManager`.