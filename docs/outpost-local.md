# Outpost trên một máy

Mục tiêu là kiểm tra hai người cùng tác động lên **một trận**. Mỗi cửa sổ có một camera, HUD và nhân vật riêng. Server Godot chạy ẩn xử lý luật, tám bot và kết quả.

## Mở trận

Mở PowerShell trong thư mục có project.godot. Dùng Godot 4.7.2, mở dự án trong editor một lần để Godot nhập tài nguyên nếu vừa tải repo.

```powershell
.\tools\play_local.ps1
```

- Script mở server WebSocket trên 127.0.0.1 cổng 9086, chờ nó sẵn sàng rồi mở client Xanh bên trái và Đỏ bên phải. Xem tiêu đề cửa sổ để xác nhận đội. Hai người vào đủ thì bắt đầu đếm ngược theo scene Outpost.
- Bấm vào cửa sổ muốn điều khiển. Một máy với một bộ phím chuột chỉ điều khiển được cửa sổ đang có tiêu điểm. Có thể dùng Alt+Tab để đổi cửa sổ mà không bắn. Mở menu của một người vẫn cho trận tiếp tục.
- WASD di chuyển, chuột ngắm, chuột trái tấn công, R nạp, 1–5 đổi ô, T đổi chỗ hai súng và Q quay về ô trước. F lấy đồ hoặc cờ. Giữ F trong vòng nộp 5 giây, đứng yên và có thể bắn. G bỏ cờ. E nhận thưởng khi đủ năng lượng. Chuột phải mở vòng chọn khi cầm thẻ hoặc lựu đạn. H và M đổi hiển thị bản đồ. Phím thực tế phụ thuộc cài đặt cá nhân.
- F5 trong editor vẫn chạy một người với chín bot. I chỉ dành cho trận offline debug. Trong phòng WebSocket, server dùng Hard cho cả hai đội và tự tính khung nhìn dựa trên tỉ lệ màn hình từng client, giới hạn camera và độ sâu trong khói. Cần chạy lại server và cả hai client cùng phiên bản vì gói input và snapshot đã đổi.
- Đóng cả hai cửa sổ để kết thúc. Server do script mở tự tắt sau khoảng 5 giây khi đã hết client. Nếu chưa có ai vào thì chờ tối đa 30 giây. Đóng một cửa sổ giữa trận sẽ để nhân vật đứng yên, vẫn nhận sát thương và hồi sinh. Kết nối tiếp theo nhận chỗ trống. Đây là cơ chế thử trong máy, chưa xác thực danh tính.
- Muốn đổi cổng, thêm `-Port 9087`. Nếu Godot nằm chỗ khác, thêm `-Godot 'D:\Godot\Godot.exe'`. Thêm `-Preview` khi cần ảnh kiểm tra hai phía trong user://. Log riêng cho mỗi lần chạy ở thư mục TopdownFlag trong TEMP có kèm số cổng và thời gian mà launcher in ra.

## Chạy thủ công

Ba lệnh dưới dùng ba cửa sổ PowerShell tại gốc dự án, với godot có trong PATH. Có thể chạy riêng lệnh client để vào lại một chỗ trống trên server đang chạy. Server mở thủ công tiếp tục chờ phòng mới cho tới khi dừng bằng Ctrl+C.

```powershell
godot --headless --path . res://game/network/local_session.tscn -- --server --port=9086
godot --path . res://game/network/local_session.tscn -- --tile=0 --port=9086
godot --path . res://game/network/local_session.tscn -- --tile=1 --port=9086
```

## Từ phím bấm tới màn hình

1. `game/network/local_session.gd` tạo phòng và ánh xạ ID kết nối sang ghế. Ghế đầu là Player, ghế sau là bot đỏ đầu tiên. Tile chỉ chọn vị trí cửa sổ. Client gửi hướng đi, điểm ngắm, phím và thay đổi lựa chọn.
2. Server kiểm tra ghế và thế hệ trận. `_drive` gọi luật trong `game/playtest/demo_match.gd` và `game/player/demo_pawn.gd`. Server tự xác định vật phẩm gần nhất, sát thương, đạn, điểm, cờ và thời gian. Client chỉ dựng hình và HUD từ dữ liệu server gửi về. Khi mất input quá 450 ms, nhân vật ngừng di chuyển và hủy thao tác giữ.
3. `outpost_snapshot.gd` gửi trạng thái khoảng 30 lần mỗi giây. Hai client dùng cùng thứ tự catalog để giải mã ID vật phẩm. Luôn khởi động lại cả ba tiến trình sau khi đổi scene hoặc resource. `outpost_effects.gd` tái hiện đạn, beam, khói, băng và các hiệu ứng khác. `game/ui/demo_hud.gd` hiển thị thông tin từ góc nhìn đội tương ứng.
4. Hai client không có thẩm quyền báo trúng, sát thương hoặc tự cộng điểm. Mô hình thử nghiệm gửi trạng thái toàn phòng qua loopback. Cần giảm dữ liệu, lọc theo quyền nhìn, kiểm thử độ trễ, xác thực phiên, bảo vệ kết nối và nối website trước khi cân nhắc mạng công khai. Chưa thay đổi /play hay bản export Web.

## Kiểm thử

- `tests/outpost_local_regression.gd` kiểm tra cổng, bốn đoạn sông, tốc độ và tư thế. Các file `tests/*_regression.gd` chạy riêng bằng `godot --headless --path . --script res://tests/tên_file.gd`.
- `tests/local_multiplayer.gd` dùng dữ liệu kiểm thử để đặt hai người gần nhau, đặt HP đỏ còn 10 và đưa người lấy cờ vào vòng nộp. Kiểm tra lệnh đi, đạn, hạ gục, hồi sinh và giữ F đủ 5 giây. Mỗi bên phải thấy [1, 0]. Các giá trị thử chỉ nằm trong script kiểm thử.
- `tests/local_equipment.gd` đặt sẵn đồ và gọi boss sớm. Kiểm tra nhặt đồ, dao, niệm, băng, grenade, smoke, mảnh frag, beam và boss ở cả ba tiến trình. Bài này kiểm tra sự xuất hiện và trạng thái, không so sánh từng pixel.
- Với mỗi bài mạng, mở ba terminal, dùng cùng test và cùng port. Chạy lệnh đầu một lần rồi chạy lệnh sau hai lần, cách nhau khoảng nửa giây. Kiểm tra đủ ba dòng PASS=true và log không có SCRIPT ERROR hoặc ERROR. Bài tự thoát. Thay tên file lần lượt bằng local_equipment.gd, local_arcana.gd và local_combat_update.gd cho các bài tiếp theo.

- Bài local_combat_update.gd kiểm tra hai bên cùng nhận đúng kết quả đổi súng, giữ cò, nạp, điểm bắn trong khói, hồi dần, băng, lửa và phép nổ. Có thể bỏ --headless ở hai client và thêm --capture=<thư mục ảnh> sau dấu -- để xem ảnh của hai đội.
- Bài combat_profile.gd cần cửa sổ đồ họa. Dùng Godot với --windowed --resolution 1280x720 --disable-vsync --script res://tests/combat_profile.gd. Bài so sánh hai khoảng 2,5 giây với cùng 10 nhân vật đứng yên. Lần thứ hai có hai vùng khói, hai vùng lửa, hai tường băng và mười khẩu rifle bắn. Đây là phép thử chi phí hiệu ứng trên máy đang chạy, không đo độ trễ mạng.
- Bài combat_update_regression.gd chạy một tiến trình. Phép đo ngắm dùng cùng quỹ đạo mục tiêu chạy ngang trong mười lượt, mỗi lượt 10 giây. Phát trúng dự kiến được tính theo khoảng cách từ điểm ngắm tới vị trí dự báo của mục tiêu lúc đạn đến. Phép đo này tách riêng quyết định ngắm và lách của AI. Độ tản của từng súng, thời gian nạp và địa hình trong trận thật có thể làm kết quả thay đổi.

```powershell
godot --headless --path . --script res://tests/local_multiplayer.gd -- --server --port=19091
godot --headless --path . --script res://tests/local_multiplayer.gd -- --port=19091
```
