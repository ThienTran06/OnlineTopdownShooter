# TopdownFlag · Đo RTX 4050 và Intel UHD

## Có giữ được 60 FPS không?

**RTX 4050 đạt 124,36 và 130,24 FPS** trên gói mới. Cả 120 khoảng đo một giây đều đạt ít nhất 60 khung. Giây thấp nhất đạt 93 khung. Có một khung vượt 50 ms trong hai lượt cộng lại.

**Intel UHD đạt 68,41 và 69,37 FPS**. Có 80/120 giây đạt ít nhất 60 khung, giây thấp nhất đạt 45 khung. Tổng số khung trên 50 ms giảm từ 54 xuống 3 giữa hai cặp đo. Tình trạng tụt dưới 60 vẫn còn, trong các lượt chạy bắn. Tính riêng phần từ giây 8 đến hết giây 60 để tránh đếm ngược, RTX đạt khoảng 122,7 và 128,7 FPS, Intel đạt 67,0 và 66,6 FPS.

Chrome 159 trên cùng laptop Windows cắm nguồn, ANGLE D3D11, Godot 4.7.2 Web Demo một luồng, 1280 × 720, DPR 1. Hai lượt mỗi GPU, lần lượt RTX rồi Intel. Dùng Chrome chạy ẩn với hồ sơ tạm, xác nhận tên GPU bằng WebGL ngay trên canvas game. Chỉ dùng cờ `--force_high_performance_gpu --use-angle=d3d11` ở phiên thử RTX. Trình duyệt chạy theo cấu hình mặc định trên máy này chọn Intel UHD. Không thay thiết lập Windows hoặc NVIDIA.

Mỗi lượt đo dùng khoảng 60 giây đi theo vòng WASD, đổi tâm, nhấn thả bắn và nạp lại. Có chín bot, trận local chạy cả mô phỏng trên máy. Bắt đầu sau khi bấm Play bốn giây nên có thể còn vài giây đếm ngược. P95 là khoảng cách giữa hai khung mà 95% mẫu ngắn hơn hoặc bằng. Cột cuối đếm số khoảng một giây có từ 60 callback trở lên trong phút đầu. Dữ liệu từ `requestAnimationFrame` phản ánh nhịp trình duyệt. Chưa đo độ trễ từ chuột tới màn hình hay tốc độ khung thực tế được tấm nền hiển thị.

| GPU | Gói | FPS | P95 ms | P99 ms | Khung >50 ms | Giây ≥60 FPS |
|---|---|---:|---:|---:|---:|---:|
| RTX 4050 Laptop | Cũ 1 | 83,11 | 16,7 | 25,5 | 4 | 57/60 |
| RTX 4050 Laptop | Cũ 2 | 80,40 | 17,2 | 21,3 | 0 | 59/60 |
| RTX 4050 Laptop | Mới 1 | 124,36 | 11,0 | 13,3 | 1 | 60/60 |
| RTX 4050 Laptop | Mới 2 | 130,24 | 10,2 | 12,7 | 0 | 60/60 |
| Intel UHD | Cũ 1 | 48,56 | 33,9 | 51,3 | 36 | 8/60 |
| Intel UHD | Cũ 2 | 46,99 | 30,1 | 43,8 | 18 | 6/60 |
| Intel UHD | Mới 1 | 68,41 | 21,2 | 26,1 | 2 | 44/60 |
| Intel UHD | Mới 2 | 69,37 | 21,9 | 25,7 | 1 | 36/60 |

Gói cũ có SHA-256 PCK bắt đầu bằng `1CD93402B506AD6D`. Gói mới trên trang Play là `8CAB3BA8BA829298`, file index.js bắt đầu bằng `6AFBD556A1489BAE`. Gói mới bao gồm các cập nhật âm thanh trên đĩa trong lúc làm. Hành vi bot, giao tranh và tải nền có thể thay đổi. Các lượt trên so sánh hai bản phát hành. Phép đo riêng bên dưới giúp tách ảnh hưởng của thay đổi WebGL.

## Giảm thời gian chờ ở cuối khung

Khi chuyển ảnh đã vẽ sang canvas, đoạn JavaScript do Godot xuất phải lưu trạng thái cắt hình chữ nhật, tạm tắt nếu cần rồi khôi phục. Trên máy này, truy vấn tổng quát có lúc buộc trình duyệt chờ GPU hoàn thành việc trước đó. [MDN mô tả hiện tượng chờ này](https://developer.mozilla.org/en-US/docs/Web/API/WebGL_API/WebGL_best_practices#avoid_blocking_api_calls_in_production). Cả [getParameter](https://developer.mozilla.org/en-US/docs/Web/API/WebGLRenderingContext/getParameter) và [isEnabled](https://developer.mozilla.org/en-US/docs/Web/API/WebGLRenderingContext/isEnabled) đều đọc được trạng thái SCISSOR_TEST.

[Thay đổi khi chuẩn bị bản Web](../TopdownFlag-web/scripts/webgl-present.mjs) dùng `gl.isEnabled(3089)` ngay tại lần đọc đó. Game vẫn đọc trạng thái thật mỗi lần, giữ nguyên khung cắt, thứ tự vẽ và framebuffer. Chỉ áp dụng nếu nhận diện chính xác một vị trí trong mẫu. Khi nâng phiên bản Godot, nếu mẫu đã đổi, script cảnh báo và giữ nguyên JavaScript gốc. [Bài kiểm tra](../TopdownFlag-web/test/webgl-present.test.mjs) xác nhận cả bật và tắt cắt hình, mẫu lạ, mẫu trùng và chạy lại nhiều lần.

Thử cùng một PCK trung gian `99D5BBB8D01C1D66` trên Intel UHD trong 60 giây mỗi lượt, bản gốc đạt 46,78 FPS, P95 35,3 ms và 34 khung trên 50 ms. Chỉ đổi truy vấn WebGL được 63,68 FPS, P95 25,8 ms và 10 khung trên 50 ms. Đây là một cặp thử, có khác biệt ngẫu nhiên trong diễn biến trận.

## Giảm công việc trong game

- **Tìm đường và tìm chỗ nấp.** [DemoNavigation](../game/playtest/demo_navigation.gd) nhóm điểm theo ô không gian. Thay vì quét 2.075 điểm mỗi lần, bot xét các ô giao vùng tìm kiếm. Thử đường tới điểm gần nhất trước, kiểm tra phương án khác khi bị chắn. Vẫn xét va chạm thực tại thời điểm ra quyết định, gồm cả tường băng mới mọc. [So với quét toàn bộ](../tests/navigation_index_regression.gd) tại 128 vị trí cho kết quả giống nhau cả điểm kết nối lẫn chỗ nấp, trung bình 106,8 ứng viên cho điểm kết nối.
- **Đạn, mảnh frag và tầm nhìn.** [Projectile](../game/weapons/projectiles/projectile.gd), [FragShard](../game/weapons/projectiles/frag_shard.gd) và [DemoCombat](../game/weapons/effects/demo_combat.gd) dùng lại đối tượng truy vấn, vẫn kiểm tra từng đoạn ở mỗi tick. Mỗi viên có danh sách loại trừ riêng. Trail dùng chung đường cong độ rộng, giữ màu, độ dài và thời gian riêng.
- **HUD.** [Thông báo](../game/ui/match_events.gd) đo chiều rộng chữ khi thêm dòng, chỉ cần vẽ lại khi nội dung hay hoạt ảnh thay đổi. Hiệu ứng trượt, sáng, biến mất và thành tựu vẫn chạy. [HUD trận](../game/ui/match_hud.gd) tránh cập nhật lại số máu và đạn trùng nhau. [HUD chính](../game/ui/demo_hud.gd) bỏ việc dò chấm người chơi trên minimap đang ẩn, bản đồ lớn vẫn cập nhật riêng.
- **Trận đấu và nhân vật.** [DemoMatch](../game/playtest/demo_match.gd) lưu tham chiếu tới các vùng căn cứ, tiếp tục dùng kích thước và vị trí thật. Bỏ các bước không có việc khi nhân vật không ở trong nước, chưa có buff và vệt gió đang tắt. Giữ độ khó, nhịp vật lý, số lượng bot, số hạt và thời lượng hiệu ứng.

## Cách kiểm tra lại

Lần thử xuất thẳng từ thư mục làm việc có thông báo lỗi lưu thiết lập editor và đọc các resource thẻ bài. Đã bỏ gói đó. Bản dùng để đo và bàn giao được xuất từ bản sao sạch của mã đang làm, cấu hình project, icon và `assets/Chosen assets from raw assets and gen assets`, với cache Godot riêng và đã import trước khi xuất. Lần xuất này không báo lỗi. Khi gặp lỗi tương tự hãy kiểm tra log import và export trước khi thay gói đang chạy.

Từ thư mục `TopdownFlag-web`, sau khi xuất Web Demo vào `public/game/index.html` chạy hai lệnh sau.

```powershell
npm run prepare:game
node scripts/measure-game.mjs
```

[Trang đo local](../TopdownFlag-web/scripts/measure-game.mjs) in địa chỉ 127.0.0.1. Bấm Play, chờ hết đếm ngược, chọn **Đo 60 giây**. Giữ tab ở trước, chạy bắn, mở bản đồ và giao tranh. Trang hiển thị GPU nếu trình duyệt cho phép, kích thước canvas, FPS, số giây đạt 60 FPS, P95, P99 và khung chậm. Thử cả đoạn tranh cờ, giữa map có boss và nhiều đạn. Giữ cùng máy, cỡ cửa sổ và nguồn điện để dễ so. Ctrl+C để dừng. Lệnh chuẩn bị đã có trong GitHub Actions.

### Kiểm tra chéo

Trong lượt Edge, bảng điểm vẫn đang mở ở ảnh chụp cuối. Vì vậy số đo đó có cả thời gian với lớp giao diện phủ lên trận đấu.

Trên Edge 159 chạy ẩn với Intel UHD, dùng chính trang đo sau đếm ngược và thử thêm H, M, Tab. Kết quả 81,5 FPS, 45/60 giây đạt từ 60 FPS, P95 22,8 ms, P99 49,4 ms và 44 khung trên 50 ms. Không có lỗi console. Lượt này có nhiều khung chậm, cần kiểm tra thêm trên thiết bị khác. Kịch bản khác Chrome nên không dùng để xếp hạng hai trình duyệt.

Cả 24 bài kiểm tra Godot có tên kết thúc bằng `_regression.gd` đều qua sau khi [cập nhật kiểm tra Nhật Phượng](../tests/astral_weapons_regression.gd). Tốc độ 6.000 px/s và trail 814 × 18 px đã có sẵn trong resource trước khi tối ưu, khác với hai giá trị kỳ vọng cũ. Bổ sung kiểm tra chiều dài và độ rộng thực khi bay, giữ nguyên resource. Sáu kiểm tra Node về WebGL và bridge đều qua. Một server và hai client Godot trên loopback xác nhận di chuyển, đạn, hạ gục, hồi sinh, cờ, điểm 1–0. Đây là kiểm tra chức năng mạng. Các lượt đo FPS ở trên đều chơi với bot tại máy.

Hai GPU nằm trên cùng một laptop. Chưa có đủ dữ liệu để khẳng định 60 FPS trên đa số thiết bị, đặc biệt là máy cấu hình thấp, nhiều máy khác hãng và thiết bị di động. Cần phân biệt thử trên máy có màn hình tần số quét cao với màn hình 60 Hz. Khi chạy trên màn hình 60 Hz, ngay cả việc lệch một khung ở ranh giới một giây cũng có thể cho 59 và 61 ở hai giây kế tiếp.

Dữ liệu thô cục bộ ở `D:\Godot project\.tools\topdown8\fps`. Các cặp `rgBefore`, `igBefore`, `rgFinal`, `igFinal` ứng với bảng. Chạy `node finalStats.cjs` trong thư mục đó để đọc lại. Bản trước khi thay nằm trong `beforeRtx`. Xem [tối ưu HUD, map và snapshot trước đó](web-performance-results.md).
