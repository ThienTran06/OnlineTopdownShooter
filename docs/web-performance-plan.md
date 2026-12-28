# TopdownFlag · Hiệu năng Web trước khi chạy VPS

> [Báo cáo mới nhất trên RTX 4050 và Intel UHD](web-performance-gpu.md)

> **Đã áp dụng B vào game chính.** Xem [kết quả sau tối ưu và cách tự đo](web-performance-results.md) để biết trạng thái hiện tại. Phần bên dưới lưu lại chẩn đoán, ảnh chụp trạng thái và kế hoạch **trước** đợt triển khai. Hai gói A/B trong thư mục thử vẫn là các mốc cũ.

**Mục tiêu** Giữ nguyên góc nhìn, độ phân giải, pixel art, HUD, số đạn, mật độ và thời lượng hiệu ứng. Tiết kiệm công việc lặp khi vẽ cùng một hình. Không thay đổi độ khó bot, tần số mô phỏng, sát thương hay luật tầm nhìn để tăng FPS.

**Kết luận** Trên máy thử, chi phí lớn nhất tái hiện được nằm ở đường vẽ WebGL. Khi chỉ di chuyển nhân vật theo cùng quỹ đạo và đã dừng vòng mô phỏng trận, bản hiện tại vẫn có lượt chỉ đạt 15–16 FPS. Hai chỗ đáng làm trước là vạch HP/đạn và nền minimap. Tường băng là trường hợp tụt FPS riêng khi giao tranh. Chưa có cơ sở gán toàn bộ chênh lệch giữa các lượt thử cho một linh kiện hay chế độ nguồn cụ thể.

## So sánh nhanh trên máy

Trong thư mục `D:\Godot project\.tools\topdown8\fps`, mở `Outpost-AB.cmd` hoặc chạy `node compare.cjs`. Mở địa chỉ localhost được in ra, chơi một bản rồi dùng Back để thử bản còn lại. Ctrl+C để dừng. Trang này chỉ phục vụ hai gói thử cục bộ. Cả hai đều đã có tách loot và dùng cùng độ phân giải. Cách vẽ thử chỉ nằm trong B. Chưa thay gói của trang web chính.

| Bản thử sau sửa loot | Đứng yên | Chạy bắn | P95 khi chạy bắn |
|---|---:|---:|---:|
| A · Cách vẽ hiện tại, PCK `E077CA8E8055D2E5` | 16,9 FPS | 16,2 FPS | 92,9 ms |
| B · Đổi cách vẽ vạch máu, đạn và vật cản chữ nhật trên minimap, PCK `567867790E56D9B8` | 30,6 FPS | 26,8 FPS | 50,9 ms |

Đây là kết quả của một lượt chạy mỗi bản với mô phỏng đầy đủ trên Chrome ẩn, không bọc hàm WebGL. Cả hai chạy đến cuối bài thử mà console không báo lỗi. Khoảng thời gian giữa hai khung khi chạy bắn giảm trung bình từ 61,79 xuống 37,29 ms. Bản B chưa tối ưu phần băng. Chưa nghiệm thu 60 FPS hoặc so toàn bộ các trạng thái HUD. Số liệu gốc lưu ở `dropBrowser.json`, `protoBrowser.json` và `ab1.json` đến `ab4.json` trong cùng thư mục. Bản thử là game chạy tại máy, không kết nối server multiplayer.

## 1. Bằng chứng đo

Godot 4.7.2, preset Web Demo release, Compatibility, đơn luồng, canvas 1280 × 720, DPR xấp xỉ 1. Chrome 159 trên Windows báo ANGLE D3D11 với Intel UHD Graphics. Phục vụ file qua HTTP loopback. Đo khoảng cách giữa các callback `requestAnimationFrame`, bỏ hai mẫu đầu mỗi pha. FPS bằng 1.000 chia cho thời gian trung bình tính bằng ms. P95 là ngưỡng mà 95% khung hình hoàn thành trong thời gian đó hoặc nhanh hơn. Đây là nhịp khung hình trình duyệt, không phải tick vật lý hay phép đo tần số quét màn hình.

| Lượt đo trước thay đổi tách loot | Màn Play | Đứng yên | Giữ D và giữ nút bắn | P95 khi chạy bắn |
|---|---:|---:|---:|---:|
| Release gốc, Chrome ẩn, không bọc hàm WebGL | 53,3 | 18,7 | 16,4 | 107,1 ms |
| Cùng release, Chrome ẩn, có đếm lệnh vẽ | 54,7 | 18,5 | 16,4 | 118,7 ms |
| Cùng release, Chrome cửa sổ ngoài vùng hiển thị | 137,0 | 49,8 | 41,7 | 35,5 ms |
| Cùng release, Chrome ẩn, lượt sau có đo thời gian từng lệnh GL | 132,8 | 48,6 | 44,8 | 27,6 ms |
| Gói trong website, iframe thử cùng origin, có bridge | — | 38,4 | 35,5 | 37,2 ms |
| Cùng gói iframe, lượt đo lại không bọc WebGL | — | 13,4 | 13,6 | 81,9 ms |

Mỗi lượt đứng yên khoảng 6 giây, chạy bắn khoảng 3 giây sau khi vào trận. Giữ nút với súng mặc định không đảm bảo bắn liên thanh. Đây là mẫu ngắn, chưa phải thử cả trận hoặc 10 người thật. FPS dao động theo điều kiện máy. Không dùng chênh lệch giữa các hàng để kết luận Chrome ẩn, iframe hoặc GPU là nguyên nhân duy nhất. File `index.pck` của lần đo release có SHA-256 bắt đầu bằng `E65544C52290579F`, còn [gói trang web](../TopdownFlag-web/public/game/) là `6DF9327F7763021B`. Hai gói dùng cùng JS và WASM nhưng nội dung trò chơi khác nhau. Khi nghiệm thu, ghi lại hash và đo cùng một gói.

### Thử tách từng hệ thống trên bản sao

- Trong lượt chậm, giữ camera tại base và dừng `DemoMatch._physics_process` được 20,8 FPS. Từ trạng thái đó, ẩn riêng map được 22,8, ẩn riêng HUD được 43,6, ẩn cả hai được 131,6. Các node con vẫn có thể cập nhật. Đây là phép thử định vị chi phí, mọi thành phần vẫn cần xuất hiện trong game.
- Trong lượt khác, giữ nguyên HUD trên màn hình và ngưng cập nhật dữ liệu HUD khi cảnh đứng yên. Số lệnh vẽ vẫn là 774 nhưng FPS tăng từ 58,5 lên 98,2. Thời gian chỉ đo phần thân `demo_hud._process` khoảng 0,3 ms mỗi khung. Chi phí dựng lại hình và gửi lệnh xảy ra sau khi hàm đó trả về.
- Ở lượt có đo WebGL trên release, khi chạy bắn có trung bình 15,92 ms trong truy vấn trạng thái `SCISSOR_TEST` ở `blitOffscreenFramebuffer` trên tổng 22,32 ms mỗi khung. Đây là chỗ **chờ** khi trình duyệt hoàn thành lệnh đã gửi, không thể quy toàn bộ thời gian đó cho một lệnh hoặc xem nó là thời gian GPU thuần. Không vá JS xuất tự động để bỏ kiểm tra trạng thái. Xem [MDN về lệnh WebGL có thể làm luồng gọi phải chờ](https://developer.mozilla.org/en-US/docs/Web/API/WebGL_API/WebGL_best_practices#avoid_blocking_api_calls_in_production).
- Trong một lượt chậm, phần xử lý riêng 9 bot mất khoảng 5,6–9,6 ms mỗi khung, trong đó truy vấn đường đi đo được 0,2–0,32 ms. Đây là phần có thể chuyển tải sang máy chủ ở chế độ online. Bỏ qua bot trong thử nghiệm vẫn có pha chỉ đạt 16,2 FPS.

### Thử cách vẽ thay thế

Dừng mô phỏng trận, giữ HUD hoạt động và cho nhân vật lặp cùng một chuyển động ngang gần base. Đo xen kẽ các phương án trên cùng một lần mở Chrome. Mỗi pha khoảng 3 giây sau khi ổn định. Bảng ghi những gì đo trên bản thử, không phải cam kết FPS khi chơi thật.

| Phương án | FPS từng lượt | Lệnh vẽ WebGL/khung | Số lần tạo buffer/khung |
|---|---|---:|---:|
| Cách vẽ hiện tại | 16,3 / 15,1 | ~774 | ~177 |
| Vẽ lại vạch HP và đạn bằng primitive 4 đỉnh | 22,2 / 22,3 | ~724 | ~73 |
| Thêm primitive cho vật cản chữ nhật trên minimap | 27,9 / 26,7 / 24,7 | ~709 | ~41 |

Khi hai thanh đầy, 10 vạch HP và 16 vạch đạn, mỗi vạch có nền và phần tô. Trong cảnh đứng yên, đổi 52 hình này từ `draw_colored_polygon` sang `draw_primitive` làm số lần tạo và xóa buffer giảm từ 110 xuống 6 mỗi khung. Đối chiếu hai vùng 200 × 80 px ở hai góc dưới của cặp ảnh thử tại 1280 × 720 cho kết quả 0 pixel khác trên 32.000 pixel. Cần kiểm tiếp vạch chưa đầy, opacity, các tỉ lệ màn hình, minimap và hiệu ứng.

Khi đã thử thay cách vẽ hai thanh, giữ camera đứng yên và thêm một tường băng T2 nguyên khối trong tầm nhìn bằng lớp vẽ thật, không có AI. Hai pha trước và trong lúc có băng lần lượt là 37,4 → 12,8 và 36,7 → 19,5 FPS. Số lần tạo buffer tăng từ 6 lên khoảng 186–290 mỗi khung. Thử nghiệm đặt hình trực tiếp, loại trừ bước nhắm và tính hình bị cắt bởi địa hình.

## 2. Thứ tự tối ưu đề xuất

### Mốc 1 · Vạch máu và đạn

1. Ở [field_hud.gd](../game/ui/field_hud.gd), dùng primitive cho tứ giác lồi của `_meter`, bảo toàn tọa độ, thứ tự đỉnh, màu, alpha và phần lấp đầy. Giữ nguyên kiểu chữ, viền, điểm số và các chuyển động.
2. Tách phần tĩnh, máu, đạn và phần động. Cập nhật riêng khi chỉ số hiển thị thay đổi. Duy trì cập nhật theo khung cho hiệu ứng ghi điểm, đổi tier, timer cuối, nạp, fuse và buff. [Godot lưu lại lệnh vẽ của CanvasItem cho đến khi cần vẽ lại](https://docs.godotengine.org/en/stable/tutorials/2d/custom_drawing_in_2d.html).
3. Chụp cặp ảnh với 0/1/50/100% HP, băng đạn rỗng, đầy và dở. Kiểm vạch đổi màu ở 20% và 50%, marker, nạp đạn, phím Tab và hồi sinh.

### Mốc 2 · Minimap khi di chuyển

- [hud_minimap.gd](../game/ui/hud_minimap.gd) thu thập hình từ map ở `bind_arena`. Lưu luôn bounding box, tránh dựng lại cho từng polygon ở `_draw_shapes`. Thử đường vẽ 4 đỉnh chỉ với hình chữ nhật lấy từ `RectangleShape2D`. Giữ hình lõm, đường sông và cờ theo hình gốc.
- Tách lớp địa hình có thể tái sử dụng, cuộn bằng transform có cắt biên, khỏi lớp dấu người chơi, hướng bắn, cờ và boss. Bảo toàn cập nhật từng khung khi di chuyển. Kiểm tra H, M, cạnh map, khói, ẩn thân, lộ vị trí và ping. Không hạ tốc độ cập nhật marker.

### Mốc 3 · Băng và các hiệu ứng khi giao tranh

- [ice_wall.gd](../game/weapons/effects/ice_wall.gd) gọi vẽ lại [ice_facets.gd](../game/weapons/effects/ice_facets.gd) khi băng mọc, tan và mỗi bốn tick trong thời gian tồn tại. Tách khối băng ổn định khỏi phần lấp lánh động. Chỉ dựng lại các mặt có đỉnh thực sự thay đổi. Giữ mặt nạ cắt, biến đổi khi xoay, thời gian, ánh sáng, collision và số mảnh vỡ.
- Đo riêng một và ba tường băng, rồi thêm beam, frag, cháy, khói, boss và máu. Đo cả khi hiệu ứng ở ngoài camera. Chỉ tái sử dụng mesh, vật liệu hoặc node khi có bằng chứng chi phí. Kiểm lại việc trả node về trạng thái đầu, ngắt timer và xóa trail cũ.
- Với [bản đồ chính](../game/arena/outpost_minimal_visuals.gd), thử chia nền tĩnh theo vùng để bỏ qua vùng ngoài camera nếu còn tốn thời gian. Đối chiếu các mép vùng và các mức zoom. Tránh thay cả map bằng một texture khổng lồ.

### Mốc 4 · Tách trình duyệt khỏi mô phỏng server

- Preset [Web Demo](../export_presets.cfg) khởi chạy [trận Outpost](../game/playtest/outpost_minimal_playtest.tscn). [Bridge của trang Play](../TopdownFlag-web/src/outpost-bridge.js) xử lý giao tiếp trang với iframe. Vẫn cần chạy đúng scene mạng để đo client multiplayer.
- [LocalSession](../game/network/local_session.gd) hiện mở WebSocket loopback với hai ghế. Máy chủ điều khiển trận và có nhịp gửi trạng thái 30 Hz. Đo riêng chi phí tạo, lọc và áp dụng [snapshot](../game/network/outpost_snapshot.gd), số byte mỗi người, số lần tạo node, tick server và độ trễ input. Giữ hình ảnh mượt giữa các snapshot. Kiểm tra tách drop từ server trên cả hai client.
- Đối chiếu standalone, iframe dùng cùng gói, rồi 1 server headless và 2 trình duyệt thật trên LAN hoặc localhost. Sau khi có hỗ trợ nhiều ghế, tăng dần số người đến quy mô 5v5. Theo dõi p95 thời gian tick so với ngân sách 16,67 ms nếu chạy 60 Hz. Theo dõi bộ nhớ qua nhiều trận. Dọn cảnh báo tài nguyên khi server tắt.
- Khi đưa bản thử lên VPS, dùng HTTPS/WSS, cùng mã phiên bản client và server, ghi CPU, RAM, mạng, FPS trình duyệt riêng. Nén và cache file tĩnh phục vụ thời gian tải. VPS không xử lý lệnh vẽ WebGL thay thiết bị người chơi. Giữ Web đơn luồng làm mốc so sánh. Chỉ thử đa luồng sau khi kiểm tra yêu cầu máy chủ và khả năng nhúng theo [hướng dẫn xuất Web của Godot](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html).

## 3. Tiêu chí trước khi thuê VPS

- Đề xuất mục tiêu 60 FPS trên máy này ở 1280 × 720, p95 thời gian khung không vượt 20 ms khi di chuyển bình thường và 33,3 ms khi giao tranh dày. Báo cả p99 và số khung vượt 50 ms, không chỉ báo FPS trung bình. Đây là mục tiêu cần kiểm chứng.
- Chạy mỗi kịch bản ít nhất ba lượt 60 giây sau khi tải xong, đổi thứ tự A/B. Ghi GPU, trạng thái nguồn, tải nền, phiên bản trình duyệt và hash PCK. Ưu tiên lượt đo không bọc hàm WebGL để nghiệm thu. Thử thêm một trận 10 phút, chết nhiều lần, đầy kho đồ, nhặt lại, chơi lại và kiểm tra bộ nhớ.
- So ảnh cùng camera và trạng thái. Xem chuyển động chậm của beam, khói, băng, vệt đạn và chuyển HUD. Giữ nguyên số lượng, kích thước, màu, độ nét, nhịp hiệu ứng và phạm vi tác động. Nếu tối ưu thay hình hoặc luật chơi thì loại phương án đó.
- Nếu vẫn chậm sau ba mốc vẽ, thu Chrome Performance trace ở cửa sổ đang chơi, so CPU, GPU, frame presentation và chỗ chờ WebGL. Kiểm tra cùng cảnh trên GPU khác nếu có thể. Không kết luận phải thuê máy chủ mạnh hơn từ FPS trình duyệt.

## 4. Cơ chế tách loot đã thêm trong đợt kiểm tra

[ItemDrop](../game/weapons/pickups/item_drop.gd) có `ICON_RADIUS = 68`, `GAP = 14` và `SLIDE_SECONDS = 0.18`. Khoảng cách đích giữa hai tâm tối thiểu 150 px theo tọa độ thế giới khi có chỗ. Sửa `GAP` để đổi khoảng hở giữa hai vòng tròn, sửa `SLIDE_SECONDS` để đổi tốc độ trượt. Nét viền chiếm một phần khoảng hở.

[DropSpacing](../game/weapons/pickups/drop_spacing.gd) xử lý một lần theo đợt sinh đồ, dành chỗ tại vị trí đích đang trượt và kiểm tra các ô lân cận. Ưu tiên điểm đặt sẵn. Nếu không còn chỗ hợp lệ trong phạm vi tìm kiếm, giữ món tại chỗ để tránh mất đồ hoặc đi xuyên tường. [Kiểm thử tách loot](../tests/drop_spacing_regression.gd) bao gồm rơi 30 món, góc sát tường, số đạn, số lượng, vị trí khi chưa trượt xong và bản sao multiplayer.

Các bài kiểm tra drop_spacing, pickup, phase1, outpost_rewards, gorilla và arcana đã qua. Bài Arcana giờ lấy damage của thẻ nổ và băng trong resource thay cho số HP còn lại đã cũ. Không sửa chỉ số các thẻ. Bài local_equipment qua trên 1 server và 2 client Godot headless qua WebSocket loopback. Log trước và sau đợt này đều có cảnh báo tài nguyên khi tắt server thử, gồm 1 font RID, 2 CanvasItem RID và 8 ObjectDB instance. Cần kiểm tra vòng đời khi kết thúc nhiều trận trước khi chạy dài hạn. Chưa có số liệu chứng minh chúng tích lũy theo trận.
