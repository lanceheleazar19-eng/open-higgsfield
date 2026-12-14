-- Centralized localization (GDD 13.4). English is the source of truth and the fallback.
-- T(key, params) -> string. Params are inserted with {name}. Plurals: key .. "_one" / "_other".
-- Pure module (no Roblox APIs) so Lune can test that every key exists in every language.

local Localization = {}

local catalogs = {
	en = require(script.Parent.Locale.en),
	es = require(script.Parent.Locale.es),
}
Localization.Languages = { "en", "es" }

local current = "en"
local listeners = {}

-- Maps a Roblox LocaleId ("es-es", "es-mx", "en-us"...) to one of our languages. Unknown -> English.
function Localization.fromLocaleId(localeId: string?): string
	local l = string.lower(localeId or "")
	if string.sub(l, 1, 2) == "es" then
		return "es"
	end
	return "en"
end

function Localization.set(lang: string)
	if not catalogs[lang] then
		lang = "en"
	end
	if lang ~= current then
		current = lang
		for _, fn in listeners do
			task.spawn(fn, lang)
		end
	end
end

function Localization.get(): string
	return current
end

function Localization.onChanged(fn: (string) -> ())
	table.insert(listeners, fn)
end

local function fill(s: string, params: { [string]: any }?): string
	if not params then
		return s
	end
	return (string.gsub(s, "{(%w+)}", function(k)
		local v = params[k]
		return if v == nil then "{" .. k .. "}" else tostring(v)
	end))
end

function Localization.T(key: string, params: { [string]: any }?): string
	local cat = catalogs[current]
	local s = cat[key] or catalogs.en[key]
	if s == nil and params and params.n ~= nil then
		local suffix = if params.n == 1 then "_one" else "_other"
		s = cat[key .. suffix] or catalogs.en[key .. suffix]
	end
	if s == nil then
		return key -- visible in tests and in pseudo-loc review
	end
	return fill(s, params)
end

-- Big economy numbers: K/M/B/T in both languages (GDD 10.2).
function Localization.short(n: number): string
	local abs = math.abs(n)
	local units = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
	for _, u in units do
		if abs >= u[1] then
			local v = n / u[1]
			local s = if v >= 100 then string.format("%d", math.floor(v)) else string.format("%.1f", math.floor(v * 10) / 10)
			s = string.gsub(s, "%.0$", "")
			if current == "es" then
				s = string.gsub(s, "%.", ",")
			end
			return s .. u[2]
		end
	end
	return tostring(math.floor(n))
end

-- Exact integers with locale grouping: 75,000,000 (en) / 75.000.000 (es).
function Localization.group(n: number): string
	local s = tostring(math.floor(math.abs(n)))
	local sep = if current == "es" then "." else ","
	local out = s:reverse():gsub("(%d%d%d)", "%1" .. sep):reverse()
	if string.sub(out, 1, 1) == sep then
		out = string.sub(out, 2)
	end
	return (if n < 0 then "-" else "") .. out
end

-- Decimal with locale separator: 1.5 (en) / 1,5 (es)
function Localization.decimal(n: number, places: number?): string
	local s = string.format("%." .. tostring(places or 1) .. "f", n)
	if string.find(s, ".", 1, true) then
		s = string.gsub(s, "0+$", "")
		s = string.gsub(s, "%.$", "")
	end
	if current == "es" then
		s = string.gsub(s, "%.", ",")
	end
	return s
end

function Localization.catalog(lang: string)
	return catalogs[lang]
end

return Localization
