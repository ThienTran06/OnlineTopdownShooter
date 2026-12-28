# TopdownFlag trên Web · Từ nút Play đến trận hai người

> [Bản Web đợt 1](dot-1.md) có hai gói mới. Chạy `node tools/serve_web.mjs 8106 debug` để thử menu **I** hoặc `node tools/serve_web.mjs 8106 release` để thử bản khóa menu. Cổng 8096 bên dưới dành cho bản Preview cũ.

**Bản này chơi được một mình trên trình duyệt.** Mở [Play trên máy đang phát bản thử](http://127.0.0.1:8096/), bấm **Play**, chờ 3 giây. Bạn ở đội xanh với 500 HP, đối đầu 5 bot đỏ. Trận dài 10 phút hoặc kết thúc khi một bên đạt 5 điểm. Scene hiện đặt hồi sinh 5 giây. F5 vào thẳng đếm ngược để thử nhanh.

Hai người mở cùng trang hiện nhận hai bản game độc lập. Trang Web chuyển file đến trình duyệt. Để hai người thấy nhau, cần thêm một tiến trình giữ trận chung và một kết nối từ mỗi trình duyệt tới tiến trình đó.

## 1. Chạy lại bản đã xuất

Bản xuất nằm tại `D:\Godot project\Online2dShooter\TopdownFlag-Web-Preview\`. Gói chia sẻ ngay cạnh đó là `TopdownFlag-Web-Preview.zip`. Nếu trang chưa mở được, chạy trong PowerShell với Node.js đã có trên máy.

```powershell
Set-Location -LiteralPath 'D:\Godot project\Online2dShooter\topdown-flag'
node .\tools\serve_web.mjs
```

Mở [http://127.0.0.1:8096/](http://127.0.0.1:8096/). Giữ PowerShell mở và nhấn **Ctrl+C** khi muốn dừng tiến trình chạy từ terminal. Nếu cổng bận, thử link trước. Có thể dùng `node .\tools\serve_web.mjs 8097` rồi mở cổng 8097. Tiến trình chạy ẩn từ lần bàn giao sẽ dừng khi khởi động lại máy. Để dừng sớm, trong Task Manager → Details bật cột **Command line**, xác nhận đúng tiến trình Node chạy `tools/serve_web.mjs` và đúng cổng trước khi dừng.

[Máy chủ xem thử](../tools/serve_web.mjs) chỉ nghe trên máy này và chỉ phục vụ nhóm file `index.*` của bản đã xuất. Mở trực tiếp `file:///.../index.html` có thể bị trình duyệt chặn. Gửi link 127.0.0.1 cho bạn bè sẽ trỏ về máy của chính họ.

### Chơi thử trong 2 phút

- Di chuyển bằng **WASD**, nhắm chuột, bắn chuột trái và **R** nạp đạn. Đi gần đồ và bấm **F**. Dùng **1–5** chọn ô. **Tab** bật bảng điểm, **Esc** mở và đóng menu. Trên Chrome Windows, dùng **F11** để bật hoặc tắt toàn màn hình trình duyệt. **Mở rộng** chỉ phóng khung chơi trong trang. Nếu trình duyệt tích hợp không hỗ trợ F11, mở cùng địa chỉ trong Chrome.
- Trong bản Debug đợt 1, nhấn **I**, lọc **Lựu đạn** rồi chọn Frag hoặc Smoke. Nếu nhặt trên map, dùng **F** rồi bấm **5**. Chuột phải mở vòng chọn, chuột trái chọn loại. Giữ chuột trái để kéo lùi, đủ lực sau 1,5 giây. Thả để ném, đổi ô hoặc mở vòng chọn để hủy. Hết 4 giây tính từ khi giữ thì kích hoạt ngay cả khi còn trên tay, trừ một quả.
- **F** nhặt cờ. **G** thả cờ. Khi mang cờ địch, đứng yên trong vòng ghi điểm của đội mình, giữ F đủ 5 giây. Khi mang cờ nhà, chạm bia nhà để gắn lại. Điểm, loot, thông báo và minimap cập nhật theo diễn biến.
- Để xem 10 giây cuối trong Godot, bấm **I → 00:10 → I** khi đã vào trận.

## 2. Tự xuất và chia sẻ bản chơi với bot

1. Mở `project.godot` bằng Godot **4.7.2 Standard**. Trong **Editor → Manage Export Templates**, kiểm tra bộ template cùng phiên bản. Dùng bản Standard cho quy trình GDScript này.
2. Vào **Project → Export → Web Demo**. Preset có sẵn dùng Compatibility, WebGL 2.0 và tắt **Thread Support**. Web dùng **Canvas Items / Keep**. 1280 × 720 là khung bố cục. Godot vẽ trực tiếp theo số pixel của canvas trình duyệt. Desktop dùng **Canvas Items / Expand**. Màn hình khác 16:9 có thể có dải trống ở cạnh. [Tài liệu xuất Web của Godot](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html).
3. Nhấn **Export Project**, bỏ **Export With Debug** nếu muốn bản release. Chọn `../TopdownFlag-Web-Preview/index.html` ngoài thư mục project. Giữ chung tên gốc index cho toàn bộ file. Có thể xuất từ terminal bằng lệnh sau tại thư mục project, khi thư mục đầu ra đã có sẵn.

```powershell
& 'D:\Godot project\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --export-release 'Web Demo' '../TopdownFlag-Web-Preview/index.html'
```

4. Mở trang local, **Ctrl+F5** sau mỗi lần xuất lại. Kiểm tra Console, Network và thử nút Play, di chuyển, bắn, nhặt, chết, hồi sinh, Tab, Esc, phóng toàn màn hình. Khi cần bảo đảm đóng gói sạch, xuất từ thư mục chỉ có `project.godot`, `export_presets.cfg`, `icon.svg` cùng file import, `game/` và `assets/Chosen assets from raw assets and gen assets/` như bản bàn giao. Không đưa kho raw, gen, plan hoặc mã máy chủ vào thư mục công khai.
5. **Chia sẻ nhanh qua itch.io**. Tạo dự án HTML, tải ZIP có `index.html` ngay ở gốc, chọn chơi trong trình duyệt, chọn khung 16:9, kiểm tra preview và thiết lập quyền truy cập trước khi gửi link. Khi xuất lại phải nén lại các file bên trong thư mục. [Hướng dẫn HTML5 của itch.io](https://itch.io/docs/creators/html5).
6. **Nếu tự host** thì giải nén vào thư mục public riêng của website HTTPS. Giữ nguyên toàn bộ file, trả `.wasm` với `application/wasm`, `.pck` với `application/octet-stream`, `.js` với `text/javascript`. Có thể bật Brotli hoặc gzip phía HTTP. Đưa bản mới lên cùng lúc để tránh ghép JS cũ với PCK mới. Thử bằng cửa sổ ẩn danh từ mạng khác.

## 3. Vị trí chỉnh HUD và gameplay

| Muốn thay đổi | Mở file và tìm |
|---|---|
| Điểm, cờ, nhiệm vụ, vị trí vòng nạp, bảng Tab và menu | [match_hud.tscn](../game/ui/match_hud.tscn) và [match_hud.gd](../game/ui/match_hud.gd). [demo_hud.gd](../game/ui/demo_hud.gd) chuyển trạng thái người chơi cục bộ sang UI. |
| HP, đạn, tên món, lực ném, giờ và loot | [field_hud.gd](../game/ui/field_hud.gd). Mười giây cuối được nhấn theo nhịp từng giây. Loot 1–5 bằng phase căn cứ 0a–4a cộng một, tăng khi đội để lọt cờ. Các marker hiện vẫn sinh đúng món đã đặt. Màu từng món theo Drop Rank riêng. |
| Bản tin, tên người, vũ khí, chuỗi và huy hiệu | [match_events.gd](../game/ui/match_events.gd) đọc `match_event` từ [demo_match.gd](../game/playtest/demo_match.gd). Giữ tối đa 3 dòng, ưu tiên thành tích của mình. Tên vũ khí lấy từ đòn đã phát ra để đổi đồ giữa lúc đạn bay vẫn đúng. |
| Ai được thấy trên minimap | [hud_minimap.gd](../game/ui/hud_minimap.gd) → `set_contacts`. Đồng đội sống trong vùng luôn hiện. Bắn, đâm, dùng thẻ thành công, ném hoặc kích hoạt grenade làm lộ người dùng trong 3 giây tính từ lần cuối. Cờ là ngoại lệ. Người địch cầm cờ ở ngoài tầm phát sóng mỗi 3 giây. |
| Hỗ trợ boss về sau | Khi sinh, gọi `register_boss(unit)` trên DemoMatch. Khi bị hạ, gọi `boss_defeated(unit, killer)` trước khi giải phóng node. Bản tin hiện cả hai sự kiện. Vương miện vàng bám vị trí trong vùng và chuyển thành hướng ở mép khi ở xa. Chưa có AI boss trong trận. |
| Ném, va chạm, mảnh và khói | [frag_t1.tres](../game/weapons/shared/frag_t1.tres) và [smoke_t1.tres](../game/weapons/shared/smoke_t1.tres). [DemoPawn](../game/player/demo_pawn.gd) giữ thời gian, [ThrownGrenade](../game/weapons/projectiles/thrown_grenade.gd) mô phỏng bay và trượt. **Player → PreviewCamera** có Smoke Zoom 1,25, vào 0,16 s, ra 0,36 s. |
| Lớp súng và bia mộ | [head_layer.gd](../game/player/poses/head_layer.gd) che phần súng dài chồng lên đầu. [grave_marker.gd](../game/playtest/grave_marker.gd) đặt tên và bia trên sàn đến lúc hồi sinh. |

## 4. Lộ trình hai trình duyệt cùng chơi

**Mốc đầu tiên nên nghiệm thu** bằng hai tab vào cùng phòng, mỗi bên một người, cầm pistol. Cả hai thấy cùng một lần nhặt, một lần hạ địch, một lần nộp cờ và cùng kết quả. Làm ổn mốc này rồi mới tăng bot và người. Giai đoạn thử đầu có thể dùng tên tạm và một phòng, chưa cần tài khoản, cơ sở dữ liệu hay màn hình chọn phòng.

```text
Trình duyệt A ─┐                      ┌─ /       → index.html, JS, WASM, PCK
               ├── HTTPS / WSS :443 ──┤  reverse proxy
Trình duyệt B ─┘                      └─ /ws     → Godot headless giữ một trận
                                                    127.0.0.1:9080
```

Các địa chỉ và tần số dưới đây là đề xuất cho đợt làm server. Hiện máy chỉ chạy trang xem thử.

| Thứ tự | Việc cần làm | Điều kiện qua mốc |
|---|---|---|
| 1. Tách luật trận | Tách `DemoMatch._tick_player()` thành bộ đọc bàn phím và lệnh chung cho người, bot, kết nối mạng. Đưa camera, menu, HUD, hiệu ứng thuần hình ảnh về client. Đưa timer, điểm, cờ, vật lý và loot vào lượt mô phỏng server. | Chạy map không cửa sổ, không cần Player cục bộ. Tab và Esc của một người không dừng đồng hồ người khác. |
| 2. Vào phòng | Thêm entry point Godot headless và `WebSocketMultiplayerPeer`. Nút Play chuyển qua kết nối, chờ xác nhận, nhận ID và đội rồi gắn camera vào đúng pawn. Khóa nhấn Play lặp, hiện Thử lại khi lỗi. Server cấp ID riêng cho người, lượt sống và món đồ. | Hai tab là hai pawn khác nhau trong một phòng. Tắt một tab thì tab kia vẫn tiếp tục. |
| 3. Đồng bộ di chuyển và bắn | Gửi lệnh có số thứ tự, hướng đi, góc ngắm, nút nhấn/giữ/thả và ô chọn. Bắt đầu thử server 60 tick/s, gửi trạng thái 15–20 lần/s. Server kiểm tra quyền điều khiển, khoảng cách, va chạm, đạn, nhịp bắn, sát thương và HP. | Hai máy xác nhận cùng một kết quả. Đổi súng, chết, hồi sinh không tạo người hoặc đạn trùng. |
| 4. Cờ và đồ | Server phân xử hai người cùng nhặt, giữ F 5 giây, thả cờ, kết quả, kho và thời gian kích hoạt grenade. Dùng mã vật phẩm ổn định thay cho tham chiếu Resource và `get_instance_id()` cục bộ. Gửi dữ liệu đầy đủ lúc vào giữa trận. | Tab vào muộn có đúng điểm, cờ, đồ, HP và đồng hồ. Một lần kích hoạt chỉ trừ đúng một món. |
| 5. Hình ảnh và độ trễ | Máy mình dự đoán di chuyển, đối chiếu lại khi nhận trạng thái đã xác nhận. Nội suy người khác. Gửi sự kiện một lần theo ID, dựng trail, âm thanh và HUD tại từng máy. Tách dữ liệu người đang nhìn thấy trên sân khỏi quyền hiện chấm trên minimap. | Bản tin không lặp. Địch chỉ hiện trên radar đúng lúc, cờ và boss có quy tắc riêng. Đo độ giật khi ping tăng. |
| 6. Mất mạng và đông người | Giữ pawn đứng yên khi mất mạng, ngừng input, đặt thời hạn nối lại. Đề xuất thử 60 giây, sau đó rơi đồ và cờ trước khi giải phóng. Mở dần 2 → 5 → 10 người, bù bot theo chỗ trống, reset khi phòng hết người và hết thời hạn giữ chỗ. | Refresh không nhân đôi đồ, không mất cờ. Nối lại khôi phục đúng người, điểm và đội. |

WebSocket dễ thử trên trình duyệt nhưng đi qua TCP. Nếu gói chậm làm các cập nhật sau bị dồn, đo kích thước, nhịp gửi và hàng đợi trước khi cân nhắc WebRTC cho game bắn nhanh. [WebSocket trong Godot](https://docs.godotengine.org/en/stable/tutorials/networking/websocket.html).

### Khi đã có trận chung trên máy

1. Tạo preset Linux cho dedicated server, dùng cùng phiên bản và dữ liệu gameplay với client. Chạy thử headless ở máy phát triển trước. `--headless` tự nó chỉ chọn cách chạy, vẫn cần mã mở cổng và quản lý trận. [Xuất dedicated server](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_dedicated_servers.html).
2. Chọn một máy Linux gần nhóm thử, cấu hình tên miền và HTTPS. Phát Web tĩnh ở `/`, chuyển kết nối `wss://<tên-miền>/ws` tới dịch vụ nội bộ qua reverse proxy hỗ trợ WebSocket. Chỉ đưa bản client vào thư mục public. Dùng dịch vụ tự khởi động lại, có log theo phòng, bản build và lý do mất kết nối.
3. Thử hai máy khác mạng rồi tăng người. Ghi ping trung vị và p95, lượng gửi/nhận, thời gian xử lý mỗi tick, độ dài hàng đợi, số lần sửa vị trí, CPU và RAM. Với 60 tick/s, mỗi tick có khoảng 16,7 ms. Đo cả lúc nhiều người bắn, ném frag và đi qua smoke.
4. Chạy liên tiếp ít nhất ba trận 10 phút, thử đổi tab, rớt mạng, trở lại, vào giữa trận và chơi lại. So điểm cuối, số đồ, số sự kiện trùng hoặc mất và bộ nhớ sau mỗi trận. Nếu chưa ổn, ưu tiên sửa đồng bộ trước khi thêm súng, boss hay tank.

## Kiểm tra độ nét khi chạy

1. Kiểm tra cả khung nhúng và chế độ toàn màn hình. Thử tỉ lệ hiển thị 100% và 125%. Quan sát chữ tiếng Việt ở phần đếm ngược, đồng hồ, bảng điểm, ô vật phẩm và hai bia tập. Mở rồi đóng toàn màn hình trong lúc đếm ngược.
2. Từ vị trí xuất phát bên xanh, đưa chuột sang phải và giữ D. Chọn một góc tường cố định. So các ảnh sau khi dịch lại theo độ dời của tường. Nét biên và các ô gạch phải giữ độ dày ổn định. Lặp lại khi vào đội đỏ. Khi xoay súng hoặc đi qua khói, hình có thể thay đổi theo góc và zoom.
3. [Camera](../game/playtest/playtest_camera.gd) căn vị trí hiển thị vào lưới pixel vật lý trước khi vẽ. Điểm ngắm và tọa độ va chạm vẫn dùng số thực. [Bộ nhớ đệm HUD](../game/ui/web_hud_cache.gd) tính lại kích thước theo mật độ pixel của cửa sổ. Khi sửa thiết lập, xem [cách Godot xử lý độ phân giải](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html).
4. Nếu Chrome báo lỗi `bindBuffer` khi chuyển toàn màn hình, kiểm tra Polygon2D mới thêm. Godot 4.7.2 có [lỗi cập nhật bộ đệm chỉ số trên WebGL](https://github.com/godotengine/godot/issues/124726). [WebStaticPolygon](../game/arena/web_static_polygon.gd) dùng lại các đỉnh của những đa giác tĩnh màu đơn ở bia tập và chớp đầu nòng boss. Chỉ dùng cách này cho đa giác không thay đổi hình và không có texture.
