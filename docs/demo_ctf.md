# Chạy và chỉnh demo TopdownFlag

> [Đợt 1 · Menu I, HUD, Gorilla và loot ngẫu nhiên](dot-1.md) là hướng dẫn hiện tại. Các mô tả về vị trí đồ cố định ở dưới áp dụng khi chọn **Loot Mode → Fixed**.

[Hướng dẫn chỉnh project trong Godot](chinh-project-godot.md) có các bước căn pose, chỉnh từng resource, đặt loot và tra giá trị của map, bot, HUD và luật trận.

Mở project bằng Godot 4.7.2 rồi bấm **F5**. Scene hiện đếm ngược 3 giây và hồi sinh sau 5 giây. Bạn và bốn bot xanh đối đầu năm bot đỏ. Tất cả xuất phát với 200 HP và tốc độ gốc 600 px/s. Mỗi bot có bộ điều khiển và thời gian hồi sinh riêng. Các điểm đồ thử nằm gần cổng bắc của hai căn cứ. Bot đi theo các tuyến đã kiểm tra va chạm, tìm cờ khi rảnh và giao tranh khi nhìn thấy đối thủ. Muốn chỉnh lại máu, chọn **Player → Max Health** trong scene Outpost.

## Điều khiển

| Thao tác | Phím |
|---|---|
| Di chuyển và ngắm | WASD và chuột |
| Chọn hai ô súng, dao, thẻ, grenade | 1, 2, 3, 4, 5 |
| Dùng món ở ô đã chọn | Chuột trái |
| Hoán đổi vị trí hai súng | T. Vẫn cầm đúng khẩu đang dùng, cả khi nạp. |
| Quay lại ô vừa cầm | Q. Nếu ô chứa súng vừa đổi bằng T, Q đi theo khẩu đó. |
| Ném grenade | Giữ chuột trái tối đa 1,5 giây để tăng lực rồi thả. Con trỏ giới hạn quãng bay và trượt trên nền trống. Giữ đủ 3 giây sẽ kích hoạt tại chỗ và mất một quả. Đổi ô hoặc mở wheel trước khi kích hoạt để hủy. |
| Nạp đạn | R hoặc nhấn bắn lần mới khi băng trống và còn đạn dự phòng. Nhả rồi nhấn lại để bắn sau khi nạp. Nếu đang nạp mà còn đạn trong băng, nhấn bắn để ngắt nạp. |
| Nhặt đồ vào ô tương ứng còn chỗ, hoặc nhặt cờ | F |
| Nộp cờ địch trong vòng nộp của đội mình | Đứng yên và giữ F 5 giây |
| Thả cờ đang mang | G |
| Mở hoặc đóng vòng chọn thẻ hay grenade | Chuột phải ở ô 4 hoặc 5 |
| Chọn món trong vòng | Chuột trái |
| Thả một chồng hoặc đúng một món | Kéo ra ngoài vòng, giữ Shift nếu chỉ thả một món |
| Xem tỉ số, thời gian và mục tiêu | Tab |
| Đóng vòng chọn hoặc mở menu | Esc |

## Thử giao tranh trong Outpost

- Nhấn **I** khi chạy bản debug offline. Chọn Medium, Hard hoặc Insane ở cột trái. Đổi trong lúc chơi sẽ có hiệu lực trong trận hiện tại. Đổi **Bot Difficulty** ở node gốc của scene để đặt mặc định offline. Multiplayer dùng Hard. Các hệ số ngắm, né, phản ứng nằm ở đầu game/playtest/demo_bot.gd. Tốc chạy và sát thương của vũ khí giữ nguyên giữa các mức.
- Bot phải ở trong khung của đối thủ và ngược lại, có đường bắn và đủ tầm. Khói chỉ vẽ che một phần cảnh và thu hẹp camera. Khi lộ từ nửa thân, bot có thể ngắm trực tiếp. Bắn khi bị che hoặc tàng hình khiến bot và Gorilla bắn trả vào điểm khai hỏa, đánh giá lại sau 0,4–0,6 giây. Chạy im lặng không cập nhật điểm đó.
- Bắn trong khói để lại dấu cố định 3 giây trên minimap và bản đồ M của đối phương. Khi tàng hình, đối phương chỉ còn thấy đạn và dấu cờ nếu đang mang cờ. Bấm chuột trái hoặc phải tại ô trống để thử thông báo nổi.
- Trong game/weapons/shared/, **Fuse** mặc định 3 giây, **Full Power Time** 1,5 giây. Khi thanh ngòi tới nửa là lực đã đầy. **Throw Range**, **Throw Speed**, **Flight Time** và **Friction** cùng quyết định tầm thực tế. Lựu đạn nảy khi gặp tường và có thể nổ giữa đường nếu giữ lâu.
- Trong heal_card_t1.tres và heal_card_t2.tres, **Cast Time** là thời gian niệm, **Healing** là tổng HP và **Healing Seconds** là thời gian hồi. Sau 0,25 giây niệm, hồi 50 hoặc 85 HP trong 3 giây. Đổi ô sau khi niệm xong vẫn hồi. Thẻ mạnh hơn thay phần còn lại. Thẻ bằng hoặc yếu hơn được giữ lại. Thanh mới nhất ở trên.
- Nhắm thẻ nổ vào giữa tường. Địch ở hai phía đều có thể trúng phần diện tích còn lại. Với thẻ băng, cuộn chuột để cắt chéo qua tường. Phần lộ ra cản cả người và đạn. Khi không còn diện tích hoặc không có chỗ đẩy người, thẻ được giữ lại.
- Chỉ súng và dao trúng người thật sự mất HP mới bắn tóe 3–15 hạt máu. Game đọc mức damage thấp nhất và cao nhất trong outpost_catalog.tres khi tạo trận. Đổi catalog rồi chạy lại để cập nhật.

## Căn vũ khí vào tay

1. Mở `game/player/poses/pose_preview.tscn`. Chọn root rồi kéo `hero.tres` hoặc `terrorist.tres` vào **Character**. Kéo resource súng vào **Weapon**. **F6** chạy cảnh này.
2. Đặt **Gun Type** trong resource súng. Cả hai nhân vật lấy đúng mẫu của loại đã chọn. Dấu xanh lá là tay nắm, xanh dương là tay đỡ và cam là đầu nòng.
3. Chọn tỷ lệ bằng **Held Texture Scale**. Ví dụ ảnh rifle cao 80 pixel với scale `0.275` chiếm 22 pixel trong hệ tọa độ pose. **Grip In Texture** là vị trí nắm tính từ góc trên trái file PNG. Đổi scale xung quanh điểm nắm sẽ giữ cổ tay tại chỗ.
4. Chỉnh **Grip Offset** nếu riêng khẩu đó cần dịch nhẹ. Chỉnh **Muzzle In Texture** đến chính giữa đầu nòng. Ảnh súng nhìn xuống khi ở góc 0. Khi nhân vật xoay, sprite và marker đầu nòng xoay cùng nhau.
5. **Projectile Scale** và **Impact Scale** chỉnh riêng art của đạn và hiệu ứng. Muốn sửa dáng chung của một phe, sửa phần tử tương ứng trong **Gun Poses** của bộ pose. Lớp **Front Hand** được vẽ phía trước vũ khí.

## Đặt loot và chỉnh món

- Mở `game/playtest/outpost_minimal_playtest.tscn`. Nhấp phải **LootSpawns → Open in Editor** để mở scene loot. Kéo `game/weapons/pickups/item_drop_location.tscn` vào cây, dùng công cụ **Move** đặt tâm marker trên ô đất trống, rồi kéo resource món vào **Item Definition**. Bật **Show Preview** để thấy icon và màu trong editor.
- **Drop Rank** điều khiển nền và viền của món. **Tier** của súng và **Rarity Stars** của thẻ điều khiển dữ liệu riêng. Mỗi marker có hai mốc cooldown trong Inspector. Chọn cùng hai giá trị nếu muốn điểm đó luôn sinh lại sau đúng từng ấy giây.
- Nhặt đồ bằng F từ bất kỳ ô nào. Súng ưu tiên ô 1 rồi ô 2 còn trống. Khi cả hai ô súng đầy, chọn ô 1 hoặc 2 để đổi khẩu ở ô đó. Dao vào ô 3 và thay dao cũ nếu đã có. Thẻ và grenade tự vào hộp tương ứng, stack còn chỗ được xếp trước ô trống. Món đầu tiên trong hộp trở thành lựa chọn mặc định. Ô đang trang bị giữ nguyên sau khi nhặt.
- Nhân đôi một resource bằng **Save As**, sửa thông số và gán vào điểm loot. Súng chỉnh damage, nhịp bắn, đạn, spread và art. Dao chỉnh tầm, bề rộng và thời điểm đâm. Frag chỉnh fuse, số mảnh, tầm bay và trail. Smoke chỉnh bán kính và thời lượng. Chọn **Player → PreviewCamera** để chỉnh mức zoom và tốc độ vào, ra khói.
- Với `explosion_card_t1.tres`, bật ô 4 rồi bấm một điểm trong tầm. Vòng báo dựa trên **Radius × Hitbox Scale**. **Effect Scale** chỉ phóng hình nổ. Bộ `SpriteFrames` dùng animation một lần tên `explode`.
- Demo dùng sprite frag, smoke và thẻ viền hổ phách. Muốn đổi mẫu trong `assets/Gen assets/CTF Demo Equipment`, chép file đã chọn vào `Chosen assets`, gán **Inventory Icon**, **Held Texture** và **Thrown Texture**, rồi đưa **Art Tint** về trắng. Với thẻ, gán **Inventory Icon** của resource Thẻ Nổ.

## Các phần phối hợp ra sao

`DemoMatch` quản lý vòng đời trận, cờ, điểm, phase và hồi sinh. `DemoPawn` chạy cùng hành động cho người và bot. Resource định nghĩa thông số, còn pawn và món trên đất giữ đạn và số lượng đang chơi. Khi đổi súng, chính instance cũ chuyển từ tay xuống đất. `DemoCombat` nhận hành động trúng đích và áp dụng luật damage chung. HUD đọc trạng thái của trận để vẽ điểm, minimap, tiến độ nộp cờ và loadout.

## Xuất Web local

[Xem cách mở bản Play, xuất lại và đưa hai máy vào cùng trận](web-playtest.md). Ở thư mục project, chạy `node tools/serve_web.mjs` nếu chưa bật máy chủ xem thử, rồi mở [trang Play](http://127.0.0.1:8096/).

Dùng **Godot 4.7.2 Standard**, cài Web export templates cùng phiên bản và chọn preset **Web Demo**. Xuất ra một thư mục riêng thành `index.html`, rồi chạy qua máy chủ HTTP local của Godot hoặc một static server. Bản demo để **Thread Support** tắt và dùng Compatibility. Trình duyệt cần WebGL 2.0. Bản đang triển khai dùng cùng luật trận local với desktop.
