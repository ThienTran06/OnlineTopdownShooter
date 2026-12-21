# Hướng dẫn chỉnh TopdownFlag trong Godot

Các tên in đậm là tên trường để tìm trong Inspector. **F5** chạy bản demo chính. **F6** chạy scene đang mở. Lưu scene bằng **Ctrl+S** và lưu resource bằng nút đĩa trong Inspector, sau đó chạy lại để thử từ trạng thái mới. Các chỉnh sửa trong cây **Remote** chỉ phục vụ lần đang chạy. Muốn lưu lâu dài, chỉnh trong scene hoặc resource gốc. [Inspector của Godot](https://docs.godotengine.org/en/stable/tutorials/editor/inspector_dock.html)

| Muốn chỉnh | Mở |
|---|---|
| Một khẩu súng | File `.tres` trong `game/weapons/pistols`, `rifles` hoặc `snipers` |
| Xem vũ khí có khớp tay hai phe | [pose_preview.tscn](../game/player/poses/pose_preview.tscn) |
| Dáng tay chung theo loại súng | [hero.tres](../game/player/poses/hero.tres) hoặc [terrorist.tres](../game/player/poses/terrorist.tres) |
| Món xuất hiện trên map và vị trí nhặt | [demo_loot.tscn](../game/playtest/demo_loot.tscn) |
| Player, bot, camera, cấu hình trận | [outpost_minimal_playtest.tscn](../game/playtest/outpost_minimal_playtest.tscn) |
| Map, vật cản, cổng, vị trí cờ | [outpost_v4_minimal.tscn](../game/arena/outpost_v4_minimal.tscn) |
| Giao diện | [match_hud.tscn](../game/ui/match_hud.tscn), [demo_hud.tscn](../game/ui/demo_hud.tscn) và [outpost_theme.tres](../game/ui/outpost_theme.tres) |

Một file `.tres` có thể được nhiều điểm loot và súng hồi sinh dùng chung. Chỉnh file gốc để mọi chỗ dùng nó nhận giá trị mới. Muốn làm biến thể, lưu resource với tên khác bằng **Save As…**, mở file mới từ FileSystem để sửa và gán file đó vào đúng ô cần thử. [Resources trong Godot](https://docs.godotengine.org/en/stable/tutorials/scripting/resources.html)

## 1. Căn súng vào tay

Mục tiêu là đặt **pixel tay cầm trong ảnh súng** đúng vào **điểm nắm của pose**. Khi phóng hoặc thu hình, điểm nắm vẫn là mốc. Đầu nòng được tính từ cùng ảnh để đạn và chớp nòng xuất hiện đúng chỗ.

1. Mở `game/player/poses/pose_preview.tscn`, chọn root **PosePreview**. Kéo `hero.tres` hoặc `terrorist.tres` vào **Character**, rồi kéo file súng vào **Weapon**.
2. Mở resource **Weapon** trong Inspector. Chọn **Gun Type** đúng loại. Trong 2D, dấu **xanh lá** là điểm nắm, **xanh dương nhạt** là tay đỡ, **cam** là điểm sinh đạn. Dùng F6 nếu muốn xem riêng scene này.
3. Chỉnh lần lượt các mục dưới đây. Thử cả hai nhân vật trước khi F5 để xem súng khi xoay và bắn. Nếu vừa sửa sâu trong một **HoldPose** mà hình chưa cập nhật, gán lại **Character** hoặc mở lại preview. [pose_preview.gd](../game/player/poses/pose_preview.gd)

| Thứ tự | Trường | Cách chỉnh |
|---|---|---|
| 1 | **Gun Type** | Chọn dáng tay theo loại. Rifle, Sniper và SMG có pose riêng. |
| 2 | **Art → Held Texture** | Ảnh súng trên tay, nền trong suốt. Nhìn thẳng từ trên, đầu nòng hướng **xuống dưới** trong ảnh gốc. |
| 3 | **Held Texture Scale** | Tăng hoặc giảm kích cỡ riêng của ảnh súng, trong hệ tọa độ pose. |
| 4 | **Grip In Texture** | Tọa độ pixel của chỗ tay nắm súng trong PNG. Đọc X/Y từ góc trên trái, tính cả lề trong suốt. +X sang phải, +Y xuống dưới. |
| 5 | **Grip Offset** | Dịch nguyên khẩu súng quanh điểm nắm của pose. Ví dụ `(1, -1)` dịch sang phải 1 và lên 1 đơn vị pose ở hướng gốc. |
| 6 | **Muzzle In Texture** | Tọa độ giữa miệng nòng trong PNG. Dùng dấu cam để kiểm tra. |

```text
Góc trên trái ảnh súng = Grip + Grip Offset − Grip In Texture × Held Texture Scale
Điểm sinh đạn = Grip + Grip Offset + (Muzzle In Texture − Grip In Texture) × Held Texture Scale
```

Tăng X của **Grip In Texture** kéo ảnh sang trái để pixel nắm mới nằm đúng tay. Tăng X của **Grip Offset** dịch cả ảnh sang phải. Nếu vị trí và kích cỡ đã ổn nhưng đạn ra từ thân súng, chỉnh **Muzzle In Texture**. [gun_definition.gd](../game/weapons/shared/gun_definition.gd) · [gun.gd](../game/weapons/shared/gun.gd)

**Ví dụ Rifle Navy Copper.** File dùng ảnh 40 × 80, **Gun Type = Rifle**, scale `0.275`, grip `(14, 40)`, muzzle `(20.5, 80)`. Chiều cao khung trong pose là `80 × 0.275 = 22`. Nếu muốn khung cao 24, thử `24 ÷ 80 = 0.30`. Khi ảnh có nhiều lề trong suốt, dùng chiều cao của phần pixel thấy được để ước lượng rồi kiểm tra bằng preview. [Rifle Navy Copper](../game/weapons/rifles/rifle_t1_navy_copper.tres)

Hai pistol, hai rifle và tám sniper đã có pose và điểm nòng riêng theo PNG. Khi import súng mới, áp dụng quy trình trên để khớp bộ pose sẵn của cả hai phe. Sau đó dùng **Grip Offset** hoặc **Held Texture Scale** nếu cần tinh chỉnh theo ý bạn. [Ice Blue](../game/weapons/rifles/rifle_t1_ice_blue.tres) · [Sniper Vàng cát](../game/weapons/snipers/sniper_01_sand_gold.tres) · [Pistol năng lượng](../game/weapons/pistols/pistol_energy.tres)

### Đổi dáng tay chung của một nhân vật

Mở profile Hero hoặc Terrorist → **Gun Poses**. Chọn đúng chỉ số trong mảng.

| Index | Gun Type | Grip hiện tại của hai profile |
|---|---|---|
| 0 | Pistol | `(-1, 9)` |
| 1 | Rifle | `(-3, 8)` |
| 2 | Sniper | `(-3, 7)` |
| 3 | SMG | `(-3, 6)` |
| 4 | Shotgun | `(-3, 7)` |
| 5 | Grenade Launcher | `(-6, 6)` |
| 6 | Flamethrower | `(-4, 6)` |

- **Body** là ảnh thân và tay. **Front Hand** là lớp tay vẽ đè lên súng. Khi đổi art, làm hai PNG cùng canvas 64 × 64, cùng tâm và hướng xuống. Kéo ảnh mới vào đúng ô texture.
- **Grip** là điểm nắm tính từ tâm của pose. Chỉnh nó sẽ dịch mọi khẩu của loại đó trên nhân vật đang sửa. **Support Hand** chỉ dời dấu tham chiếu trên preview. Muốn tay đỡ dịch theo, sửa pixel trong **Body** hoặc **Front Hand**.
- **Empty** là dáng tay không và pose dự phòng nếu phần tử **Gun Poses** bị trống. Hiện **Empty** dùng chung pose Pistol trong từng profile. Tạo **HoldPose** riêng nếu muốn hai dáng độc lập. **Knife** là profile dành cho dao.
- Nếu một khẩu lệch ở cả hai phe, ưu tiên chỉnh resource khẩu đó. Nếu cả nhóm súng đúng ở phe này nhưng lệch ở phe kia, chỉnh pose của phe bị lệch. [character_poses.gd](../game/player/poses/character_poses.gd) · [hold_pose.gd](../game/player/poses/hold_pose.gd)

### Chọn đúng loại scale

| Muốn phóng phần nào | Trường chỉnh |
|---|---|
| Súng trên tay | **Held Texture Scale** |
| Đạn đang bay | **Projectile Scale**. Ảnh đạn gốc hướng **sang phải**. |
| Hình động va chạm, hạt nhỏ, chớp nòng | **Impact Scale**, **Impact Pixel Scale**, **Muzzle Flash Scale** tương ứng |
| Thân, tay và trang bị cùng lớn lên | **Visual → Transform → Scale** trong pawn. Hiện `(1.5, 1.5)`. |
| Cả pawn và collider | **Player → Transform → Scale** trong scene trận. Hiện `(4, 4)`. |
| Nhìn game gần hơn hoặc xa hơn | **Player → PreviewCamera → Zoom Multiplier**. Hiện `0.4`. Tăng để nhìn gần hơn. |

Ảnh súng thừa hưởng scale của **Visual** và pawn. Đạn bay sinh ở world và áp tỷ lệ riêng. Va chạm đạn kiểm tra đường tia đi được trong từng tick, nên **Projectile Scale** chỉ đổi kích cỡ ảnh. Camera tính zoom lúc khởi chạy theo viewport, **Reference View Size** và **Zoom Multiplier**. Nếu pixel mờ, kiểm tra **Texture → Filter → Nearest** của node hiển thị rồi thử nhìn ở mức zoom thực tế. [demo_pawn.tscn](../game/player/demo_pawn.tscn) · [projectile.gd](../game/weapons/projectiles/projectile.gd) · [playtest_camera.gd](../game/playtest/playtest_camera.gd) · [Bộ lọc texture của Godot](https://docs.godotengine.org/en/stable/classes/class_canvasitem.html#enum-canvasitem-texturefilter)

## 2. Thông số của súng

| Trường | Tác dụng |
|---|---|
| **Damage** | Sát thương mỗi viên trước khi áp luật đội, bất tử và giảm sát thương. Pistol Tím Helix có thể gây hai lần nếu cả hai viên trúng. |
| **Shot Interval**, **Automatic** | Khoảng chờ sau phát cuối của một loạt và bật giữ chuột để tự bắt đầu loạt tiếp theo. Với súng bắn từng viên, `0.10 s` cho khoảng 10 phát/s trước khi tính reload. |
| **Burst Count**, **Burst Spacing** | Số viên mỗi lần nhấn cò và khoảng cách thời gian giữa các viên trong loạt. Một viên bắn ra dùng một viên trong băng. Khi băng còn ít đạn, súng bắn hết số còn lại rồi bắt đầu **Shot Interval**. |
| **Charge Shot** | Pistol Tím Charge dùng resource con này để chỉnh **Charge Duration**, vòng tích nhỏ (**Preview Diameter**), kích cỡ (**Orb Diameter**), tốc độ và tuổi thọ quả cầu (**Orb Speed**, **Orb Lifetime**). **Spark Count** chỉnh số tia pixel hút vào quả cầu trong lúc tích. **Orb Hit Damage** chỉnh đòn trúng trực tiếp. **Shard Count**, **Max Shard Hits Per Target** chỉnh loạt đạn tỏa. Sát thương từng viên tỏa lấy từ **Damage** ở resource súng. |
| **Magazine Size**, **Starting Reserve** | Số viên trong băng đầy và số viên dự phòng khi tạo một khẩu mới. Súng đã dùng giữ số đạn khi bị thả hoặc nhặt lại. |
| **Reload Duration** | Thời gian nạp. Chỉ chuyển số viên còn thiếu từ dự phòng. Chuyển sang ô khác sẽ hủy lần nạp đang chạy. |
| **Projectile Speed**, **Projectile Range** | Tốc độ bay theo px world/s và tầm tối đa theo px world, tính từ đầu nòng. |
| **Beam** | Pistol Tia Hổ Phách dùng tia hitscan chạm mục tiêu đầu tiên trong **Projectile Range** ngay lúc bắn. **Width**, **Duration** và các màu trong **Beam** chỉnh ngoại hình của tia. Bộ frame va chạm nằm ở **Impact Frames**. |
| **Beam → SustainedBeamDefinition** | Hai pistol cyan dùng **Charge Duration** để đặt thời gian sạc, **Extension Speed** cho tốc độ tia vươn, **Damage Per Second** và **Damage Tick** cho sát thương theo thời gian, **Ammo Per Second** cho tốc độ rút đạn, **Aim Delay** và **Turn Speed** cho độ trễ và tốc độ xoay. **Width** chỉnh độ dày tia, **Ribbon Enabled** bật dải xoắn quanh tia. |
| **Charge Move Speed Percent**, **Held Fire Move Speed Percent** | Phần trăm tốc độ di chuyển giữ lại khi sạc và khi đang giữ bắn với **Automatic** bật. Ví dụ `65` giữ 65% tốc độ, `100` giữ nguyên tốc độ. Súng sạc áp thông số sạc kể cả khi **Automatic** tắt. |
| **Projectile Pattern** | **Straight** bắn một viên thẳng. **Double Helix** bắn hai viên đối xứng, tiêu thụ một viên trong băng mỗi phát. **Helix Amplitude** là độ lệch tối đa của mỗi nhánh. **Helix Wavelength** là quãng đường của một chu kỳ, hai viên cắt nhau sau mỗi nửa chu kỳ. |
| **Spread Per Shot** | Góc tản tăng sau mỗi phát. Sau khi độ tản hồi về 0, phát đầu bay thẳng. |
| **Max Spread** | Góc lệch tối đa mỗi bên. `8.5°` cho phép từ `−8.5°` đến `+8.5°` khi tích đủ. |
| **Spread Recovery** | Góc tản hồi mỗi giây. `6°` với `30°/s` cần khoảng 0,20 s để hồi hết. |
| **Projectile Texture**, **Projectile Scale** | Ảnh đạn và kích thước ảnh. |
| **Impact Frames**, **Impact Scale**, **Impact On Actors** | Bộ ảnh động và tỷ lệ hiệu ứng va chạm. Bật **Impact On Actors** để phát cả khi trúng nhân vật. Nếu tạo bộ mới, dùng animation một lần tên `impact`. |
| **Tracer Trail** | **Trail Enabled**, **Trail Color**, **Trail Length**, **Trail Width**, **Trail Linger Duration**. Trường cuối là thời gian vệt mờ đi sau khi đạn kết thúc. Pistol Tím Charge dùng cùng nhóm này cho quả cầu sau khi phóng và tám viên đạn tỏa. |
| **Muzzle Flash** | **Muzzle Flash Enabled**, **Muzzle Flash Color**, **Muzzle Flash Scale**, **Muzzle Flash Duration**. |
| **Impact Pixels** | **Impact Pixel Count**, **Impact Pixel Scale**. Đặt count 0 để tắt hạt của khẩu đó. |

Nếu súng bắn đều, độ tản hồi khoảng **Spread Recovery × Shot Interval** giữa hai phát. Khi lượng tăng nhỏ hơn lượng hồi, giữ nút bắn vẫn khó thấy đạn tản dần. Test bằng cách ngắm cùng một điểm trên tường, bắn phát đầu rồi bắn liên tục. Hiện các trường Spread điều khiển **hướng đạn**. Hiệu ứng thân súng giật lùi hoặc camera rung cần thêm riêng. [GunDefinition](../game/weapons/shared/gun_definition.gd) · [Gun](../game/weapons/shared/gun.gd)

`gun.tscn` là khuôn mẫu pawn dùng khi tạo súng. **Definition** trong scene để xem mẫu. **Projectile Scene**, **Impact Scene**, **Flesh Impact Scene** và **Surface Pixel Scene** là các scene chung. **Shot Collision Mask** hiện dùng **World + Actors**. Script đặt lại **HeldArt** và **Muzzle** từ resource, còn **ShotTimer** và **ReloadTimer** nhận thời gian do resource quy định. [gun.tscn](../game/weapons/shared/gun.tscn)

## 3. Rarity, rank và loot

| Trường | Giá trị | Tác dụng |
|---|---|---|
| **Tier** trong súng | 1–5 | Cấp thiết kế của khẩu. Chỉnh damage và các chỉ số chiến đấu riêng. |
| **Rarity Stars** trong thẻ | 1–5 | Số sao lưu trong dữ liệu. Muốn sao hiện trên hình lá bài hiện tại, đổi **Inventory Icon** sang art có số sao đó. |
| **Drop Rank** trong mọi item | 1–5 | Đổi nền và viền vòng loot. Rank 1 xanh lá nhạt `#a8e2a5`, rank 2 xanh dương nhạt `#86cbfa`, rank 3 tím `#c6a0f6`, rank 4 vàng `#f8d66a`, rank 5 đỏ `#ff8585`. |

Ví dụ Sniper Vàng cát có **Tier 2**. Muốn vòng loot tím thì đặt **Drop Rank = 3**. Các điểm dùng file đó sẽ có màu tím. Món xuất hiện tại marker do **Item Definition** của marker quyết định. Resource thiếu **Drop Rank** dùng mặc định 1. [item_definition.gd](../game/weapons/shared/item_definition.gd) · [item_drop.gd](../game/weapons/pickups/item_drop.gd)

1. Mở scene trận rồi nhấp phải **LootSpawns → Open in Editor**, hoặc mở thẳng `demo_loot.tscn`. Chọn marker có sẵn để đổi món, hoặc **Ctrl+D** để tạo điểm mới. Bạn cũng có thể kéo `item_drop_location.tscn` vào dưới root **LootSpawns**.
2. Kéo file `.tres` vào **Item Definition**. Đổi **Transform → Position** của marker. Muốn thấy nền map khi dời một marker đã có, mở scene trận, nhấp phải instance **LootSpawns → Editable Children** rồi chỉnh node con. Lưu scene trận nếu muốn giữ override ở đó. Khi chỉnh vị trí trong scene loot gốc, hãy kiểm tra và gỡ override của vị trí đó nếu có.
3. Đặt điểm ở nền trống, bật **Show Preview** để xem icon và màu. F5, đợi trận bắt đầu rồi tới gần, bấm **F**. Tầm nhặt là **145 px world** và cần đường thẳng tới item. Ví dụ đối xứng trên map rộng 17370 px là hai điểm Ice Blue ở `(1900, 460)` và `(15470, 460)`. [demo_loot.tscn](../game/playtest/demo_loot.tscn) · [item_drop_location.tscn](../game/weapons/pickups/item_drop_location.tscn)

| Trường của điểm loot | Chỉnh gì |
|---|---|
| **Item Definition** | Resource súng, dao, grenade hoặc thẻ. Để trống thì marker bỏ qua spawn. |
| **Cooldown Min**, **Cooldown Max** | Chờ ngẫu nhiên sau khi món đã được lấy hết. Mặc định 10–25 giây. Đặt bằng nhau để test sau đúng một khoảng thời gian. |
| **Show Preview** | Hiện icon và vòng màu trong editor. |
| **Show Impact** | Tắt sẽ bỏ **Impact Scene** và **Flesh Impact Scene** của khẩu mới lấy từ điểm đó. Hạt bề mặt còn được điều khiển riêng. |

Món tự nhiên sinh lúc trận bắt đầu, nằm trên đất đến khi được lấy rồi hồi lại đúng món đã gán. Phase giữa map hiện cập nhật trạng thái trận, bảng roll loot theo phase chưa chạy trong demo. Đồ do người chơi đổi, thả hoặc chết rơi tồn tại **180 giây** riêng. [item_drop_location.gd](../game/weapons/pickups/item_drop_location.gd) · [demo_match.gd](../game/playtest/demo_match.gd)

**Display Name** là tên món và **Inventory Icon** là art dùng ở UI và vòng loot. **Max Stack** áp dụng với thẻ và grenade, mặc định 3, chỉnh từ 1–20. Nếu stack đủ, món tiếp theo chiếm một ô trống. Hai file resource riêng dù trùng tên vẫn được xếp thành hai loại. [consumable_box.gd](../game/player/consumable_box.gd)

- **F** ưu tiên nộp cờ hợp lệ, rồi tương tác cờ, rồi nhặt loot. Súng vào ô 1 hoặc 2 còn trống, bất kể ô đang cầm. Khi đầy hai ô, chọn **1** hoặc **2** rồi bấm **F** để đổi đúng khẩu đó.
- Dao vào ô **3**, dao cũ rơi nếu đã có. Thẻ vào **4**, grenade vào **5**. Hệ thống tìm stack cùng loại còn chỗ trước. Món đầu tiên trong hộp tự trở thành lựa chọn mặc định.
- Ở ô 4 hoặc 5, chuột phải mở/đóng wheel. Chuột trái chọn, kéo ra ngoài thả cả stack, **Shift + kéo** thả một món. Đổi ô hoặc **Esc** để đóng. [demo_pawn.gd](../game/player/demo_pawn.gd) · [demo_hud.gd](../game/ui/demo_hud.gd)

## 4. Dao, frag, smoke và thẻ nổ

Các số dưới đây là mặc định của khuôn mẫu. Nếu file `.tres` có ghi giá trị riêng, Inspector của file là giá trị được dùng.

| Dao · [knife_t1.tres](../game/weapons/shared/knife_t1.tres) | Tác dụng |
|---|---|
| **Held Texture**, **Held Scale** | Art và tỷ lệ dao. **Visual / Hand / Item → Transform → Position** trong pawn là vị trí sprite cầm dùng chung cho dao và grenade. |
| **Damage**, **Reach**, **Width** | 30 damage, tầm 150 px trước mặt, rộng tổng 90 px. Có thể trúng nhiều mục tiêu, tường che đòn. |
| **Hit Time**, **Cooldown** | Chạm sau 0,12 s, hồi đòn sau 0,55 s. Chỉnh chuyển động tay trong **MeleeAnimation → stab**. Code điều chỉnh tốc độ phát theo **Hit Time** để khớp lúc đâm. |

| Grenade · [Frag](../game/weapons/shared/frag_t1.tres) · [Smoke](../game/weapons/shared/smoke_t1.tres) | Tác dụng |
|---|---|
| **Kind** | Chọn Frag để sinh mảnh hoặc Smoke để sinh khói. |
| **Held Texture**, **Held Scale**, **Thrown Texture**, **Art Tint** | Hình và scale khi cầm, hình lúc ném, màu nhuộm. Ảnh bay dùng **Inventory Icon** nếu bỏ trống **Thrown Texture**. Cạnh dài lúc bay được chuẩn hóa bằng 38 px trong `thrown_grenade.gd`. |
| **Throw Range**, **Throw Speed**, **Fuse** | 700 px, 1050 px/s, 4 s tính từ lúc giữ. Thả để ném. Hết giờ khi cầm sẽ kích hoạt ngay tại người và trừ một quả. Đổi ô hoặc chuột phải để hủy trước khi kích hoạt. |
| **Full Power Time**, **Minimum Power**, **Pullback** | Đủ lực sau 1,5 s. Bấm nhanh vẫn có 15% lực. Độ kéo lùi 25 px cục bộ. |
| **Flight Time**, **Friction**, **Bounce**, **Stop Speed** | Bay tối đa 0,46 s, giảm tốc trên đất 2550 px/s², giữ 55% vận tốc sau khi bật tường, dừng dưới 28 px/s. Quả ném đi xuyên người. |
| **Frag → Shard Count**, **Shard Damage**, **Max Hits Per Target** | Mặc định 12 mảnh, 12 damage/mảnh, tối đa 2 lần trúng một mục tiêu từ một quả. Mảnh có thể làm người ném bị thương. |
| **Frag → Shard Range**, **Shard Speed**, **Trail Length**, **Trail Color** | 320 px, 1300 px/s, vệt dài 125 px, màu hổ phách. **Trail Width** 7 px, **Trail Linger** 0,14 s và **Burst Scale** 1. Hiệu ứng tại tâm báo vụ nổ, các mảnh gây sát thương. |
| **Smoke → Duration**, **Radius**, **Inner Vision** | 6 s, bán kính 240 px, nhìn gần trong khói 100 px. Khói che tầm nhìn của người và bot. Đạn bay xuyên được, marker cờ vẫn hiển thị. |

| Thẻ · [explosion_card_t1.tres](../game/weapons/shared/explosion_card_t1.tres) | Tác dụng |
|---|---|
| **Cast Range**, **Cast Time**, **Cooldown** | Đặt trong 650 px, niệm 0,35 s, hồi 0,65 s. Chọn điểm trong tầm có đường nhìn. Chết hoặc đổi ô trước khi niệm xong thì giữ lá bài. |
| **Damage** | 30 damage mặc định. Tường có thể che sát thương từ tâm nổ. |
| **Radius**, **Hitbox Scale** | Tích hai trường là bán kính tác động và vòng báo. Ví dụ `180 × 1.25 = 225 px`. |
| **Effect Scale**, **Effect Frames**, **Effect Fps** | Cỡ hình nổ, bộ frame, tốc độ phát. Animation cần tên `explode` và tắt Loop. |

Để thử một món mới, lưu bản sao `.tres` cùng loại, đổi tên, icon và chỉ số, rồi gán vào một điểm loot gần nơi xuất phát. Dùng PNG đã chọn trong `assets/Chosen assets from raw assets and gen assets`. **Gun Type** chọn pose. Chọn Shotgun vẫn dùng pipeline đạn đơn hiện tại, nên bắn nhiều pellet cần thêm logic. Tương tự, bản sao của thẻ nổ vẫn dùng cơ chế AOE có sẵn. [melee_definition.gd](../game/weapons/shared/melee_definition.gd) · [grenade_definition.gd](../game/weapons/shared/grenade_definition.gd) · [spell_card_definition.gd](../game/weapons/shared/spell_card_definition.gd) · [demo_combat.gd](../game/weapons/effects/demo_combat.gd)

## 5. Player, bot, camera và luật trận

| Chọn trong scene trận | Chỉnh |
|---|---|
| **Player** | **Move Speed** hiện **550** px world/s, **Max Health** hiện **500** cho demo. **Poses** chọn bộ art, **Team Id** chọn phe. HUD và hồi sinh đọc cùng **Max Health**. |
| **RedBot**, **RedBot2** đến **RedBot5** | Dùng các trường như Player. Hiện năm bot đỏ có mặc định 360 px/s và 100 HP. Chỉnh trên từng instance để đặt chỉ số riêng. |
| **Player / PreviewCamera** | **Zoom Multiplier**, **Reference View Size**, **Limit → Left/Top/Right/Bottom**. Dùng Limit để giữ khung hình trong biên map. **Smoke Zoom** 1,25 đưa camera lại gần. **Smoke Enter Time** 0,16 s và **Smoke Exit Time** 0,36 s điều khiển tốc độ đổi góc nhìn. |
| **OutpostMinimalPlaytest** | **Countdown Seconds** mặc định 10, **Match Seconds** 600, **Respawn Seconds** 10 ở script. Scene hiện ghi đè thành 3, 600, 5. Để thử nhanh có thể dùng 1 s đếm ngược, 90 s trận và 2 s hồi sinh. |
| **OutpostMinimalPlaytest → Respawn Guns** | Các khẩu theo phase dựa trên số lần đội để lọt cờ. Phần tử 0 dùng lúc vào trận, 1–4 cấp theo phase khi hồi sinh. Hiện lần lượt là Pistol thường, Rifle Ice Blue, Sniper Vàng cát, Sniper Xám lam, Sniper Than chì. Thay phần tử 0 để cả hai phe bắt đầu bằng khẩu cần test. |

Trận nhận diện bot từ các node `DemoPawn` là con trực tiếp của root, ngoài **Player**. Muốn đổi số lượng, nhân đôi hoặc xóa node bot trong scene trận. Đặt **Team Id = Red**, **Poses = terrorist.tres**, tên riêng và vị trí đầu ở nền trống. Sau khi chết, cả người và bot dùng marker trong **Objectives → Blue/Red → Spawns**. Trận kiểm tra va chạm và vị trí pawn sống khi chọn điểm. [Scene trận](../game/playtest/outpost_minimal_playtest.tscn) · [demo_match.gd](../game/playtest/demo_match.gd)

### Các giá trị muốn đổi thì vào script

| Tham số | Nơi chỉnh và giá trị hiện tại |
|---|---|
| Điểm thắng, thời gian nộp, tầm nhặt cờ | `demo_match.gd` có `MAX_SCORE = 5`, `CAPTURE_SECONDS = 5.0`, `FLAG_REACH = 188.0`. Nếu đổi điểm thắng, rà thêm giới hạn phase 4 và mảng **Respawn Guns**. |
| Bảo hộ hồi sinh, cooldown thao tác cờ | `demo_match.gd` truyền 5 s khi hồi sinh, 0 s ở lượt spawn đầu. Cooldown nhặt/thả cờ là 2 s. |
| Tốc độ trong base địch, khi mang cờ nhà, giảm damage ở base nhà | `demo_pawn.gd` dùng hệ số 0,85 khi vào base địch và hết bảo hộ, 1,15 khi mang cờ nhà, 0,8 cho sát thương nhận khi ở base nhà. |
| Số ô kho và nhịp ném | `demo_pawn.gd` dùng `ConsumableBox.new(5)` cho thẻ, `ConsumableBox.new(4)` cho grenade, cooldown ném 0,45 s. |
| Tầm lấy và tuổi thọ loot | `item_drop.gd` có `PICKUP_DISTANCE = 145.0`, `PLAYER_DROP_LIFETIME = 180.0`. |
| Phase giữa map | `demo_match.gd → _update_center_phase()` cập nhật theo điểm hoặc sau 120, 300, 480 s. Boss, tank và loot ngẫu nhiên theo phase chưa được nối vào trận demo. |
| Độ nhạy của bot | `demo_bot.gd` dùng phản ứng 0,28 s khi thấy mục tiêu, tầm phát hiện tối đa 1600 px và phụ thuộc tầm súng. `demo_match.gd → _tick_bot()` gửi lệnh bắn theo nhịp 0,19 s. `demo_navigation.gd` xây mạng AStar2D từ lưới 216 px và collider. |

Nguồn để chỉnh. [demo_pawn.gd](../game/player/demo_pawn.gd) · [demo_match.gd](../game/playtest/demo_match.gd) · [demo_bot.gd](../game/playtest/demo_bot.gd) · [demo_navigation.gd](../game/playtest/demo_navigation.gd)

## 6. Map, đồ trang trí và collider

Mở **outpost_v4_minimal.tscn** khi muốn sửa layout gốc. **MinimalVisuals** vẽ nền và nhiều hình từ hình học trong scene. Tường có thể được vẽ từ collider dù không có node Sprite2D riêng.

| Node hoặc nhóm Inspector | Chỉnh gì |
|---|---|
| **MinimalVisuals → Palette - Grass & Grid** | **Map Size** hiện 17370 × 7335. **Grass Color**, **Clearing Color**, **Clearing Rim Color**, **Grid Cell Size**, **Major Grid Step**, **Grid Minor/Major/Tick Color**, **Show Tactical Markings**, **Tactical Line Color**. |
| **Palette - Water & Boss Arena** | **Bank Outline/Stone Color**, **Water Shallow/Deep/Ripple Color**, **Boss Step/Sand/Core/Sigil/Outline Color**. |
| **Palette - Bases & Bridges** | **Base Floor/Grid Color**, **Bridge Deck/Joint Color**, **Blue Team Color**, **Red Team Color** của art map. HUD và hình lá cờ có màu riêng. |
| **Palette - Walls & Covers (1-Face)** | **Wall Fill/Trim/Gate Trim/Outline Color**, **Crate Fill/Inner/Outline Color**, **Boss Cover Fill/Trim Color**, **Contact Shadow Color**. |
| **MinimalVisuals → Editor Preview** | Tắt **Show Collision Overlays** để ẩn lớp màu trong editor, bật để sửa shape. Bấm **Refresh Layout Art** nếu vừa dời vật cản mà hình chưa cập nhật. Trong lúc chạy game, dùng **Debug → Visible Collision Shapes**. |
| **Walls**, **CoverCrates**, **Furniture** | Chọn từng `StaticBody2D` trong cây Scene. Dời **Transform → Position**, chỉnh **Collider → Shape** cho kích thước. Art riêng có thể là **Sprite2D** hoặc instance **Placeholder**. Nếu bấm trực tiếp chỉ chọn được nền base, chọn món dưới **Furniture** từ cây. |
| **Bounds**, **River** | Collider mép map và nước sâu. Sửa polygon hoặc collider khi đổi phần nào có thể đi qua. |
| **Objectives → Blue/Red** | **TeamArea → Collider → Shape → Size** cho vùng buff/debuff. **CaptureZone → Collider → Shape → Radius** cho vòng nộp, hiện 288 px. Dời **FlagBase** để dời cờ. **Spawns** chứa điểm hồi sinh, **GateMarkers** hỗ trợ bot đi qua cổng. |
| **Crossings → North/Center/South** | Marker cho ba tuyến băng sông. Khi dời lối đi, kiểm tra lại collider nước, tường chắn, hình vẽ và marker cùng nhau. |

**Thêm một vật trang trí** bằng **Sprite2D** dưới **Decorations**, kéo PNG vào **Texture** rồi dời vị trí. Nếu muốn món đó che người và chặn đạn, nhân đôi một **StaticBody2D** mẫu trong **Furniture** hoặc **CoverCrates**, thay texture, chỉnh collider và giữ lớp **World**. Khi hai node đang dùng chung một **Shape**, dùng **Make Unique** cho shape trước nếu chỉ muốn chỉnh một món. [Map Outpost](../game/arena/outpost_v4_minimal.tscn) · [outpost_minimal_visuals.gd](../game/arena/outpost_minimal_visuals.gd)

**Khi mở rộng map**, đổi **Map Size** và bố cục các collider, vùng mục tiêu, marker, điểm loot, giới hạn camera và minimap. `Map Size` được dùng cho art và khi dựng đường đi của bot. Mở rộng khoảng cách bằng cách dời các nhóm và node sẽ giữ được kích thước từng vật.

## 7. UI, điều khiển, hiệu ứng và Web

| Phần | Chỗ chỉnh |
|---|---|
| Kiểu UI và bố cục | **outpost_theme.tres** cho font, màu, style, spacing dùng chung. **match_hud.tscn** cho **MatchBanner**, **Loadout**, **MinimapPanel**, bảng Tab và overlay. Với con của **Container**, chỉnh sizing/size flags và minimum size để container bố trí. |
| Điểm, đồng hồ, HP, số đạn | `demo_hud.gd` đọc trạng thái thật rồi gửi vào `match_hud.gd`. **InGame → MatchBanner** là cụm điểm. [field_hud.gd](../game/ui/field_hud.gd) vẽ HP, đạn, tên món, giờ, lực ném và Loot 1–5. |
| Bản tin và huy hiệu | [match_events.gd](../game/ui/match_events.gd) nhận sự kiện từ `DemoMatch.match_event`. Màu tên theo đội, chuỗi hạ địch ở các mốc 3, 5, 7. Xem thêm [quy tắc minimap và Web](web-playtest.md). |
| Minimap | **InGame → MinimapPanel → Rows → Minimap** có **Visible World Width** mặc định 4900 px, tăng để xem rộng hơn. **Arena Size** là kích thước nền vẽ trên minimap, chỉnh cùng kích thước map nếu mở rộng. Màu minimap trong `hud_minimap.gd`. |
| Biểu tượng và vòng reload | Các node dùng `hud_icon.gd` có **Icon** và **Ink**. **InGame → Reload → Ring → Accent** đổi màu vòng nạp. |
| Vòng chọn và màn che khói | **demo_hud.tscn** chứa overlay. `item_wheel.gd` xử lý hình dáng và kéo thả, `smoke_screen.gd` xử lý UI che tầm nhìn, `smoke_cloud.gd` vẽ khói world. |
| Phím | **Project → Project Settings → Input Map** cho `move_*`, `equip_*`, `fire`, `interact`, `reload`, `drop_flag`. **Tab**, **Esc**, mở wheel bằng chuột phải và **Shift** khi kéo được đọc từ script UI. Sửa cả label hướng dẫn nếu đổi phím. |
| Âm lượng, fullscreen | Trong game, **Esc → Settings**. Có thanh Master và nút fullscreen. Logic áp dụng trong `match_hud.gd`. |
| Bóng chân, tay đâm dao | **demo_pawn.tscn → FootShadow** có **Enabled**, **Radius**, **Aspect Y**, **Offset**, **Inner/Outer Color**, **Outer Scale**. **MeleeArm** có **Skin**, **Sleeve**. **MeleeAnimation → stab** điều khiển keyframe tay. |
| Nước nông, gợn chân | Script `ShallowWaterZone` có **Speed Multiplier** mặc định 0,80 nếu được gắn vào vùng nước nông. Pawn có **Water Ripple Scene**, **Water Ripple Step Distance**, **Water Ripple Min Interval**. Scene gợn có **Start Radius**, **End Radius**, **Duration**, **Ring Width**, **Inner Ring Ratio**, **Ripple Color**. |
| Hạt va chạm chung | **surface_pixel_burst.tscn** có **Default Pixel Count**, **Min/Max Speed**, **Drag**, **Spread Degrees**, **Duration**, **Pixel Step**. **blood_ooze.tscn** có **Droplet Count** và **Primary/Highlight/Outline Color**. Với súng, code truyền count và scale từ mục **Impact Pixels** của resource. |
| Dummy | **training_dummy.tscn** có **Max Health**, **Reset Delay**, **Hit Surface**. Có thể thử dummy trong **outpost_playtest.tscn** bằng F6. Demo F5 dùng bot đỏ. |
| Kích thước cửa sổ, bản Web | **Project Settings → Display → Window** dùng viewport 1280 × 720, stretch **Canvas Items**, aspect **Expand** trên desktop. Bản Web dùng **Viewport** và **Keep** để giữ tỉ lệ 16:9 khi đổi kích thước. Renderer là **Compatibility**. **Project → Export → Web Demo** đang tắt **Thread Support**, và preset loại asset raw/gen cùng file plan/test. |

Nguồn để chỉnh. [match_hud.tscn](../game/ui/match_hud.tscn) · [hud_minimap.gd](../game/ui/hud_minimap.gd) · [water_ripple.tscn](../game/arena/water_ripple.tscn) · [outpost_playtest.tscn](../game/playtest/outpost_playtest.tscn) · [project.godot](../project.godot) · [export_presets.cfg](../export_presets.cfg)

## 8. Một vòng test sau khi chỉnh

1. Xem pose với cả hai phe. Dấu xanh lá ở chỗ nắm, dấu cam ở miệng nòng. Chạy F5 để nhìn lúc xoay, bắn và nạp đạn.
2. Với loot mới, đứng áp sát thử **F**, kiểm tra icon, màu rank, ô nhận món và thời gian spawn lại. Thử nhặt món thứ tư cùng loại để kiểm tra stack thứ hai.
3. Với layout mới, đi thử hai cổng của mỗi phe, ba lối qua sông và vùng nộp cờ. Nếu đổi HP hoặc timing trận, thử một lần chết và hồi sinh để đối chiếu HUD.

[Phím điều khiển và cách chạy demo](demo_ctf.md)
