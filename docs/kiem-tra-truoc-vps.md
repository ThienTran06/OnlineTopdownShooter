# Outpost · Kiểm tra trước khi thuê VPS

**Kết luận** — Đã chơi được PvP trên máy phát triển. Nên đóng gói và chạy thử được phòng Linux từ bản mã sạch trước khi trả tiền thuê dài hạn. Sau đó thuê theo giờ hoặc một tháng để thử Internet có giới hạn. Chưa nên phát link công khai bằng image web hiện tại.

Phạm vi là bản làm việc trên Windows ở HEAD `d538bc8` cộng các thay đổi trên máy, Godot 4.7.2 và Node 26.14. CI dùng Node 24. Không sửa gameplay, không ghi vào dữ liệu thật, không thuê máy. Các nhận định về Linux và chất lượng đường truyền cần kiểm tra trên môi trường triển khai.

## 1. Những gì đã chạy thật

| Bài thử | Kết quả và giới hạn |
|---|---|
| Website | Lint, 8/8 bài Node và build Vite vào thư mục riêng đều qua. Có kiểm tra API tài khoản, kết quả, phân tách chế độ và mã WebGL. |
| Gameplay Godot | 26/28 script độc lập chạy sạch. Đã thử pose 32 định nghĩa súng hai đội, các kiểu đạn và beam, dao, grenade, phép, boss, bot hộ tống, loot, HUD, cờ, bản đồ và snapshot. Hai bài còn lại có lỗi trong cách dựng bài thử, xem mục 3. |
| Mạng trực tiếp | 5/5 kịch bản, mỗi bài 1 server và 2 client Godot. Hai máy nhận cùng điểm 1–0. Kiểm tra di chuyển, bắn, hạ gục, hồi sinh, cờ, đổi súng, nạp, wheel, loot, radar, tàng hình, phép, grenade, beam và boss. Xem [tests](../tests/). |
| Ghép phòng | [probe-rejoin](../TopdownFlag-web/scripts/probe-rejoin.mjs) qua cả 5 trường hợp. Một người chờ 25 giây, đối thủ rời lúc đếm ngược, chia đội, vào muộn, vào lại đúng ghế với vé mới, rời chủ động và hết hạn sau 60 giây. |
| Hai trình duyệt | Hai phiên Chrome ẩn độc lập chạy bản Web thật, khác đội. Một bên tải lại trang và về đúng ghế số 2. Bên kia vẫn nhận 342 khung WebSocket trong khoảng đó. Lượt đầu có lỗi API `EPERM` và chỉ một bên vào được. Lượt sau không tái hiện lỗi này. |
| Hai tài khoản | Dùng bản sao server chỉ rút thời lượng trận xuống 12 giây. Cả hai thấy kết quả và K/D. Mỗi tài khoản có đúng 1 lịch sử PvP, 0 lịch sử bot, đúng đội và đúng người. Bấm chơi lại ngay gặp lỗi 409. Thử này kiểm tra kết thúc trận, không dùng làm phép đo đồng hồ hay độ bền 10 phút. |
| Đóng gói | Không có Docker CLI trong môi trường kiểm tra. Đã chạy Node production không có `GODOT_BIN`, tương ứng điều kiện thiếu engine trong Dockerfile. `/api/health` trả 200, `/api/game` trả 200 và `available=true`, nhưng yêu cầu join hợp lệ trả 503 `OFFLINE`. Chưa chạy image Linux. |

## 2. Việc cần xong trước khi đưa người chơi lên máy chủ

### Ưu tiên 0 · Làm trên máy phát triển trước

1. **Đưa đủ mã và tài nguyên vào một bản phát hành có thể dựng lại.** Lúc bắt đầu kiểm tra có 124 mục đã sửa và 112 mục chưa theo dõi theo cách Git gộp thư mục. Trong đó có [game/network](../game/network/), [rooms.mjs](../TopdownFlag-web/server/rooms.mjs), [migration 002](../TopdownFlag-web/server/migrations/002-modes.sql), script chuẩn bị Web và file ngôn ngữ. Soát diff theo nhóm rồi thử checkout sạch. Không đưa SQLite, dữ liệu cá nhân, asset raw hay file đo vào Git.
2. **Thêm Godot chạy phòng vào gói Linux.** [Dockerfile](../TopdownFlag-web/Dockerfile) chỉ chép Node, server, giao diện và bản export cho trình duyệt. [Workflow](../.github/workflows/topdownflag-web.yml) dùng Godot lúc build và chỉ kiểm tra HTTP trong image. [rooms.mjs](../TopdownFlag-web/server/rooms.mjs) cần một executable thật và một project đã import để khởi chạy [local_session.tscn](../game/network/local_session.tscn). Đợt đầu nên để Node và Godot cùng container, cùng loopback và thư mục roster tạm. Dùng bản Linux cùng phiên bản, đặt `GODOT_BIN` và `OUTPOST_PROJECT` đúng đường dẫn, chạy dưới tài khoản ứng dụng. Nếu chuyển sang gói server PCK riêng, phải sửa cách khởi chạy và kiểm thử lại.
3. **Chặn phát hành khi PvP chưa sẵn sàng.** Tách kiểm tra tiến trình, tài nguyên Web và khả năng mở phòng. CI cần dùng đúng image cuối để ghép hai người, vào được trận qua WebSocket và nhận snapshot. Kiểm tra build web, build room và phiên bản giao thức cùng đợt. Hiện chuỗi `ab12-1` lặp trong web, server và script thử. Workflow hiện đẩy image lên GHCR khi push main thành công. Chưa có bước tự nâng cấp VPS.
4. **Sửa lỗi Chơi lại.** [Play.jsx](../TopdownFlag-web/src/Play.jsx) xóa vé khi có kết quả và cho bấm ngay. [rooms.mjs](../TopdownFlag-web/server/rooms.mjs) dòng 87–91 trì hoãn dọn phòng 5 giây, dòng 196 vẫn coi người ở phòng đã kết thúc là đang chơi. Đã thấy `409 DUPLICATE` rồi `200 waiting` khi thử lại sau hơn 5 giây. Cho phép xếp trận mới ngay khi phòng cũ finished, không tính các phiên này vào giới hạn 20. Vẫn giữ thông tin người tham gia để lưu kết quả, bảo đảm dọn phòng cũ không xóa phiên mới. Thử bấm ngay và bấm liên tiếp ở cả hai đội.
5. **Đồng bộ thời hạn tải Web và giữ chỗ.** Khi gán ghế, server cho 60 giây. Trang Web sau đó mới tải game và cho phép chờ 90 giây. Với đường truyền 8 Mbps, riêng 64,64 MB chưa nén đã mất ít nhất khoảng 65 giây. Ưu tiên nạp trước khi tìm trận hoặc gia hạn có giới hạn ở trạng thái đang tải. Tách thời hạn kết nối lần đầu khỏi 60 giây nối lại. Hiển thị rõ khi hết hạn và cho tìm lại. Thử mạng 5–10 Mbps, cache trống, một người tải chậm, đổi tab và rớt mạng.

### Ưu tiên 1 · Xong trước khi gửi link thử

- **Lỗi vào phòng trên Windows.** Một lần API ghi `EPERM`, một trang không mở được iframe. Chưa đủ bằng chứng xác định lỗi ở thao tác tệp nào, cũng chưa biết có xảy ra trên Linux. Ghi tên thao tác, mã phòng, thời điểm và trạng thái ghép khi lỗi, không ghi token. Kiểm tra đường ghi và đổi tên `roster.json`, rollback nếu gán chỗ thất bại, chạy lặp nhiều lượt ghép và rời.
- **Mất kết nối.** Giữ chỗ hoạt động khi kết nối đóng rõ ràng. Khi Wi-Fi mất đột ngột, thời điểm phát hiện mất kết nối có thể khác. Bổ sung đo RTT, theo dõi lần nhận dữ liệu cuối và thử mất mạng không báo trước. Bộ đếm 60 giây hiện bắt đầu khi nhận `DISCONNECTED`. Vé nằm trong sessionStorage, tải lại cùng tab đã qua. Đóng hẳn tab, khởi động lại server và phục hồi giữa trận là các trường hợp khác.
- **Đường truyền.** Đặt HTTPS và WSS cùng tên miền. `TOPDOWNFLAG_ORIGIN` cần đúng origin, ví dụ `https://play.example.com` không có dấu / cuối vì phần WebSocket so chuỗi trực tiếp. Chỉ mở cổng web qua proxy và chuyển tiếp `/arena/` đến Node, giữ các phòng trên 127.0.0.1. Xem [hướng dẫn Nginx về WebSocket](https://nginx.org/en/docs/http/websocket.html).
- **Đăng ký và đăng nhập đồng thời.** [auth.mjs](../TopdownFlag-web/server/auth.mjs) dòng 83–85 dùng chung bộ giới hạn 20 yêu cầu trong 15 phút. Nếu Express chỉ thấy địa chỉ của proxy, cả nhóm có thể bị tính chung. Cấu hình theo [mô hình proxy tin cậy của Express](https://expressjs.com/en/guide/behind-proxies/) và kiểm tra cả tình huống phòng máy dùng chung mạng.
- **Lưu lịch sử.** [database.mjs](../TopdownFlag-web/server/database.mjs) dùng SQLite WAL đồng bộ, có thể chờ ghi tới 5 giây. [saveRoom](../TopdownFlag-web/server/matches.mjs) dùng transaction, có chống ghi trùng, nhưng nơi gọi từ sự kiện stdout chưa xử lý ngoại lệ. Tách việc lưu lỗi khỏi luồng phòng, lưu hàng đợi ghi lại bền vững theo mã trận, báo lỗi và thử khôi phục. Gắn ổ dữ liệu bền vững cho `/app/data`, sao lưu ngoài máy bằng [SQLite Online Backup](https://www.sqlite.org/backup.html), phục hồi thử vào DB riêng. Tránh chép mỗi file .sqlite khi còn đang ghi.
- **Cập nhật bản game.** Khi nhận SIGTERM, Node ngừng nhận join mới nhưng vòng ghép còn có thể tạo phòng từ hàng đợi đang chờ. Cho hủy hoặc trả trạng thái bảo trì, đợi trận đang chạy kết thúc, đặt thời gian dừng tiến trình đủ dài. Có phương án xử lý phòng bị treo. Triển khai bằng tag theo commit và giữ bản trước để quay lại. Không trông chờ nối lại trận đang chạy sau khi Node khởi động lại vì phiên và phòng ở RAM.

## 3. Gameplay và độ tin cậy của bộ kiểm thử

- **Luật đang chạy.** Một phòng có 10 chỗ. Bốn người có thể tạo phòng ngay với tối thiểu 2 người mỗi bên. Đến 25 giây hạ xuống tối thiểu 1 người mỗi bên, nếu chỉ còn một người thì có lựa chọn chơi máy hoặc tìm tiếp. Người mới được ghép vào phòng còn ghế, kể cả phòng đang chơi. Hồi sinh 10 giây, tối đa 1 bot Hard mỗi đội, còn lại Medium. Play with Bots chạy trong trình duyệt và lịch sử riêng. Xem [DemoMatch](../game/playtest/demo_match.gd) và [LocalSession](../game/network/local_session.gd).
- **Nên giới hạn vào trận muộn.** Hiện điều kiện nhận người chỉ xét phòng chưa kết thúc và còn chỗ. Thử ngừng thêm người mới khi còn dưới 60 giây hoặc một đội đã có 4 cờ. Cho reconnect giữ ghế như cũ. Nếu hết chỗ, hiển thị tình trạng và cho hủy, tránh chờ mãi ở 0 giây khi đã giới hạn số phòng. Đây là đề xuất cần thử, chưa thay luật.
- **Tài nguyên map.** Rà 345 đường dẫn tài nguyên tĩnh duy nhất, không thấy file thiếu hoặc sai hoa thường trên tập mã hiện có. Hai đường dẫn ở [outpost_v4_minimal.tscn](../game/arena/outpost_v4_minimal.tscn) dòng 14, 16 vẫn trỏ vào Gen assets. Cả hai UID khớp tài nguyên trong Chosen, bản thử chỉ chứa Chosen vẫn mở được. Nên lưu lại đúng đường dẫn Chosen của tool-chest và armory-workbench, kiểm tra đủ 4 vị trí ở hai căn cứ sau import sạch.
- **Hai bài Godot trả mã 0 dù có lỗi.** [release_flow.gd](../tests/release_flow.gd) gọi start_round trước khi navigation có dữ liệu, dẫn đến 60 lỗi gọi intersect_shape trên null trong lần chạy này. [outpost_rewards_regression.gd](../tests/outpost_rewards_regression.gd) còn đợi tên “Bot xanh 1” và phím phụ ở chỉ số 1 đã bỏ. Chạy lại ở thư mục kiểm tra riêng với điều kiện chờ khởi tạo, tên riêng và chỉ một phím đã qua cả hai. Đây là lỗi bài thử, chưa thấy bằng chứng người chơi mở trận bình thường gặp lỗi tương tự. Cần cập nhật test gốc và cho CI kiểm tra cả log, dấu hiệu hoàn tất lẫn exit code.
- **Trải nghiệm khi có ping.** Vị trí người điều khiển lấy từ [snapshot](../game/network/outpost_snapshot.gd). [LocalSession](../game/network/local_session.gd) chỉ làm mượt hình ảnh nhân vật khác. Đo riêng thời gian từ bấm phím tới lúc thấy nhân vật di chuyển, ngắm và bắn ở RTT 30, 60, 100, 150 ms. Nếu chậm, ưu tiên dự đoán di chuyển cục bộ, gắn số thứ tự input, đối chiếu với server và điều chỉnh sai lệch. Giữ sát thương, đạn, cờ và kết quả do server quyết định. Chưa cần đổi giao thức chỉ từ kết quả localhost.
- **Trình duyệt.** Đo lại trên Chrome, Edge và Firefox ở cửa sổ thường, mở rộng và F11, màn hình 100%, 125%, 150%. Thử Esc, wheel băng, đổi ngôn ngữ, mất focus khi giữ bắn, nền tab 30–60 giây, trở lại trận, nhiều khói và beam. Bài [GPU cũ](web-performance-gpu.md) cho thấy Intel UHD có lúc tụt dưới 60 FPS dù trung bình trên 60. Chưa đo FPS của bản hiện tại trên máy người chơi. Không cần giảm chất lượng art hay bỏ hiệu ứng dựa trên các số đo server.

## 4. Hiệu năng và ngân sách mạng

Mỗi phòng chạy một tiến trình Godot. Bài [probe-room](../TopdownFlag-web/scripts/probe-room.mjs) dùng các client tự động di chuyển và bắn, không dựng hình. Một cửa sổ thống kê gồm 600 tick. Bảng chỉ tính sau PLAYING, bỏ cửa sổ đầu còn trộn đếm ngược và bỏ phần sau RESULT. P95 và P99 là giá trị **lớn nhất trong các cửa sổ**, không phải phân vị gộp toàn trận. Cột cuối là trung bình dữ liệu snapshot sau nén trên mỗi người theo thời gian mô phỏng.

| Bài | Cửa sổ | Tick dưới 16,67 ms | P95 / P99 cao nhất | kB/s mỗi người |
|---|---:|---:|---:|---:|
| Mới · 1 phòng × 10 client | 5 | 99,93% | 7,72 / 11,03 ms | 36,5 |
| Mới · 2 phòng × 10 client | 12 | 99,94% | 7,96 / 11,18 ms | 34,4 |
| Cũ · 4 phòng × 5 client và 5 bot | 12 | 99,99% | 6,82 / 10,87 ms | 53,9 |
| Cũ · 4 phòng × 2 client và 8 bot | 8 | 100% | 4,88 / 6,70 ms | 55,0 |
| Cũ · 1 trận 10 phút, 4 client và 6 bot | 59 | 95,94% | 22,29 / 42,14 ms | 55,0 |

Hai phòng mới có 7.196/7.200 tick trong ngưỡng. Bài 20 client chạy với tham số 100 giây, lấy được khoảng 60 giây mẫu mỗi phòng. Client tự động không đại diện đủ việc dùng item, combat và số trình duyệt thực. [Số liệu cũ](outpost-release-ab.md) chỉ để đối chiếu. Trận dài từng có 20/59 cửa sổ P95 trên 16,67 ms. Không thể quy kết nguyên nhân riêng cho bot nếu chưa đo cùng điều kiện. Lần thử cũ với 10 phòng thưa đã dừng khi RAM máy chạy cả client lẫn server xuống thấp. Không suy ra RAM tối thiểu cho VPS từ RAM máy phát triển.

**Việc tối ưu đáng làm trước**

1. **Nén bản tải đầu.** Đo trực tiếp `index.wasm`, `index.pck`, `index.js` tổng 64,64 MB. Thử gzip mức 6 trong bộ nhớ còn 32,50 MB, giảm khoảng 49,7%. Express hiện trả wasm không có Content-Encoding khi được hỏi gzip và br. Nên nén sẵn khi build, kiểm tra đúng MIME và header ở proxy. Dùng URL theo phiên bản cho file lớn, cho phép cache dài với URL này. HTML và thông tin phiên bản cần kiểm tra lại khi cập nhật. Giữ nguyên art, âm thanh và hiệu ứng.
2. **Đo rồi mới tối ưu CPU.** Chạy hai phòng đủ 10 phút, thêm kịch bản nhiều bot, boss, cháy, băng, khói và người vào giữa trận. Ghi thời gian riêng của AI/tìm đường, va chạm, xử lý loot, tạo và nén snapshot. Thu CPU và RSS theo từng PID, event-loop delay của Node, số tick thực trong một giây đồng hồ và bộ nhớ sau nhiều lần đóng phòng. Bộ đo hiện tại không tính mọi chi phí hệ điều hành và mạng.
3. **Theo dõi dữ liệu gửi.** Server đang gửi 30 snapshot/s, nén và dùng lại gói theo đội, bỏ qua dữ liệu không đổi ở một số trường. Với 20 người, giả sử 35–60 kB/s mỗi người, tải ra khoảng 5,6–9,6 Mbps, tương đương 2,52–4,32 GB/giờ khi đủ người. Cần cộng thêm RPC, giao thức mạng, lượt tải game và dự phòng đột biến. Con số này chưa phải hóa đơn thực tế. Theo dõi hàng đợi gửi, tuổi snapshot, mất kết nối và độ trễ khi tab bị đưa xuống nền.

## 5. Đề xuất thuê và điều kiện mở thử

**Cấu hình khởi điểm để đo** — Một máy Linux x86-64, 4 vCPU ưu tiên hiệu năng đơn nhân ổn định, 8 GB RAM, SSD và gói có báo cáo lưu lượng ra. Đây là mức đề xuất để thử, chưa phải cấu hình tối thiểu đã kiểm chứng. Chọn một khu vực trước để đủ người ghép. Đo từ mạng Việt Nam và Đông Nam Á đến điểm thử ở Việt Nam và Singapore trước khi chốt. Chưa cần chia nhiều cụm, thêm Redis hoặc chuyển cơ sở dữ liệu chỉ vì mục tiêu 20 người.

| Mốc | Đạt khi |
|---|---|
| Trước khi thuê dài hạn | Dựng sạch bản Linux từ đúng commit, CI thử vào phòng thật, hai test gốc hết lỗi, bấm Chơi lại ngay không báo trùng, máy mạng chậm có lối vào lại rõ ràng. |
| Thử kín với 4–6 người | Có HTTPS/WSS, đăng ký, đăng nhập, chơi bot và PvP riêng, reconnect, ghi điểm, kết quả đúng từng tài khoản, không cần mở cổng phòng ra Internet. Có bản sao DB phục hồi được. |
| Mở đến 10 rồi 20 người | Đặt `MAX_ROOMS=2` khi thử 20 người, bỏ `OUTPOST_TEST_CAPACITY`. Giới hạn phiên hiện tại là 20, mặc định giới hạn phòng là 10. Chạy 2 phòng đủ người và 2 phòng nhiều bot ít nhất 3 trận liên tiếp. Thử rời, vào lại và cập nhật phiên bản giữa các lượt. |
| Mức đề nghị | Trong các trận đủ tải, ít nhất 99% tick dưới 16,67 ms, không có giai đoạn chậm kéo dài, không thấy RAM tăng liên tục, không mất hay ghi trùng kết quả. Theo dõi RTT P95 theo nhà mạng, ưu tiên dưới 100 ms cho nhóm thử và kiểm tra cảm giác điều khiển trực tiếp. Không đánh đồng tick server với FPS trình duyệt. |

**Nên hoãn** mở rộng kho đồ, thay nền tảng mạng và mua VPS dài hạn đến khi đã có số liệu Internet. Việc cần nhất là khả năng đưa cùng một phiên bản lên máy, chơi liên tục nhiều trận, xem lỗi và quay về bản trước khi cần.
