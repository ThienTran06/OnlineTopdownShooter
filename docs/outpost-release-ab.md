# Outpost 5v5 trên máy phát triển

## Chơi thử

1. Mở [Outpost](http://127.0.0.1:3012/play) khi máy chủ đang chạy. Nếu vừa cập nhật, nhấn Ctrl + F5. Lần đầu mặc định tiếng Anh. Có thể chọn VI trên trang hoặc vào Esc → Settings → Display → Language → Tiếng Việt → Apply.
2. **Play with Bots** mở trận trên trình duyệt với bạn và chín bot. Khách vào chơi ngay. Muốn lưu lịch sử, hãy đăng nhập trước trận. Trận bot có mục riêng trong hồ sơ.
3. **Quick Play** ghép người chơi vào phòng 5v5. Để thử một mình trên máy, mở hai cửa sổ khách riêng biệt hoặc hai tài khoản khác nhau. Với hai người, chờ đến mốc 25 giây để xếp mỗi người vào một đội. Thời gian tải Web và đếm ngược đầu trận tính riêng.
4. Muốn thử lỗi tụ quanh cờ, mang cờ địch về khi cờ nhà vẫn ở bia. Đi sang hai bên trước cổng. Hai bot có thể hộ tống, hai bot khác tuần tra các lối trước căn cứ. Khi giao tranh, mất cờ nhà hoặc có lệnh săn boss, nhiệm vụ của bot có thể thay đổi. Thử thả cờ bằng G rồi nhặt lại. Về vòng nộp cờ và đứng yên giữ F đủ 5 giây.

## Chạy lại

Máy thử dùng Godot 4.7.2 bản console, Node 26.14 và PowerShell. Dùng bản xuất Web Demo đơn luồng, renderer Compatibility. Mở PowerShell trong thư mục chứa project.godot. Thay đường dẫn Godot nếu đã chuyển máy.

```powershell
$env:GODOT_BIN = 'D:\Godot project\.task_backups\outpost_hud_6_steps\engine\Godot_v4.7.2-stable_win64_console.exe'
Set-Location TopdownFlag-web
.\scripts\play-local.ps1 -Port 3012
```

Nhấn Ctrl + C trong cửa sổ chạy lệnh để dừng. Mặc định dùng dữ liệu ở `TopdownFlag-web/data/topdownflag.sqlite`. Bản xem thử do trợ lý mở dùng tệp riêng `D:\Godot project\.task_backups\topdown_ab12\local.sqlite`. Đặt biến môi trường `TOPDOWNFLAG_DB` trước khi chạy nếu cần dùng lại tệp đó. `OUTPOST_PROJECT` chỉ đến thư mục có project.godot của server, mặc định là dự án gốc.

Khi sửa game, xuất lại Web và ghép cùng phiên bản server. Từ thư mục dự án gốc, sau khi đặt GODOT_BIN và cài export templates tương ứng, chạy các lệnh dưới. Lần đầu cần `npm ci` trong TopdownFlag-web. Nếu chỉ sửa giao diện React, chỉ cần kiểm tra và dựng lại web.

```powershell
& $env:GODOT_BIN --headless --editor --import
& $env:GODOT_BIN --headless --export-release 'Web Demo' 'TopdownFlag-web/public/game/index.html'
Set-Location TopdownFlag-web
npm run prepare:game
npm run check
.\scripts\play-local.ps1
```

Kiểm tra `/api/health` và `/api/game` trên địa chỉ đang chạy. Health kiểm tra Express, game kiểm tra tệp xuất. Cần vào Quick Play thật để xác minh Godot và WebSocket.

## Tra cứu mã nguồn

| Mốc | Thay đổi và nơi xem |
|---|---|
| A1–A3 | [ArenaText](../game/ui/arena_text.gd) chứa các chuỗi hiển thị và tên súng. [Cài đặt](../game/ui/match_preferences.gd) lưu lựa chọn. [Trang chơi](../TopdownFlag-web/src/Play.jsx) liên kết game với website. Tên súng có thật và danh hiệu tiếng Anh được giữ nguyên. Kho có 29 súng đang chơi và 3 dự phòng. |
| A4 | [Nhân vật](../game/player/demo_pawn.gd) cuộn qua ô có đồ. Khi cầm một trong hai thẻ băng, lăn chuột chỉ xoay băng. Mỗi hành động có một phím chính. |
| A5–A6 | [Trận đấu](../game/playtest/demo_match.gd) dùng hồi sinh 10 giây, có tối đa một bot Hard mỗi đội, các bot còn lại Medium trong trận phát hành. Bảng kết quả có K/D. Hồ sơ phân biệt PvP và đấu máy. |
| B1–B3 | [Điều phối](../TopdownFlag-web/server/rooms.mjs) tạo một tiến trình Godot cho mỗi phòng. [Phiên mạng](../game/network/local_session.gd) nhận thao tác và xử lý trận. Mỗi chỗ có vé kết nối dùng một lần. |
| B4 | [Lịch sử](../TopdownFlag-web/server/matches.mjs) ghi PvP từ kết quả tiến trình phòng. Mã phòng và tài khoản ngăn ghi trùng. Thành tích đấu máy do trình duyệt gửi chỉ dùng trong lịch sử đấu máy. |
| B5 | [Đồng bộ](../game/network/outpost_snapshot.gd) dùng lại dữ liệu theo đội, bỏ phần trang bị và loot không đổi, gửi lại trạng thái đầy đủ khi cần. |
| B6 | [Khởi động](../TopdownFlag-web/scripts/play-local.ps1) chỉ lắng nghe trên máy này. Trong bản phát hành, menu I và nút nghe thử huy hiệu đã được ẩn. |

### Khi đồng đội mang cờ

Trước đây các bot cùng chọn một đích ở bia cờ nhà. Khi đến đủ gần, chúng dừng và chặn nhau. [DemoBot](../game/playtest/demo_bot.gd) chia vai cho các bot còn sống, bỏ qua người thật và người mang cờ. Hai vị trí đầu đi ở hai bên người mang cờ. Hai vị trí tiếp theo luân phiên tuần tra hai làn trước căn cứ. [DemoNavigation](../game/playtest/demo_navigation.gd) tìm điểm đi được gần vị trí mong muốn. Bot tránh đồng đội ở gần và nhường thêm chỗ cho người mang cờ. Thao tác nộp cờ được ưu tiên để tránh hủy tiến độ.

### Ghép trận và mất kết nối

Ưu tiên phòng đang có chỗ. Khi tạo mới, chờ đủ bốn người hoặc tối đa 25 giây. Khi hết thời gian, cần ít nhất một người ở mỗi đội. Một mình thì có thể tìm tiếp hoặc chủ động chọn chơi với máy. Chỗ trống do bot đảm nhận. Server giới hạn 20 người, kể cả chỗ đang giữ. Khi mất mạng, mở lại trong cùng phiên trình duyệt trong 60 giây để lấy vé mới. Rời trận chủ động trả chỗ ngay. Trận đang chạy có thể nhận người vào muộn.

## Kết quả kiểm tra local

- [Tái hiện bot tụ ở bia cờ](../tests/bot_escort_regression.gd) đặt bốn bot cụm sát cờ nhà trên từng phe. Sau khoảng 2 giây mô phỏng, khoảng cách nhỏ nhất giữa hai bot là 329 px bên xanh và 445 px bên đỏ trong lần chạy có seed cố định. Bốn đích đều khác nhau và không bị chặn tại các thời điểm kiểm tra. Đã thử di chuyển người mang cờ, dành hai bot cho boss, thả cờ và đứng yên nộp. Đây là số đo của kịch bản, không phải khoảng cách cố định trong trận.
- [Kiểm tra bản phát hành](../tests/release_flow.gd) chạy EN → VI → EN, kiểm tra sáu tab, chuyển phím cũ, cuộn qua ô trống và xoay băng. Đã nhìn trực tiếp trang Web trong Chrome, thử chơi với máy và Quick Play cùng ba client Godot, đổi ngôn ngữ trong game và kiểm tra cả trang chứa game. Chưa duyệt bằng mắt mọi thông báo và tổ hợp kích thước màn hình.
- [Trận mạng](../tests/local_multiplayer.gd) chạy một server và hai client. Cả ba ghi nhận di chuyển, bắn, hạ gục, hồi sinh và kết quả 1–0. [Thử ghép lại](../TopdownFlag-web/scripts/probe-rejoin.mjs) kiểm tra một người chờ hết giờ, đối phương rời hết khi đếm ngược, chia đều hai người, vào muộn, nối lại đúng chỗ bằng vé mới, rời hẳn và hết thời hạn giữ chỗ.
- `npm run check` qua lint, 8 kiểm thử và build. Có kiểm thử lịch sử riêng, nâng cấp cơ sở dữ liệu và gửi trùng. Các nhóm Godot HUD, hình học bản đồ, trang bị và đồng bộ đã chạy trên máy phát triển.

### Tải máy chủ

Dữ liệu dưới đây lấy từ các lần kiểm tra trong đợt A và B trên cùng máy phát triển. Mỗi cửa sổ gồm 600 lần xử lý của một phòng. Bỏ cửa sổ đầu sau khi vào trận và cửa sổ kết thúc. P95 và P99 là giá trị cao nhất giữa các cửa sổ, giúp nhận ra lúc máy xử lý chậm. Dữ liệu gửi chỉ tính phần trạng thái nén, chia cho số client và thời lượng danh nghĩa, chưa tính giao thức.

| Cấu hình | Cửa sổ | Tick dưới 16,67 ms | P95 / P99 cao nhất | kB/s mỗi client |
|---|---:|---:|---:|---:|
| 2 phòng × 10 client | 4 | 99,75% | 9,59 / 13,05 ms | 59,0 |
| 4 phòng × 5 client và 5 bot | 12 | 99,99% | 6,82 / 10,87 ms | 53,9 |
| 4 phòng × 2 client và 8 bot | 8 | 100% | 4,88 / 6,70 ms | 55,0 |
| 1 trận đủ 10 phút, 4 client và 6 bot | 59 | 95,94% | 22,29 / 42,14 ms | 55,0 |

Các client tự động gửi thao tác trên loopback. Số đo này phản ánh thời gian xử lý phía server. FPS của trình duyệt, độ trễ Internet và sức chứa VPS cần đo riêng. Thử 10 phòng × 2 đã dừng khi RAM trống dưới 1 GB trong lúc tạo client thứ 15. Chỉ nên lấy 4 phòng làm mốc đã thử đồng thời ở đây. Số đo 20 client là các lượt ngắn, còn trận 10 phút có một số khoảng chậm. Chưa thử 20 trình duyệt thật hay mất mạng đồng loạt.

Chạy lại từ TopdownFlag-web với GODOT_BIN đã đặt. Mỗi bài dùng SQLite và cổng thử riêng. Đợi bài thử tải kết thúc trước khi chạy lượt tiếp theo.

```powershell
node scripts/probe-rejoin.mjs
node scripts/probe-room.mjs 20 60 10
node scripts/probe-room.mjs 20 60 5
node scripts/probe-room.mjs 8 45 2
node scripts/probe-room.mjs 4 625 10
```

## Trước khi đưa lên VPS

1. Đóng gói Godot headless Linux, dự án server đã import, web và API cùng phiên bản. Khi đổi giao thức, cập nhật mã bản dựng đồng bộ phía web, server và bài thử. Không dùng biến OUTPOST_TEST_CAPACITY trên máy công khai.
2. Chỉ công khai HTTPS và WSS cùng tên miền. Chuyển tiếp WebSocket `/arena/` đến Node, cấu hình TOPDOWNFLAG_ORIGIN, giữ cổng phòng ở loopback. Kiểm tra độ trễ từ Việt Nam và các mạng Đông Nam Á trước khi chọn máy.
3. Lưu SQLite ở ổ bền vững, sao lưu nhất quán và thử phục hồi trên bản sao. Kiểm tra xử lý lỗi ghi kết quả, độ trễ từng vùng, bộ nhớ sau nhiều trận, số lần kết nối lại đồng thời và chi phí băng thông. Đặt MAX_ROOMS theo kết quả đo trên VPS.
4. Khi cập nhật, gửi SIGTERM cho Node để ngừng nhận trận mới, chờ phòng cũ kết thúc rồi chạy bản mới. Giữ bản cũ cùng bản sao dữ liệu để quay lại nếu cần. Chưa diễn tập thay phiên bản trên máy chủ thật. Push mã nguồn không tự cập nhật một VPS chưa cấu hình triển khai.
