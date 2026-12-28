# Outpost · Hiệu năng Web sau khi áp dụng B

> **Cập nhật tiếp theo** · [Đo RTX 4050 và Intel UHD sau tối ưu WebGL, bot và giao tranh](web-performance-gpu.md). Số liệu bên dưới là mốc B trước lần tối ưu này.

**Kết quả nhanh** · Trên Chrome với Intel UHD, ba lượt 60 giây của bản giao đạt 45,30–47,86 FPS. [Xem bảng so sánh](#cách-đo-và-kết-quả). Đã cập nhật game chính và bản Web cục bộ. Chưa triển khai lên VPS.

## Cách tự kiểm tra trên máy

Gói chạy trên trang Play dùng **Web Demo**, GDScript, Compatibility, WebGL 2 và một luồng. File gốc của project mở bằng F5 như trước. Trang web dùng bản xuất riêng trong `TopdownFlag-web/public/game`. Sửa GDScript rồi bấm F5 chưa thay đổi bản web đã xuất.

- Để tự đo, mở terminal tại `TopdownFlag-web` đã cài các gói npm và chạy `node scripts/measure-game.mjs`. Mở địa chỉ 127.0.0.1 được in ra. Bấm Play, đợi hết đếm ngược rồi bấm **Đo 60 giây**. Trang sẽ trả bàn phím cho game. Chạy, bắn, ném đồ như lúc thử thật. Giữ tab ở phía trước. Ctrl+C để dừng máy chủ đo. [Trang đo cục bộ](../TopdownFlag-web/scripts/measure-game.mjs) dùng đúng bộ file xuất, không chèn bảng debug vào màn hình game.
- So sánh trên cùng máy, cùng trình duyệt, trạng thái nguồn, mức tải nền và cùng lộ trình. Đo ít nhất ba lần. Ghi riêng những lúc giao tranh nặng. Một lượt ở base chưa đại diện cho toàn bộ trận.
- Mục tiêu 60 FPS tương ứng khoảng 16,67 ms mỗi khung. P95 là mốc mà 95% khoảng cách giữa hai khung ngắn hơn hoặc bằng nó. P99 giúp phát hiện những khựng hiếm gặp. Nếu trung bình trên 60 nhưng P95 cao hơn 20 ms thì vẫn có thể thấy giật.
- Sau lần sửa tiếp theo, xuất release Web Demo vào `TopdownFlag-web/public/game/index.html`, chạy `npm run prepare:game` tại `TopdownFlag-web` rồi chạy lại phép đo. Chỉ đưa tài nguyên trong Chosen vào gói game. Kiểm tra lại mã băm PCK để không so hai bản khác nhau ngoài ý muốn.

## Các thay đổi trong game

### 1. HUD và thanh đạn

Khi băng đầy, thanh máu có 10 vạch và thanh đạn có 16 vạch. Cả nền và phần sáng đều có bốn góc. Bản A gửi 52 đa giác tổng quát. [Field HUD](../game/ui/field_hud.gd) hiện dùng `draw_primitive` cho từng tứ giác như bản B. Godot có thể gom chúng khi dựng khung hình. Vạch lẻ vẫn tính đầu mút từ lượng máu hoặc đạn thật.

Chỉ đổi cách gọi hàm vẽ chưa đủ. Trước đây, thay một con số có thể khiến toàn bộ HUD dựng lại. Nay máu, đạn, đồng hồ và nền tên vật phẩm có vùng vẽ riêng. Ví dụ khi bắn, game kiểm tra số đạn và cập nhật bảng đạn. Thanh máu có thể dùng lại lệnh vẽ cũ. Cỡ màn hình, trạng thái sống, buff, base và boss đều nằm trong các điều kiện làm mới liên quan. Hiệu ứng điểm, đổi tier, 10 giây cuối, cầu chì và buff vẫn chạy. [Match HUD](../game/ui/match_hud.gd) cũng tránh định dạng lại đồng hồ, bảng điểm và trạng thái nộp cờ ẩn khi nội dung chưa đổi.

**Giữ lệnh vẽ và giữ ảnh đã vẽ là hai việc khác nhau.** Godot vẫn có thể phải gửi nhiều lệnh WebGL khi vẽ lại một biểu tượng có hàng chục nét. Vì vậy [bộ nhớ đệm HUD trên Web](../game/ui/web_hud_cache.gd) tạo một SubViewport nhỏ cho [biểu tượng ô trống](../game/ui/hud_icon.gd) và [bảng điểm](../game/ui/score_line.gd). Khi hình ổn định, mỗi vùng được vẽ một lần ở kích thước gốc rồi hiển thị bằng texture. Khi ghi điểm, thay độ trong suốt, thay kích thước hay nhấn sáng ô đồ, game vẽ trực tiếp trong lúc chuyển trạng thái. Vùng đệm có khoảng dư cho viền, lọc nearest và dùng alpha nhân trước để tránh nhân độ trong suốt lần thứ hai. Đây là đánh đổi một lượng bộ nhớ đồ họa nhỏ lấy ít lệnh vẽ hơn. Chỉ áp dụng trên Web.

### 2. Bản đồ và minimap

- [Outpost](../game/arena/outpost_minimal_visuals.gd) tách hai base, từng cầu, sông, đảo boss, điểm mục tiêu, từng tường và thùng thành các CanvasItem. Godot có thể bỏ qua phần ngoài camera. Đổ bóng, vật chắn, thứ tự vẽ và collider giữ nguyên. Bản đồ trong editor dùng cùng hàm vẽ trực tiếp.
- [Minimap](../game/ui/hud_minimap.gd) giữ địa hình và lưới trong một lớp. Khi di chuyển, lớp này trượt dưới khung cắt. Tường chữ nhật dùng bốn đỉnh, sông vẫn theo polygon thật. Các chấm, mũi tên, cờ, tín hiệu sonar và biểu tượng boss cập nhật riêng. Dùng lại chấm đã tạo khi số mục tiêu giảm rồi tăng. Bản đồ lớn dùng cùng dữ liệu. [Bản đồ dev](../game/dev/dev_map.gd) có đường vẽ riêng. H, M, hướng và luật hiện vị trí không thay đổi.

### 3. Tường băng và giao tranh

- [Các mặt băng](../game/weapons/effects/ice_facets.gd) giữ tam giác và màu từng đỉnh. Thay vì tạo bộ đệm đa giác riêng, các mặt được đưa vào nhóm primitive. Khi [tường](../game/weapons/effects/ice_wall.gd) đã mọc xong, chỉ lớp lóe sáng thay đổi. Lúc dựng và lúc tan vẫn cập nhật hình khối. Mặt nạ cắt địa hình, góc xoay và hitbox giữ nguyên.
- [Kiểm tra vùng nhìn](../game/weapons/effects/effect_view.gd) dùng toàn bộ vùng có thể hiện lên màn hình, kể cả đầu xa của beam, có thêm biên 64 px. Bỏ qua phần tạo hình ở xa của [khói](../game/weapons/effects/smoke_cloud.gd), [lửa](../game/weapons/effects/grenade_field.gd), [beam](../game/weapons/effects/sustained_beam.gd), [băng](../game/weapons/effects/ice_facets.gd), [máu](../game/weapons/effects/blood_ooze.gd), [hạt va chạm](../game/weapons/effects/surface_pixel_burst.gd) và [cảnh báo của Gorilla](../game/boss/gorilla.gd). Đạn, sát thương, va chạm và đồng hồ hết hạn vẫn chạy ở xa. Khi camera quay lại, hiệu ứng dùng tuổi hiện tại.
- Lửa vốn lấy mẫu hình ở 20 Hz. Game bỏ lần dựng lại trùng mẫu, vẫn cập nhật khi vùng lửa đổi hoặc trong lúc mờ dần. Không giảm số hạt hoặc số mảnh frag. Không hạ độ phân giải, tốc độ cập nhật của minimap, số bot, tốc độ mô phỏng hoặc chất lượng âm thanh.

### 4. Multiplayer

[LocalSession](../game/network/local_session.gd) giữ hai ghế WebSocket và nhịp gửi khi chơi là 30 Hz. Ở một tab Web chạy trên cùng máy với server 127.0.0.1 cổng 9086, dùng đường dẫn `/game/index.html?multiplayer=local` rồi mở thêm một cửa sổ khác cùng đường dẫn để thử hai ghế. Dùng cửa sổ cùng hiển thị để trình duyệt không giảm nhịp một tab ẩn. Đường dẫn này chỉ dùng với loopback. Play thường vẫn vào trận local với bot. Server thử khởi động từ thư mục chứa project.godot bằng lệnh sau, thay `godot` bằng đường dẫn Godot console nếu máy chưa thêm vào PATH.

```powershell
godot --headless --path . res://game/network/local_session.tscn -- --server
```

- [Snapshot](../game/network/outpost_snapshot.gd) lập bảng tra item theo ID và lọc trạng thái theo đội trước khi đóng gói. Mỗi ghế có bộ nhớ riêng. Nếu loot, trang bị, các điểm lửa hoặc hình tường băng giống gói trước, trường đó nhận `null` và client giữ dữ liệu đã có. Mảng rỗng vẫn có nghĩa là xóa. Người mới, trận mới và mỗi khoảng một giây trong trận đều nhận gói đầy đủ. Nếu gửi lỗi, bỏ mốc cũ. Cách này dựa vào WebSocket có thứ tự và tin cậy. Đổi sang kênh có thể mất gói sẽ cần cơ chế xác nhận khác.
- [Hiệu ứng mạng](../game/network/outpost_effects.gd) vẫn truyền tuổi hiệu ứng. Client nội suy hình nhân vật ở xa và bóng chân giữa hai lần nhận tin, bỏ qua khi dịch chuyển xa, tàng hình, hồi sinh hoặc khai hỏa. Camera, vị trí va chạm và nhân vật do mình điều khiển vẫn dùng trạng thái thật. Bộ lọc không thêm thời gian chờ vào phát súng của người chơi.
- [Bot](../game/playtest/demo_bot.gd) và [trận](../game/playtest/demo_match.gd) chỉ nhắm loot thuộc đúng trận. Khi cùng cây scene có hai thế giới, trước đây bot có thể lấy nhầm bản sao của client, làm hỏng tham chiếu. Client cũng kiểm tra node đã bị giải phóng trước khi cập nhật hoặc xóa. [Cài đặt](../game/ui/match_preferences.gd) chỉ tạo nhãn thông tin khi dựng menu, tránh giữ Label và font trên máy chủ không bật HUD.
- Trước đây, sau khi tìm đường, bot còn quét các món xung quanh để nhặt trong từng tick dù chưa định nhặt gì. Nay chỉ tìm mục tiêu ở tầm tay khi bot thực sự tương tác. [DemoMatch](../game/playtest/demo_match.gd) cũng chọn món gần nhất hợp lệ cho người chơi và ghi nhận món gần nhất để hiện gợi ý trong cùng một lượt duyệt. Luật nhặt, trao đổi, hồi sinh và [khoảng cách giữa các món rơi](web-performance-plan.md#4-cơ-chế-tách-loot-đã-thêm-trong-đợt-kiểm-tra) được giữ nguyên.

## Cách đo và kết quả

Chrome 159 chạy ẩn trên Windows, ANGLE D3D11 báo Intel UHD Graphics, canvas 1280 × 720, DPR 1. Phiên bản Godot 4.7.2. Bấm Play, chờ 4 giây, sau đó dùng WASD theo vòng, di chuột, nhấn và thả bắn, nạp đạn định kỳ. Phần đầu lượt có thể còn đếm ngược. Hành vi AI và vật phẩm ngẫu nhiên nên các lượt không giống nhau từng khung. Bỏ hai mẫu đầu, đo thời gian giữa các callback `requestAnimationFrame`, không bọc WebGL ở các lượt 60 giây. Góc nhìn, map, số người và vũ khí không bị thu nhỏ để lấy số.

| Bản và lượt | FPS trung bình | P95 (ms) | P99 (ms) | Khung trên 50 ms |
|---|---:|---:|---:|---:|
| A gốc 1 | 14,49 | 120,2 | 233,6 | 739 |
| A gốc 2 | 46,19 | 26,2 | 29,0 | 0 |
| A gốc 3 | 10,78 | 161,1 | 293,4 | 633 |
| B sau tối ưu 1 | 47,37 | 38,5 | 66,5 | 63 |
| B sau tối ưu 2 | 47,86 | 33,2 | 54,4 | 34 |
| B sau tối ưu 3 | 45,30 | 34,8 | 55,2 | 43 |

**Trung vị của ba giá trị FPS trung bình tăng từ 14,49 lên 47,37.** Cả sáu lượt đều không báo lỗi console. Bản giao cần khoảng 20,89–22,08 ms mỗi khung theo trung bình từng lượt. Để đạt 60 FPS trung bình còn cần bớt khoảng 4,2–5,4 ms mỗi khung, và để chơi mượt còn phải xử lý những khung lâu hơn 50 ms. Chưa đạt 60 FPS ổn định.

Bản A có mã PCK bắt đầu bằng `E077CA8E8055D2E5`. Bản giao trong website là `1CD93402B506AD6D`. Ba lượt bản giao chạy khi máy báo đang cắm nguồn. Các lượt cách nhau về thời gian, có tải hệ thống khác nhau và một số lượt chẩn đoán cũ trùng lúc xuất gói thử. Vì vậy không thể dùng tỉ số giữa hai lượt riêng lẻ để đảm bảo mức tăng FPS trên máy khác. Bản trung gian trước khi bỏ quét loot thừa đạt 44,6 / 47,1 / 41,5 FPS. Gói B thử ban đầu và bản hiện tại khác nhau, xem [mốc A/B](web-performance-plan.md).

### Điều gì thực sự giảm khi vẽ

Đo riêng bằng bản thử có đếm lệnh WebGL, mô phỏng trận tạm dừng, camera cùng vị trí. Giữ nguyên HUD, độ phân giải và hình dạng hiệu ứng. Dùng số lệnh để so lượng công việc. Mỗi lệnh có thể nặng nhẹ khác nhau, nên mức giảm này không quy trực tiếp ra FPS.

| Cảnh | A, lệnh mỗi khung | B sau tối ưu, lệnh mỗi khung |
|---|---:|---:|
| Base | 774 | 244 |
| Một tường băng | 932 | 347 |
| Ba tường băng | 1.248 | 553 |
| Ba tường, beam, lửa, khói và 12 mảnh frag | ~1.287 | ~590 |
| Hiệu ứng ở xa camera | 774 | 244 |
| Giữa map | 745 | 215 |
| Bản đồ lớn | 923 | 233 |

Cảnh tổng hợp chạy khoảng 42 FPS, P95 32,6 ms ở lượt đo ngắn có đếm lệnh. Các số này dùng để tìm điểm nặng. Phần thử đã đặt hiệu ứng trực tiếp và không đo cả mô phỏng AI. Trong đó có bản trước khi chỉnh alpha icon từ 1,0 về 0,8. Sau sửa, đã đo lại base và băng, lần lượt vẫn là 244, 347 và 553 lệnh. Không coi đây là kịch bản 10 người thật.

So ảnh PNG ở cùng vị trí khi đứng yên, vùng điểm số và cụm ô trống lệch tối đa 2 mức trên thang 255 mỗi kênh, chủ yếu do làm tròn alpha. Vùng minimap trong ảnh base không có pixel khác. Với một và ba tường băng, số pixel lệch trên 5 mức ở bản so khối băng không tăng so với cảnh không có băng. Loot ngẫu nhiên và hiệu ứng chạy theo thời gian khiến toàn bộ ảnh không trùng tuyệt đối. Cần thử thêm phần cứng khác, thay kích cỡ cửa sổ và các góc xoay bất thường.

### Bản Web, server và dữ liệu mạng

- Ở gói trung gian đã có bộ đệm HUD, trang nhúng cùng origin nhận đúng tín hiệu bắt đầu từ bridge. Lượt ngắn tại base đạt 72,1 FPS khi đứng, 69,2 FPS trong khoảng 3 giây vừa đi vừa bắn. Không so lượt này với 60 giây như hai dữ liệu cùng điều kiện.
- Một server headless và hai trang Chrome chạy cùng máy đều vào được, nhận khoảng 30 gói/s. Đo khoảng 16 giây chuyển động và bắn, mỗi trang đạt xấp xỉ 40,6 FPS, P95 khoảng 35 ms. Tải nhận khoảng 162–163 kB/s mỗi trang trong lần đo. Thời gian từ đầu physics_frame đến cuối xử lý phiên mạng trên server, qua 1.393 tick, có trung vị 4,17 ms, P95 13,51 ms, P99 24,31 ms. Có lúc vượt 16,67 ms. Những số trên có trước tối ưu cuối cho bot. Chưa đo độ trễ từ nhấp chuột đến điểm ảnh sáng lên trên máy qua Internet.
- [Kiểm tra đồng bộ](../tests/web_snapshot_regression.gd) mô phỏng 600 giây ở 60 tick/s trong Godot headless với một thế giới chính và một bản sao tách vật lý. 18.000 bản tin ở 30 Hz. Tổng dung lượng tính bằng `var_to_bytes` giảm từ 143.912.332 xuống 93.924.436 byte, giảm 34,7% trước phần đóng gói WebSocket. P95 tạo trạng thái là 2,096 ms, lọc và đóng gói một đội là 0,207 ms, áp dụng ở bản sao là 1,728 ms. Không lấy số tổng từ Performance monitor của bài chạy tăng tốc hai thế giới làm thời gian server độc lập.
- Mẫu bộ nhớ tĩnh trong bài đó từ khoảng 100,4 MB ở phút đầu đến 101,6 MB phút cuối và 86,0 MB sau dọn trận. Không có node mồ côi ở các mốc một phút. Đây là một trận mô phỏng, người chơi đứng yên không chết. Các tình huống chết, nhặt lại, hồi sinh và rơi đủ 30 món được kiểm tra bằng kịch bản khác. Chưa đủ để kết luận về rò rỉ sau nhiều giờ trên trình duyệt.
- Khi phân tích Chrome trace ở gói trung gian, luồng trình duyệt có 576 lần truy vấn trạng thái đồ họa, tổng khoảng 5,85 giây ở `GetBooleanv` và phần lớn thời gian đó nằm trong `WaitForCmd`. Hai khoảng lồng nhau, không cộng lại. Đây là điểm đồng bộ với những lệnh đã gửi trước đó. Không vá JS của Godot, không bỏ kiểm tra trạng thái WebGL và không thay driver của máy.

### Kiểm tra lại khi thêm đồ

Trên mã cuối, bài chạy một server và hai client Godot độc lập đều xác nhận di chuyển, bắn, hạ gục, hồi sinh, cờ và điểm 1–0. Cả ba tiến trình thoát với mã 0. Các bài kiểm tra nhặt đồ, tách loot, HUD, UI Outpost, chiến trường, trận local, snapshot và phase 1 cũng đã qua sau thay đổi cuối. Đây là các kiểm tra chức năng. Chúng không đo FPS của máy chơi.

Từ thư mục có `project.godot`, có thể chạy lại một số bài chính bằng các lệnh sau.

```powershell
godot --headless --fixed-fps 60 --script res://tests/web_snapshot_regression.gd
godot --headless --fixed-fps 60 --script res://tests/web_snapshot_regression.gd -- --soak
godot --headless --fixed-fps 60 --script res://tests/drop_spacing_regression.gd
godot --headless --fixed-fps 60 --script res://tests/field_regression.gd
```

Khi thêm hiệu ứng mới, giữ phần quyết định sát thương và thời gian sống chạy kể cả ngoài màn hình. Chỉ bỏ việc dựng hình nếu kiểm tra đủ biên cho hiệu ứng. Khi thêm dữ liệu mạng mới, kiểm tra người vừa vào, hai đội có quyền thấy khác nhau, trạng thái rỗng sau khi xóa đồ và đổi trận. Khi sửa biểu tượng HUD, kiểm tra cả lúc đang sáng lên và sau khi trở lại trạng thái đứng yên.

Dữ liệu đo cục bộ nằm trong `D:\Godot project\.tools\topdown8\fps`. Nhóm `old01–03` là A, `bf1–3` là gói trung gian, `release1–3` là bản cuối. Nhóm `shotsA/C/D/F` là thử hình, `soak2.txt` là lần mô phỏng đã sửa, `bfNet` là hai client Web, `webNested` là iframe, `bfTrace.trace.json.gz` là Chrome trace. Dữ liệu này để ngoài bản xuất.

### Còn phải kiểm tra trước khi thuê VPS

Đo thêm trên trình duyệt của máy chơi thật, thiết bị dùng GPU khác, lúc có boss và nhiều người cùng tung chiêu. Kịch bản dài trong trình duyệt, nhiều lần vào lại trận, thay đổi mạng và thử đủ 10 client thật vẫn còn thiếu. Hiện chỉ có hai ghế mạng, các vị trí còn lại là bot. Cần hoàn thiện số ghế, phòng, vòng đời reconnect, HTTPS/WSS và đo tải máy chủ từ xa trước khi thử rộng hơn. Thuê VPS không thay cho tối ưu phần dựng hình trên thiết bị chơi.
