class_name ArenaText
extends Node

## UI keys are the original source strings. IDs and gun resource paths stay stable.
const EN := {
	"TRẬN ONLINE": "ONLINE MATCH",
	"Trận vẫn tiếp tục khi bạn rời đi.": "The match continues after you leave.",
	"Đang chờ đối thủ…": "Waiting for opponents…",
	"Tất cả": "All",
	"Súng": "Guns",
	"Thẻ": "Cards",
	"Lựu đạn": "Grenades",
	"Cận chiến": "Melee",
	"    Trận đã tạm dừng    •    Chỉ áp dụng trong trận này": "    Match paused    •    This round only",
	"Tiếp tục    I / Esc": "Resume    I / Esc",
	"01    DỊCH CHUYỂN     /     Bấm vào địa hình để tới đó": "01    TELEPORT     /     Click the terrain to move",
	"Cờ xanh": "Blue flag",
	"Cầu trên": "North bridge",
	"Đảo boss": "Boss island",
	"Cầu dưới": "South bridge",
	"Cờ đỏ": "Red flag",
	"02    TRẬN ĐẤU     /     Thời gian còn lại": "02    MATCH     /     Time remaining",
	"Đặt giờ": "Set time",
	"Bắt đầu ngay": "Start now",
	"Giữa · Tự động": "Center · Auto",
	"Giữa · %db": "Center · %db",
	"Đỏ": "Red",
	"Roll lại": "Reroll",
	"Hồi HP": "Heal",
	"Đầy đạn": "Full ammo",
	"Gọi lại Gorilla": "Respawn Gorilla",
	"Bất tử": "Invulnerable",
	"Đóng băng bot": "Freeze bots",
	"Trả hai cờ": "Return both flags",
	"Xóa hiệu ứng khói": "Clear smoke",
	"03    TRANG BỊ     /     Chọn để dùng ngay": "03    EQUIPMENT     /     Pick an item to equip",
	"Súng · Ô 1": "Gun · Slot 1",
	"Súng · Ô 2": "Gun · Slot 2",
	"Chọn vật phẩm để trang bị. Màu chữ biểu thị Drop Rank.": "Select an item to equip. Color indicates drop rank.",
	"Bấm Bắt đầu ngay để mở các công cụ trong trận.": "Start the round to unlock match tools.",
	"Đã bắt đầu trận. Nhấn I để chơi tiếp.": "Round started. Press I to resume.",
	"Bấm Bắt đầu ngay trước khi chỉnh trận.": "Start the round before editing.",
	"Điểm bị chặn. Chọn vị trí gần bờ hoặc lối đi.": "Blocked. Choose a nearby shore or path.",
	"Đã dịch chuyển đến (%d, %d).": "Moved to (%d, %d).",
	"Đã đổi phase. Bấm Roll lại nếu muốn thay ngay đồ trên bản đồ.": "Phase changed. Reroll to replace ground loot.",
	"Đang dùng Fixed. Chọn Playtest hoặc Strict trên scene để roll đồ.": "Fixed mode. Use Playtest or Strict to reroll drops.",
	"Đã roll lại các điểm tự nhiên. Đồ người chơi và boss vẫn giữ nguyên.": "Map drops rerolled. Player and boss drops preserved.",
	"Còn %s   •   Trung tâm phase %db": "%s remaining   •   Center phase %db",
	"Tường băng chắn điểm xuất hiện. Gorilla sẽ ra khi băng tan.": "Ice blocks the spawn. Gorilla will appear when it melts.",
	"Cần gán Boss Scene trên scene trận đấu.": "Set Boss Scene on the match scene.",
	"Gorilla đã xuất hiện ở đảo trung tâm.": "Gorilla has appeared on the central island.",
	"Gorilla còn %d%% máu.": "Gorilla has %d%% HP left.",
	"Hộp đã đầy. Hãy thả một stack trước.": "Inventory full. Drop a stack first.",
	"Đã trang bị %s   •   Ô %d": "Equipped %s   •   Slot %d",
	"HP đầy.": "Full HP.",
	"Đã nạp đầy băng và đạn dự phòng.": "Magazine and reserve refilled.",
	"Bất tử đã ": "Invulnerability ",
	"bật": "on",
	"tắt": "off",
	"Đóng băng bot đã ": "Bot freeze ",
	"Cả hai cờ đã về bia.": "Both flags returned.",
	"Đã xóa khói.": "Smoke cleared.",
	"Đang kết nối Outpost…": "Connecting to Outpost…",
	"Mất kết nối máy chủ local": "Disconnected from server",
	"Đỏ 01": "Red 01",
	"Đội %s   ·   Đang chờ người chơi còn lại…": "Team %s   ·   Waiting for players…",
	"Chưa vào được phòng local": "Could not join room",
	"Bạn": "You",
	"đỏ": "red",
	"Cần thêm khoảng trống để nhận đồ": "Make room to claim your reward",
	"Kho thưởng chưa đủ vật phẩm": "Not enough reward items",
	"DAO TÂM LINH     /     %s     •     %s     •     %s": "PSYCHIC KNIFE     /     %s     •     %s     •     %s",
	"Trúng bia": "Hit",
	"Đâm hụt": "Miss",
	"Lặp": "Loop",
	"Từng đòn": "Single",
	"Chuột trái / Space   Đâm     •     S   Chậm ¼×     •     H   Trúng / Hụt     •     T   Đổi đội     •     V   Vệt dao     •     L   Lặp": "Left click / Space   Stab     •     S   Slow ¼×     •     H   Hit / Miss     •     T   Team     •     V   Trail     •     L   Loop",
	"LƯỢT TRƯỚC": "PREVIOUS",
	"TỔNG DMG": "TOTAL DMG",
	"Đi lên": "Move up",
	"Sang trái": "Move left",
	"Đi xuống": "Move down",
	"Sang phải": "Move right",
	"Tấn công / dùng đồ": "Attack / use",
	"Nạp đạn / đổi nhanh": "Reload / cycle type",
	"Nhặt / nộp cờ": "Pick up / capture",
	"Thả cờ": "Drop flag",
	"Đổi chỗ hai súng": "Swap gun slots",
	"Vật phẩm trước": "Previous item",
	"Nhận thưởng": "Claim reward",
	"Súng 1": "Gun 1",
	"Súng 2": "Gun 2",
	"Thẻ phép": "Spell cards",
	"Vòng chọn": "Selection wheel",
	"Xoay băng trái": "Rotate ice left",
	"Xoay băng phải": "Rotate ice right",
	"Ẩn HUD": "Hide HUD",
	"Bản đồ lớn": "Full map",
	"Bảng điểm": "Scoreboard",
	"Menu / quay lại": "Menu / back",
	"Chuột trái": "Left click",
	"Chuột phải": "Right click",
	"Chuột giữa": "Middle click",
	"Lăn ↑": "Wheel ↑",
	"Lăn ↓": "Wheel ↓",
	"Lăn ←": "Wheel ←",
	"Lăn →": "Wheel →",
	"Chuột 4": "Mouse 4",
	"Chuột 5": "Mouse 5",
	"Chữ thập cổ điển": "Classic cross",
	"Chữ thập + Chấm": "Cross + dot",
	"Vòng tròn + Chấm": "Circle + dot",
	"Tâm chiến thuật": "Tactical",
	"Chấm gọn": "Dot",
	"Dấu X": "X mark",
	"Xanh lá": "Green",
	"Vàng kim": "Gold",
	"Trắng": "White",
	"Đỏ san hô": "Coral",
	"Hồng neon": "Neon pink",
	"Cam sáng": "Orange",
	"Xanh băng": "Ice blue",
	"CỎ": "GRASS",
	"ĐẢO BOSS": "BOSS ISLAND",
	"%s  Bảng điểm   ·   %s  Menu": "%s  Scoreboard   ·   %s  Menu",
	"%s / %s    Đóng": "%s / %s    Close",
	"Hòa": "Draw",
	"Đội xanh thắng": "Blue wins",
	"Đội đỏ thắng": "Red wins",
	"Đội xanh": "Blue team",
	"Đội đỏ": "Red team",
	"Đang chơi": "Active",
	"Hồi sinh %ds": "Respawn %ds",
	"Chờ trận": "Waiting",
	"Đang giữ cờ": "Carrying flag",
	"BẢO HỘ  %.1f s": "PROTECTED  %.1f s",
	"BĂNG −%d%%  %.1f s": "FROST −%d%%  %.1f s",
	"KHÁNG SÁT THƯƠNG 20%": "DAMAGE RESIST 20%",
	"TỐC CHẠY −15%": "SPEED −15%",
	"F  ·  NHẶT CỜ": "F  ·  TAKE FLAG",
	"%s  ·  CHỌN Ô 1 HOẶC 2 ĐỂ ĐỔI SÚNG": "%s  ·  SELECT SLOT 1 OR 2 TO SWAP",
	"%s  ·  HỘP ĐÃ ĐẦY": "%s  ·  INVENTORY FULL",
	"Thả cờ sau %.1f s": "Drop in %.1f s",
	"G  ·  THẢ CỜ": "G  ·  DROP FLAG",
	"Không có vật phẩm": "No item equipped",
	"BẢO HỘ   %.1f s": "PROTECTED   %.1f s",
	"BĂNG −%d%%   %.1f s": "FROST −%d%%   %.1f s",
	"KHÁNG SÁT THƯƠNG   20%": "DAMAGE RESIST   20%",
	"TỐC CHẠY   −15%": "SPEED   −15%",
	"Hồi phục": "Healing",
	"Tàng hình": "Invisibility",
	"Tốc hành": "Haste",
	"Giữ %s  ·  Nộp cờ %.1f s": "Hold %s  ·  Capture %.1f s",
	"ĐÃ CHỌN": "SELECTED",
	"ĐÓNG": "CLOSE",
	"THẢ ×%d": "DROP ×%d",
	"Nhả chuột": "Release",
	"Kéo ra ngoài": "Drag outside",
	"HẠ GỤC": "KILL",
	"TỔNG": "TOTAL",
	"%s  ·  %d HẠ GỤC": "%s  ·  %d KILLS",
	"LIÊN TIẾP": "STREAK",
	"GHI ĐIỂM  +1": "CAPTURE  +1",
	"Tự hạ": "Self",
	"Đấu trường": "Arena",
	"đã chặn cướp cờ": "stopped the flag carrier",
	"%s · %d LIÊN TIẾP": "%s · %d STREAK",
	"%s · %d HẠ GỤC": "%s · %d KILLS",
	"nhận thưởng": "claimed a reward",
	"ghi điểm %d lần liên tiếp": "scored %d times in a row",
	"ghi điểm cho đội ": "scored for team ",
	"Chuỗi %d lần ghi điểm": "%d captures in a row",
	"Đã nộp cờ thành công": "Flag captured",
	"đã lấy cờ ": "took the flag of team ",
	"đang thu hồi cờ ": "is recovering the flag of team ",
	"đã trả cờ ": "returned the flag of team ",
	" về bia": " to base",
	"làm rơi cờ ": "dropped the flag of team ",
	"ĐÃ LẤY CỜ ": "FLAG TAKEN · ",
	"Đưa cờ về vòng nộp": "Bring it to your capture zone",
	"ĐÃ TRẢ CỜ": "FLAG RETURNED",
	"Cờ nhà đã an toàn": "Your flag is safe",
	"Đội ": "Team ",
	"chỉnh loot": "changed loot",
	"nâng cấp loot": "upgraded loot",
	"%d giây": "%d seconds",
	"%d phút": "%d minutes",
	"THỜI GIAN": "TIME",
	"Còn ": "Remaining ",
	"Đã xuất hiện ở đảo trung tâm": "Spawned on the central island",
	"đã bị hạ gục": "has been defeated",
	"đã hạ gục": "defeated",
	"NGƯỜI CHƠI": "PLAYER",
	"CỜ": "FLAGS",
	"CHUỖI": "STREAK",
	"TRẠNG THÁI": "STATUS",
	"XANH   %d  –  %d   ĐỎ": "BLUE   %d  –  %d   RED",
	"XANH   —  –  —   ĐỎ": "BLUE   —  –  —   RED",
	"Đổi": "Swap",
	"Nhặt": "Pick up",
	"F  ·  %s %s  ·  Ô %d": "F  ·  %s %s  ·  Slot %d",
	"Hãy cướp cờ của đội bạn và mang về căn cứ!!": "Steal the enemy flag and bring it home!",
	"Mang cờ về căn cứ để bảo vệ!!": "Return your flag to its base!",
	"Hãy mang cờ kẻ địch về căn cứ!!": "Bring the enemy flag home!",
	"Tại bia": "At base",
	"Đã rơi": "Dropped",
	"Bạn giữ": "You hold",
	"Thu hồi": "Returning",
	"Bị cướp": "Stolen",
	"Chưa có mục tiêu": "No objective",
	"ĐANG NỘP CỜ    %.1f s": "CAPTURING    %.1f s",
	"MỤC TIÊU": "OBJECTIVE",
	"DIỄN BIẾN GẦN ĐÂY\n\n": "RECENT EVENTS\n\n",
	"Chưa có sự kiện.": "No events yet.",
	"\n\nĐội đầu tiên ghi 5 điểm sẽ thắng. Hết giờ, đội nhiều điểm hơn thắng.\nLấy cờ địch, đứng yên ở vòng tròn đội mình và giữ %s trong 5 giây.\nMang cờ nhà bị rơi về chạm bia để bảo vệ.\n\n%s   Bản đồ      ·      %s   Thả cờ      ·      %s   Nhận thưởng khi đủ 5 nấc": "\n\nScore five captures to win. The higher score wins when time runs out.\nSteal the enemy flag, stand still in your zone and hold %s for 5 seconds.\nReturn a dropped friendly flag to its base.\n\n%s   Map      ·      %s   Drop flag      ·      %s   Claim a full reward",
	"GIỮ F": "HOLD F",
	"GIỮ ": "HOLD ",
	"Cờ đội bạn đã bị lấy, hãy mang nó về căn cứ!!": "Your flag was taken. Bring it home!",
	"Tab  Bảng điểm   ·   Esc  Menu": "Tab  Scoreboard   ·   Esc  Menu",
	"GIỮ F ĐỂ NỘP CỜ": "HOLD F TO CAPTURE",
	"BẢNG ĐIỂM": "SCOREBOARD",
	"TRẬN ĐẤU": "MATCH",
	"ĐỘI XANH": "BLUE TEAM",
	"ĐỘI ĐỎ": "RED TEAM",
	"Tab / Esc   Đóng": "Tab / Esc   Close",
	"TẠM DỪNG": "PAUSED",
	"Tiếp tục": "Resume",
	"Cài đặt": "Settings",
	"Rời trận": "Leave match",
	"Kết nối lại": "Reconnect",
	"HỒI SINH": "RESPAWN",
	"Chiến thắng": "Victory",
	"Chơi lại": "Play again",
	"Về sảnh": "Lobby",
	"Rời trận đấu?": "Leave match?",
	"Trận hiện tại sẽ kết thúc khi bạn rời đi.": "You will leave the current match.",
	"Ở lại": "Stay",
	"Outpost    /    Chơi với bot": "Outpost    /    Play with Bots",
	"Bản đồ nhỏ": "Minimap",
	"Địa hình, đồng đội và hướng cờ ở góc phải.": "Terrain, allies and flag directions.",
	"Mục tiêu": "Objective",
	"Việc cần làm tiếp theo bên dưới bản đồ.": "Your next goal below the map.",
	"Nhật ký trận đấu": "Match feed",
	"Hạ gục, cờ và sự kiện ở góc trái.": "Eliminations, flags and match events.",
	"Tỉ số và cờ": "Score and flags",
	"Điểm và trạng thái hai lá cờ ở trên cùng.": "Score and current flag status.",
	"Thời gian và loot": "Time and loot",
	"Thời gian còn lại, cấp loot và trạng thái Boss.": "Time, loot tier and boss status.",
	"Máu": "Health",
	"Máu hiện tại, bảo hộ và kháng sát thương.": "HP, protection and damage resistance.",
	"Đạn": "Ammo",
	"Đạn trong băng và số đạn dự phòng.": "Magazine and reserve ammo.",
	"Trang bị và thưởng": "Loadout and rewards",
	"Năm ô vật phẩm, tên và thanh thưởng.": "Five slots, item name and reward meter.",
	"Vòng chuyển thẻ và lựu đạn.": "Choose a card or grenade.",
	"Tương tác": "Interaction",
	"Gợi ý nhặt, đổi trang bị và thả cờ.": "Pick up, swap and drop prompts.",
	"Dẫn đường cờ": "Flag guide",
	"Mũi tên về căn cứ và tiến độ nộp cờ.": "Direction home and capture progress.",
	"Toàn cảnh chiến trường khi mở bản đồ.": "Overview of the battlefield.",
	"Huy hiệu": "Medals",
	"Hạ gục và ghi điểm ở giữa màn hình.": "Eliminations and captures.",
	"Vùng phép": "Spell area",
	"Phạm vi đặt phép và hướng dẫn dùng thẻ.": "Cast range and spell controls.",
	"Nạp đạn": "Reload",
	"Vòng tiến độ và thời gian nạp đạn.": "Progress ring and reload time.",
	"Đếm ngược": "Countdown",
	"Hiệu ứng mở màn và hướng dẫn cướp cờ.": "Round intro and objective.",
	"Bảng và menu": "Panels and menus",
	"Tối thiểu 25% để luôn có thể chỉnh lại.": "Minimum 25% to keep settings accessible.",
	"OUTPOST     /     CƯỚP CỜ": "OUTPOST   /   CTF",
	"TRẬN HIỆN TẠI": "CURRENT MATCH",
	"Âm thanh": "Audio",
	"Hiển thị": "Display",
	"Điều khiển": "Controls",
	"Hướng dẫn": "Guide",
	"Tâm ngắm": "Crosshair",
	"Đổi chỗ": "Swap",
	"Hủy gán": "Cancel binding",
	"Mặc định": "Defaults",
	"Hủy": "Cancel",
	"Áp dụng": "Apply",
	"%s     ·     %d – %d\n%d hạ gục    %d cờ": "%s     ·     %d – %d\n%d kills    %d flags",
	"Thay đổi chỉ được lưu khi bấm Áp dụng.": "Click Apply to save changes.",
	"ÂM LƯỢNG": "VOLUME",
	"Tổng": "Master",
	"Hiệu ứng trong trận": "Match effects",
	"Giao diện": "Interface",
	"Nghe thử huy hiệu": "Preview medal sound",
	"MÀN HÌNH": "DISPLAY",
	"Toàn màn hình": "Fullscreen",
	"Giảm chuyển động": "Reduce motion",
	"F11 bật/tắt toàn màn hình. Esc mở/đóng menu.": "F11 toggles fullscreen. Esc opens or closes the menu.",
	"Toàn màn hình có hiệu lực khi bấm Áp dụng.": "Fullscreen changes take effect on Apply.",
	"CHỌN Ô ĐỂ ĐỔI PHÍM     /     PHÍM CHÍNH      +      PHÍM PHỤ": "SELECT A KEY TO REBIND",
	"Nhấn phím mới. Esc để hủy. Delete để bỏ phím phụ.": "Press a key. Esc to cancel.",
	"Di chuyển": "Movement",
	"Chiến đấu": "Combat",
	"Trang bị": "Loadout",
	"Cờ và thưởng": "Flags and rewards",
	"Bản đồ và menu": "Map and menu",
	"Nhấn lại phím ô thẻ hoặc lựu đạn, hay %s để chuyển loại.": "Press the same card or grenade key again, or %s to cycle types.",
	"Chọn thẻ hoặc lựu đạn rồi mở vòng chọn. Nhấp trái để chọn.": "Equip a card or grenade and open the wheel. Left-click to select.",
	"Kéo ra ngoài để thả cả chồng. Giữ Shift khi kéo để thả một món.": "Drag outside to drop a stack. Hold Shift to drop one.",
	"Giữ nút tấn công để lấy đà ném. Nhả để ném trước khi hết giờ.": "Hold attack to charge a throw. Release before the fuse runs out.",
	"Đứng yên trong vòng ghi điểm và giữ tương tác để nộp cờ.": "Stand still in the capture zone and hold interact to score.",
	"Hướng dẫn hiển thị các phím đã áp dụng.": "Showing your active controls.",
	"Giữ rõ chữ và biểu tượng": "Keep text and icons clear",
	"Bật để chỉ làm mờ nền. Tắt để chỉnh cả chữ và biểu tượng.": "On fades only backgrounds. Off also fades text and icons.",
	"ĐỘ HIỂN THỊ    /    0 – 100%                         ĐÁNH DẤU ĐỂ ẨN KHI NHẤN ": "OPACITY    /    0 – 100%                         HIDE WHEN PRESSING ",
	"Luôn có thể mở cài đặt": "Settings always stay accessible",
	"Ẩn ": "Hide ",
	" khi nhấn ": " on ",
	"XEM TRƯỚC TRỰC TIẾP": "LIVE PREVIEW",
	"KIỂU DÁNG": "STYLE",
	"MÀU SẮC": "COLOR",
	"Kích thước": "Size",
	"Độ dày nét": "Line weight",
	"Viền tối tương phản": "Dark outline",
	"Co giãn theo độ tản đạn": "Dynamic spread",
	"   ·   Nhấn phím mới hoặc Esc để hủy": "   ·   Press a key or Esc to cancel",
	"Phím dành riêng. Hãy chọn phím khác.": "Reserved. Pick another key.",
	"Chọn phím bàn phím cho thao tác mở bảng.": "Use a keyboard key for panels.",
	"Con lăn chỉ dùng để xoay băng.": "The wheel controls items and ice rotation.",
	"Đã dùng cho ": "Already used by ",
	". Chọn phím khác.": ". Choose another key.",
	"Trùng với ": "Conflicts with ",
	". Đổi chỗ?": ". Swap keys?",
	"Đã hủy thay đổi.": "Changes canceled.",
	"Đã áp dụng cho phiên này. Không thể lưu lâu dài.": "Applied for this session only. Could not save.",
	"Đã lưu cài đặt.": "Settings saved.",
	"Trình duyệt hoặc hệ thống đã chặn toàn màn hình.": "Fullscreen was blocked by the browser or system.",
	"Đứng yên trong vòng tròn của đội mình để nộp cờ.": "Stand still in your capture zone to score.",
	"Bạn vẫn có thể ghi điểm khi cờ nhà bị lấy.": "You can score even if your flag has been stolen.",
	"Cờ rơi nằm lại trên sân cho đến khi có người nhặt.": "Dropped flags stay on the ground until picked up.",
	"Cầm cờ nhà giúp bạn chạy nhanh hơn.": "Carry your own flag to run faster.",
	"Khói che người, nhưng không giấu được dấu cờ.": "Smoke hides players, but flag markers stay visible.",
	"Hãy để ý hướng cờ trên bản đồ nhỏ.": "Watch flag directions on the minimap.",
	"Nếu cầu bị chặn, hãy thử đường qua đảo giữa.": "Bridge blocked? Try the central island.",
	"Bạn có thể bắn trong lúc nộp cờ.": "You can shoot while capturing a flag.",
	"Căn cứ nhà giúp bạn chịu ít sát thương hơn.": "Your base reduces incoming damage.",
	"Đừng quên nạp đạn trước khi quay lại giao tranh.": "Reload before heading back into battle.",
	"Xoay tường băng để chắn vừa một lối đi.": "Rotate the ice wall to seal a path.",
	"Tường băng có thể che đạn cho cả đội.": "Ice walls can shield your team from shots.",
	"Thử ném lựu đạn nảy vào tường ở góc khuất.": "Bounce a grenade around a corner.",
	"Giữ lựu đạn quá lâu sẽ khiến nó nổ trên tay.": "Hold a grenade too long and it will detonate.",
	"Kéo vật phẩm ra khỏi vòng chọn để thả cho đồng đội.": "Drag an item outside the wheel to share it.",
	"Giữ Shift khi kéo để thả một món trong chồng.": "Hold Shift while dragging to drop one item.",
	"Bắn súng sẽ làm lộ vị trí trong chốc lát.": "Firing a gun briefly reveals your position.",
	"Thu thập đủ năm nấc để nhận một món đồ mạnh.": "Fill all five segments to earn a powerful item.",
	"Hãy chọn đường về trước khi nhặt cờ địch.": "Plan your route home before taking the flag.",
	"Nếu hai ô súng đã đầy, hãy chọn ô muốn đổi.": "With two guns equipped, select the one to swap.",
	"TRỞ LẠI TRẬN ĐẤU SAU": "RESPAWNING IN",
	"MẸO NHỎ": "TIP",
	"Cướp cờ của kẻ địch và mang về căn cứ để ghi điểm!": "Steal the enemy flag and bring it back to your base to score!",
	"BẮT ĐẦU!": "GO!",
	"ĐỎ": "RED",
	"Đang kích hoạt…": "Casting…",
	"Hồi chiêu  %.1f s": "Cooldown  %.1f s",
	"Đã đầy HP": "HP full",
	"Đang có hiệu lực": "Already active",
	"Ngoài tầm": "Out of range",
	"Bị chắn": "Blocked",
	"Không đủ chỗ": "Not enough space",
	"BĂNG · Lựu đạn lạnh": "FROST · Frost grenade",
	"Bộc phá": "Blast",
	"Bộc phá II": "Blast II",
	"FRAG · Lựu đạn mảnh": "FRAG · Frag grenade",
	"Hồi phục II": "Healing II",
	"HE · Lựu đạn nổ mạnh": "HE · High explosive",
	"Tường băng": "Ice wall",
	"Tường băng II": "Ice wall II",
	"HỎA · Lựu đạn cháy": "FIRE · Incendiary",
	"Dao chiến đấu": "Combat knife",
	"SMOKE · Lựu đạn khói": "SMOKE · Smoke grenade",
	"Tàng hình · %s s": "Invisibility · %s s",
	"Tăng %d%% tốc chạy · %s s": "Gain %d%% speed · %s s",
	"Hồi %d HP trong %s s": "Heal %d HP over %s s",
	"XANH": "BLUE",
	"Xanh": "Blue",
	"xanh": "blue",
	"Xoay": "Rotate",
	"CHỌN PHÍM ĐỂ ĐỔI": "SELECT A KEY TO REBIND",
	"Nhấn phím mới. Esc để hủy.": "Press a key. Esc to cancel.",
	"Cuộn để đổi đồ / xoay băng": "Cycle items / rotate ice",
	"Lùi ô / xoay băng trái": "Prev. item / rotate ice left",
	"Tiến ô / xoay băng phải": "Next item / rotate ice right",
	"Cuộn chuột để đổi ô có đồ. Thẻ băng dùng cuộn để xoay.": "Scroll through equipped items. Scroll with an ice card to rotate it.",
	"Ngôn ngữ": "Language",
	"Đang kết nối lại…": "Reconnecting…",
	"Hết thời gian kết nối lại": "Reconnect window closed",
	"Đang tìm trận…": "Finding match…",
	"Chờ người chơi…": "Waiting for players…",
	"PHÚT": "MIN",
	"Nhấn phím khác để đổi.": "Choose a different key.",
	"P-01 Tiên Phong": "P-01 Vanguard",
	"PX-6 Điện Quang": "PX-6 Arc Flash",
	"R-30 Chớp Lửa": "R-30 Flashfire",
	"A-7 Hổ Phách": "A-7 Amber",
	"V-1 Tử Tinh": "V-1 Amethyst",
	"V-2 Song Xoắn": "V-2 Twin Helix",
	"V-3 Tam Kích": "V-3 Triplet",
	"V-14 Tinh Vân": "V-14 Nebula",
	"C-2 Lam Tuyến": "C-2 Bluewire",
	"C-3X Lam Xoáy": "C-3X Vortex",
	"AR-30C Đồng Đỏ": "AR-30C Copperhead",
	"AR-24F Băng Lam": "AR-24F Frostline",
	"AR-24J Xung Ngọc": "AR-24J Jade Pulse",
	"Nguyệt Điệp": "Lunar Moth",
	"S-8 Thép Đêm": "S-8 Nightsteel",
	"S-10 Lâm Ảnh": "S-10 Woodshade",
	"S-15 Chim Cắt": "S-15 Kestrel",
	"HX-5 Hắc Thạch": "HX-5 Onyx",
	"HX-9 Sấm Lam": "HX-9 Blue Thunder",
	"Nhật Phượng": "Solar Phoenix",
	"S-1 Kim Sa": "S-1 Gold Dust",
	"S-2 Cát Khô": "S-2 Dunestrike",
	"S-4 Tro Xám": "S-4 Ashfall",
	"DI CHUYỂN": "MOVEMENT",
	"CHIẾN ĐẤU": "COMBAT",
	"TRANG BỊ": "LOADOUT",
	"CỜ VÀ THƯỞNG": "FLAGS AND REWARDS",
	"BẢN ĐỒ VÀ MENU": "MAP AND MENU"
}
const GUNS := {
	"pistol_standard": [
		"P-01 Tiên Phong",
		"P-01 Vanguard"
	],
	"pistol_energy": [
		"PX-6 Điện Quang",
		"PX-6 Arc Flash"
	],
	"pistol_rapid_t2": [
		"R-30 Chớp Lửa",
		"R-30 Flashfire"
	],
	"pistol_amber_beam_t3": [
		"A-7 Hổ Phách",
		"A-7 Amber"
	],
	"pistol_violet_t2": [
		"V-1 Tử Tinh",
		"V-1 Amethyst"
	],
	"pistol_violet_helix_t3": [
		"V-2 Song Xoắn",
		"V-2 Twin Helix"
	],
	"pistol_violet_burst_t3": [
		"V-3 Tam Kích",
		"V-3 Triplet"
	],
	"pistol_violet_charge_t4": [
		"V-14 Tinh Vân",
		"V-14 Nebula"
	],
	"pistol_cyan_beam_t3": [
		"C-2 Lam Tuyến",
		"C-2 Bluewire"
	],
	"pistol_cyan_beam_t5": [
		"C-3X Lam Xoáy",
		"C-3X Vortex"
	],
	"rifle_t1_navy_copper": [
		"AR-30C Đồng Đỏ",
		"AR-30C Copperhead"
	],
	"rifle_t1_ice_blue": [
		"AR-24F Băng Lam",
		"AR-24F Frostline"
	],
	"rifle_t2_jade_pulse": [
		"AR-24J Xung Ngọc",
		"AR-24J Jade Pulse"
	],
	"rifle_t4_lunar_moth": [
		"Nguyệt Điệp",
		"Lunar Moth"
	],
	"sniper_08_dark_steel": [
		"S-8 Thép Đêm",
		"S-8 Nightsteel"
	],
	"sniper_06_forest_green": [
		"S-10 Lâm Ảnh",
		"S-10 Woodshade"
	],
	"sniper_07_olive_thumbhole": [
		"S-15 Chim Cắt",
		"S-15 Kestrel"
	],
	"sniper_05_heavy_graphite": [
		"HX-5 Hắc Thạch",
		"HX-5 Onyx"
	],
	"sniper_03_steel_blue": [
		"HX-9 Sấm Lam",
		"HX-9 Blue Thunder"
	],
	"sniper_t5_solar_phoenix": [
		"Nhật Phượng",
		"Solar Phoenix"
	],
	"sniper_01_sand_gold": [
		"S-1 Kim Sa",
		"S-1 Gold Dust"
	],
	"sniper_02_tan_compact": [
		"S-2 Cát Khô",
		"S-2 Dunestrike"
	],
	"sniper_04_field_gray": [
		"S-4 Tro Xám",
		"S-4 Ashfall"
	]
}

static var current := "en"
static var default_locale := "en"

const FONT_FALLBACK := "res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Medium.ttf"
const PIXEL_FONTS := [
	"res://assets/Chosen assets from raw assets and gen assets/UI/ETG/pixelmix.ttf",
	"res://assets/Chosen assets from raw assets and gen assets/UI/ETG/ShootPeopUltra.ttf",
]

var _from_web: JavaScriptObject

func _enter_tree() -> void:
	var fallback := load(FONT_FALLBACK) as Font
	if fallback != null:
		var fonts: Array[Font] = [fallback]
		for path in PIXEL_FONTS:
			var pixel := load(path) as Font
			if pixel != null:
				pixel.fallbacks = fonts
	var en := Translation.new()
	en.locale = "en"
	for key in EN:
		en.add_message(key, EN[key])
	TranslationServer.add_translation(en)
	var config := ConfigFile.new()
	var choice := default_locale
	if config.load("user://settings.cfg") == OK:
		choice = str(config.get_value("display", "locale", default_locale))
	if OS.has_feature("web"):
		var page = JavaScriptBridge.get_interface("window").OutpostPage
		if page != null and str(page.language) in ["en","vi"]:
			choice = str(page.language)
			_from_web = JavaScriptBridge.create_callback(func(args: Array):
				if args.size() and str(args[0]) != current:
					set_language(str(args[0]))
					get_tree().call_group("locale_listeners","website_language_changed")
			)
			page.onLanguage = _from_web
	set_language(choice)


static func set_language(choice: String, notify_web := false) -> void:
	current = choice if choice in ["vi","en"] else default_locale
	TranslationServer.set_locale(current)
	if notify_web and OS.has_feature("web"):
		var page = JavaScriptBridge.get_interface("window").OutpostPage
		if page != null and page.setLanguage != null:
			page.setLanguage(current)


static func t(source: String) -> String:
	return EN.get(source,source) if current == "en" else source


static func item_label(item: Resource, fallback: String) -> String:
	if item == null:
		return ""
	var key := item.resource_path.get_file().get_basename()
	if GUNS.has(key):
		return GUNS[key][int(current == "en")]
	return t(fallback)
