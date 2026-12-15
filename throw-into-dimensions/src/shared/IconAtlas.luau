-- Original icon atlas (tools/icons/render_icons.py draws 34 voxel icons with PIL into one PNG).
-- Upload assets/icons/TID_Icons.png as an Image (Asset Manager > Images) and paste its ID in `image`. Until then every
-- icon is drawn with its emoji fallback, so the UI always works.
local IconAtlas = {
	image = "",
	cell = 128,
	icons = { ether = { 0, 0 }, strength = { 128, 0 }, pump = { 256, 0 }, luck = { 384, 0 }, streak = { 512, 0 }, portal = { 640, 0 }, lab = { 0, 128 }, sanctuary = { 128, 128 }, gym = { 256, 128 }, bestiary = { 384, 128 }, settings = { 512, 128 }, quests = { 640, 128 }, style = { 0, 256 }, trophy = { 128, 256 }, plot = { 256, 256 }, pad = { 384, 256 }, capsule = { 512, 256 }, key = { 640, 256 }, star = { 0, 384 }, distance = { 128, 384 }, speed = { 256, 384 }, launch = { 384, 384 }, check = { 512, 384 }, lock = { 640, 384 }, gift = { 0, 512 }, crown = { 128, 512 }, skip = { 256, 512 }, music = { 384, 512 }, sfx = { 512, 512 }, ambience = { 640, 512 }, daily = { 0, 640 }, trail = { 128, 640 }, title = { 256, 640 }, color = { 384, 640 }, target = { 512, 640 }, upgrade = { 640, 640 }, chest = { 0, 768 } } :: { [string]: any },
	emoji = {
		ether = "💎", strength = "💪", pump = "⚡", luck = "🍀", streak = "🔥", portal = "🌀", lab = "🧪",
		sanctuary = "🌿", gym = "🏋️", bestiary = "📖", settings = "⚙️", quests = "📜", style = "🎨",
		trophy = "🏆", plot = "🏡", pad = "🚀", capsule = "🥚", key = "🔑", star = "⭐", distance = "📏",
		speed = "💨", launch = "🚀", check = "✅", lock = "🔒", gift = "🎁", crown = "👑", skip = "⏩",
		music = "🎵", sfx = "🔊", ambience = "🌳", daily = "📅", trail = "✨", title = "🏷️", color = "🎨", target = "🎯", upgrade = "⬆️", chest = "🧰",
	},
}
return IconAtlas
