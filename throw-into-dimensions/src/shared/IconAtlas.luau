-- Original icon atlas (tools/icons/render_icons.py renders voxel icons in Blender into one PNG).
-- Upload assets/icons/TID_Icons.png as a Decal/Image and paste its ID in `image`. Until then every
-- icon is drawn with its emoji fallback, so the UI always works.
local IconAtlas = {
	image = "",
	cell = 128,
	icons = {} :: { [string]: any },
	emoji = {
		ether = "💎", strength = "💪", pump = "⚡", luck = "🍀", streak = "🔥", portal = "🌀", lab = "🧪",
		sanctuary = "🌿", gym = "🏋️", bestiary = "📖", settings = "⚙️", quests = "📜", style = "🎨",
		trophy = "🏆", plot = "🏡", pad = "🚀", capsule = "🥚", key = "🔑", star = "⭐", distance = "📏",
		speed = "💨", launch = "🚀", check = "✅", lock = "🔒", gift = "🎁", crown = "👑", skip = "⏩",
		music = "🎵", sfx = "🔊", ambience = "🌳", daily = "📅", trail = "✨", title = "🏷️", color = "🎨",
	},
}
return IconAtlas
