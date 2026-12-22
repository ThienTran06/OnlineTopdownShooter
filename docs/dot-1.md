# Outpost · Thử trận, HUD, trang bị và Gorilla

Mục đích của menu **I** là dựng lại một tình huống trong vài giây. Bạn có thể thử vũ khí trên đảo boss hoặc xem cảnh báo cuối trận mà vẫn giữ nguyên các file cấu hình.

## Vào trận nhanh

1. Chạy **F5** trong Godot hoặc nhấn **Play** trên Web Debug. Nhấn **I** trong trận hoặc lúc chờ hồi sinh. Trận local tạm dừng khi menu mở. Nếu đang đếm ngược, bấm **Bắt đầu ngay**.
2. Thử **Bất tử → Đóng băng bot → Đảo boss → Gọi lại Gorilla → Boss 60%**. Chọn súng ở cột bên phải. Nhấn **I** hoặc **Esc** để tiếp tục. Đổi sang **Boss 30%** để xem nhịp bắn nhanh.
3. Muốn thử cờ, bấm **Cờ đỏ**, đóng menu, nhấn **F**. Mở lại menu rồi bấm vào vòng xanh trong căn cứ bên trái. Đóng menu và giữ **F** 5 giây khi đứng yên trong vòng. Dùng **G** để thả cờ hoặc **Trả hai cờ** để đưa cả hai về bia.
4. Bấm **00:10** để thử hiệu ứng đếm ngược cuối trận. Ô nhập số và các nút đặt **thời gian còn lại**, tính bằng giây. Thời gian đã trôi qua cũng quyết định phase giữa bản đồ.

### Các công cụ trong menu

| Nhóm | Cách dùng |
|---|---|
| Dịch chuyển | Nhấn vào bản đồ hoặc một trong năm lối tắt. Vòng trắng là bạn. Chấm màu nhỏ là loot. Nếu vị trí bị chặn, game tìm chỗ trống gần đó hoặc báo không thể đến. Dịch chuyển hủy tiến độ nộp cờ. |
| Trang bị | Lọc theo loại. Súng thay trực tiếp ô 1 hoặc 2 đã chọn, khẩu cũ ở ô đó bị bỏ trong trận thử. Thẻ và grenade thêm từng món theo giới hạn stack. Tên và mã R1–R5 dùng màu Drop Rank. |
| Sinh tồn | **Hồi HP** cũng hồi sinh ngay nếu đã chết. **Đầy đạn** nạp cả băng và dự phòng. **Đóng băng bot** vẫn cho phép thử boss. **Xóa hiệu ứng khói** dọn các đám khói đang có. |
| Loot | Đặt riêng Xanh, Đỏ và Giữa. Đổi tier tác động lần sinh tiếp theo. **Roll lại** thay ngay toàn bộ đồ tự nhiên, kể cả điểm còn cooldown. Đồ của người chơi và boss vẫn giữ nguyên. Chọn **Giữa · Tự động** để quay lại mốc điểm và thời gian. |
| Gorilla | **Gọi lại Gorilla** đặt một boss mới đầy máu ở đảo. Boss bị thay bằng công cụ này không rơi thưởng. Hạ boss trong trận mới có thưởng và đồng hồ hồi sinh. |

Menu chỉ bật khi khởi tạo trận Debug offline. Chơi lại sẽ đặt lại các tùy chỉnh. [Bắt phím I](../game/ui/demo_hud.gd) · [Nút và thao tác](../game/dev/dev_menu.gd) · [Bản đồ tương tác](../game/dev/dev_map.gd)

## Chỉnh loot trong Godot

Trên node gốc [OutpostMinimalPlaytest](../game/playtest/outpost_minimal_playtest.tscn), tìm **Loot Mode**.

- **Playtest** là mặc định. Game roll rank trước, sau đó phân bổ lại trọng số cho các loại có món ở rank vừa chọn. Vì hiện chỉ có súng từ R2 trở lên, các rank đó sẽ ra súng.
- **Strict** dùng đúng tỉ lệ súng 40%, thẻ 30%, grenade 20%, melee 10% rồi mới roll rank. Nếu thiếu một loại ở rank đó, game hiện nhãn như `Card-R3` và liệt kê các ô thiếu trong Output. Dùng để kiểm tra dữ liệu.
- **Fixed** dùng [các điểm đặt sẵn](../game/playtest/demo_loot.tscn). Gán một file `.tres` vào **Item Definition** cho từng điểm. Những món này chỉ sinh lại sau khi nhặt.

Mở [random_loot.tscn](../game/playtest/random_loot.tscn) để chỉnh 36 điểm, mỗi vùng có 12 điểm. Chọn một marker rồi **Ctrl+D**, di chuyển bằng **W** và đặt **Loot Area** thành Blue, Center hoặc Red. Thuộc tính này quyết định bảng roll ngay cả khi marker đã được kéo sang khu khác. Đặt trên nền đi được, tránh trùng tường và nước. **Cooldown Min / Max** mặc định là 10–25 giây sau khi nhặt hết. **Reroll Seconds** là 60 giây nếu không ai nhặt. Đồ người chơi thả tồn tại 180 giây.

Bổ sung mỗi resource mới đúng một lần vào **Items** trong [outpost_catalog.tres](../game/weapons/pickups/outpost_catalog.tres). Chỉnh **Drop Rank** và **Loot Weight** trên món đó. Menu I đọc cùng danh sách. Tier của súng và số sao của thẻ được cấu hình riêng. Màu rank từ 1 đến 5 lần lượt là xanh lá, xanh dương, tím, vàng, đỏ.

| Khu | Điều kiện đạt mốc | R1 | R2 | R3 | R4 | R5 |
|---|---|---:|---:|---:|---:|---:|
| 0a | Đội chưa để lọt cờ | 70 | 30 | 0 | 0 | 0 |
| 1a | Để lọt 1 cờ | 30 | 70 | 0 | 0 | 0 |
| 2a | Để lọt 2 cờ | 30 | 50 | 20 | 0 | 0 |
| 3a | Để lọt 3 cờ | 0 | 60 | 30 | 10 | 0 |
| 4a | Để lọt 4 cờ | 0 | 20 | 60 | 20 | 0 |
| 0b | Bắt đầu | 0 | 50 | 50 | 0 | 0 |
| 1b | Cả hai đạt 1 hoặc một đội đạt 2 hoặc đã qua 2 phút | 0 | 20 | 50 | 30 | 0 |
| 2b | Cả hai đạt 2 hoặc một đội đạt 3 hoặc đã qua 5 phút | 0 | 0 | 45 | 45 | 10 |
| 3b | Cả hai đạt 3 hoặc một đội đạt 4 hoặc đã qua 8 phút | 0 | 0 | 0 | 70 | 30 |

Các ô số là %. Bảng [loot_table.gd](../game/weapons/pickups/loot_table.gd) lưu trọng số. [demo_match.gd](../game/playtest/demo_match.gd) chọn mốc cao nhất đủ điều kiện. HUD hiện **LOOT 1–5** tương ứng với **0a–4a** của đội bạn. Tier súng lúc hồi sinh theo 5 mốc là **1, 1, 2, 3, 4**.

Kho hiện có 24 món gồm 20 súng, một thẻ, hai grenade và một dao. Cần ít nhất 12 món để lấp các ô trống của Strict, mỗi rank từ 2 đến 5 cần một thẻ, một grenade và một melee. Kế hoạch 41 món dành 5 món còn lại cho sự đa dạng ở đầu và giữa trận. 17 món bổ sung thuộc các nhóm triển khai sau.

## Chỉnh cảm giác chiến đấu

| Mở trong Inspector | Thông số cần thử |
|---|---|
| [Súng](../game/weapons/shared/gun_definition.gd) | **After Shot Speed Scale** 0,90 trong **After Shot Seconds** 0,30 giây cho súng không tự động. Phát tiếp theo làm mới thời gian. Với súng tự động và súng charge, chỉnh **Held Fire Move Speed Percent** và **Charge Move Speed Percent**. |
| Hiệu ứng va chạm trên resource súng | **Impact Pixel Distance** 70 px, **Impact Pixel Slide Seconds** 1 giây. Chỉnh Count, Scale hoặc đặt Count về 0 để tắt. Với beam duy trì, chỉnh **Turn Speed** theo độ/giây để đổi tốc độ bám chuột. |
| [Dao](../game/weapons/shared/knife_t1.tres) | **Reach**, **Width**, **Hit Time**, **Cooldown**, **Hit Stop**, **Trail Life**. [Chuyển động](../game/weapons/effects/floating_thrust.gd) lấy đà, đâm, khựng ngắn khi trúng và thu về. |
| [Frag](../game/weapons/shared/frag_t1.tres) và [Smoke](../game/weapons/shared/smoke_t1.tres) | **Prime Speed Scale** 0,80, **Pullback** 6 theo tọa độ nhân vật. **Throw Trail Time / Width / Color** là vệt của quả đang bay. Trail trong nhóm Frag dành cho mảnh. Giữ 1,5 giây đạt lực tối đa. Hết 4 giây kích hoạt tại tay. Đổi ô hoặc mở wheel để hủy. |
| [Thẻ nổ](../game/weapons/shared/explosion_card_t1.tres) | **Cast Speed Scale** 0,85 trong lúc niệm. |
| [Gorilla](../game/boss/gorilla.tscn) | Xuất hiện từ 2b. **Max Health** 1.500, **Mixed At** 0,60 xen kẽ bắn bám và quét, **Enraged At** 0,30 tăng nhịp bắn. Boss quay về hồi máu vẫn có thể nhận sát thương. |
| Gốc Outpost | **Hunters Per Team** tối đa 2, ưu tiên bảo vệ cờ. **Boss Respawn Seconds** 120. Rơi đúng một R4 và một R5. **Boss Drop Seconds** tạm đặt 90 giây để thử. |

## HUD giữa màn hình

[score_line.gd](../game/ui/score_line.gd) đặt dấu gạch giữa banner và vẽ hai điểm số cách nó **34 px** mỗi bên. **TEAM_X** là khoảng cách từ giữa đến tâm tên đội, mặc định 87 px. Độ nghiêng chỉ áp dụng cho chữ. [match_hud.tscn](../game/ui/match_hud.tscn) giữ chỗ cố định cho từng cờ, trạng thái và mũi tên. [field_hud.gd](../game/ui/field_hud.gd) vẽ nền, vệt ghi điểm, đồng hồ, loot và thanh HP. HP trên 50% xanh, từ 20% đến 50% cam, dưới 20% đỏ.

## Chạy Web local

Trong thư mục project, chạy `node tools/serve_web.mjs 8106 debug`. Mở [trang chơi trên máy](http://127.0.0.1:8106/), bấm **Play**. Dừng bằng **Ctrl+C**. Đổi `debug` thành `release` để thử bản khóa phím I. Hai thư mục đã xuất là `../TopdownFlag-Phase1/Web-Debug` và `../TopdownFlag-Phase1/Web-Release`. Với bản zip, giải nén để các file index.* nằm trực tiếp trong thư mục tương ứng. Không cần thay bản Preview cũ.

Đây là trận local với bot. Mở nhiều tab sẽ khởi tạo nhiều trận độc lập. [Kế hoạch Web và server](web-playtest.md) mô tả các việc tiếp theo. Bài thử WebGL 2.0 đã chạy trên Chrome với khói, boss và súng liên thanh. Cần đo thêm thời gian mỗi khung hình trên máy yếu và khi đông người trước khi tăng số hạt, lớp khói hay số đạn đồng thời.
