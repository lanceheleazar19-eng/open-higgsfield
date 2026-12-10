-- Reglas: toda la lógica de la partida. El servidor es la única autoridad sobre
-- dinero, piezas, fotos y clientes. No usa servicios de Roblox: se puede probar fuera de Studio.
return function(C, random)
	random = random or math.random
	local R = {}
	local HISTORY = 24

	function R.create()
		return {
			cash = 2800, tier = 1, turn = 1, id = C.opening[1], opened = false,
			inventory = {}, completed = 0, owed = 0,
			shares = {0, 0, 0}, prices = {80, 60, 95}, previous = {80, 60, 95}, history = {{80}, {60}, {95}},
			feed = {}, sales = {}, case = "none", lead = false,
			visit = {who = C.pairs[C.opening[1]].customer, line = C.pairs[C.opening[1]].customer, kind = "normal"},
			featured = nil, exhibition = false, event = nil, income = 0,
			message = "Nilo brings in a box from his grandpa's attic.",
			version = 0,
			studio = false, -- lo activa el servidor sólo en Roblox Studio (modo de prueba)
		}
	end

	local function owns(s, id) return (s.inventory[tostring(id)] or 0) > 0 end
	R.owns = owns
	local function add(s, id, n)
		local k = tostring(id)
		local v = (s.inventory[k] or 0) + n
		s.inventory[k] = v > 0 and v or nil
	end
	-- Todo ingreso salda primero lo que se le debe a Inés.
	local function earn(s, amount)
		local paid = math.min(s.owed, amount)
		s.owed -= paid
		s.cash += amount - paid
		return paid
	end

	local function visitFor(s, id, lead)
		local who = C.pairs[id].customer
		if lead then
			return {who = who, line = s.case == "soldLeft" and "ines_sold" or "ines_photo", kind = "lead"}
		end
		if id == C.halfMoon.right then
			if s.featured == C.halfMoon.left then return {who = who, line = "ines_window", kind = "window"} end
			if owns(s, C.halfMoon.left) then return {who = who, line = "ines_owner", kind = "owner"} end
		end
		return {who = who, line = who, kind = "normal"}
	end

	local function advance(s)
		s.turn += 1
		s.previous = table.clone(s.prices)
		for i = 1, 3 do
			s.prices[i] = math.clamp(s.prices[i] + random(-8, 8), 25, 185)
			table.insert(s.history[i], s.prices[i])
			if #s.history[i] > HISTORY then table.remove(s.history[i], 1) end
		end
		s.income = 0
		if s.exhibition and s.completed > 0 then
			local tickets = 250 * s.completed
			earn(s, tickets)
			s.income = tickets
		end
		local lead = s.lead
		local nextId
		if lead then
			nextId = C.halfMoon.right
			s.lead = false
			if s.case == "posted" then s.case = "arrived" end
		elseif s.turn <= #C.opening then
			nextId = C.opening[s.turn]
		else
			if s.tier >= 2 and s.featured and random(100) <= 35 then
				nextId = C.attracts[s.featured]
			elseif random(100) <= C.exclusiveChance then
				nextId = C.exclusiveId
			else
				local draw = random(100)
				nextId = draw <= 4 and 7 or draw <= 20 and 6 or random(1, 5)
			end
			if nextId == s.id and nextId < 7 then nextId = nextId % 6 + 1 end
		end
		s.id = nextId
		s.visit = visitFor(s, nextId, lead)
		s.opened = false
	end

	-- shot: {yaw, pitch, dist} saneado por R.sanitizeShot
	function R.act(s, a, n, shot)
		local p = C.pairs[s.id]
		s.event = nil
		if a == "open" and not s.opened then
			s.opened = true
			s.message = "Box opened. Inspect the sneaker before you decide."
		elseif a == "appraise" and s.opened and type(n) == "boolean" then
			local ok = n == p.authentic
			earn(s, ok and 550 or 75)
			s.message = ok and "Correct appraisal. You earned €550." or "The archive contradicts your appraisal. Your consultation fee is €75."
			s.event = {kind = "appraised", ok = ok}
			advance(s)
		elseif a == "buy" and s.opened then
			local credit = s.visit.kind == "lead" and s.cash < p.asking
			if s.cash < p.asking and not credit then
				s.message = "Insufficient funds. You can still appraise the shoe."
				return
			end
			local bought = s.id
			if credit then
				s.owed += p.asking - s.cash
				s.cash = 0
				s.message = {"Inés agrees: pay the remaining %s after the exhibition.", s.owed}
			else
				s.cash -= p.asking
				s.message = "Sneaker purchased. Find it in your collection."
			end
			add(s, bought, 1)
			if bought == C.halfMoon.left and (s.case == "none" or s.case == "soldLeft") then s.case = "kept" end
			s.event = {kind = "bought", id = bought}
			advance(s)
		elseif a == "pass" and s.opened then
			advance(s)
			s.message = "Your next customer is at the counter."
		elseif a == "test" and s.studio and (n == C.exclusiveId or n == C.halfMoon.left) then
			-- Modo de prueba (sólo Studio): el siguiente cliente trae la pieza pedida, sin cobrar ni dar nada.
			s.turn += 1
			s.id = n
			s.visit = visitFor(s, n, false)
			s.opened = false
			s.message = n == C.exclusiveId and "Test: Rhea brings the Midnight Arc." or "Test: Nilo is back with the Half Moon."
		elseif a == "sell" and owns(s, n) then
			add(s, n, -1)
			local value = C.pairs[n].value
			earn(s, value)
			table.insert(s.sales, 1, {id = n, price = value, turn = s.turn})
			if #s.sales > 12 then table.remove(s.sales) end
			if n == C.halfMoon.left and not owns(s, n) and s.case ~= "reunited" then s.case = "soldLeft" end
			if s.featured == n and not owns(s, n) then s.featured = nil end
			s.message = {"Item sold for %s.", value}
			s.event = {kind = "sold", id = n, price = value}
		elseif a == "post" and owns(s, n) and shot then
			local good = C.photoShowsDetail(n, shot.yaw, shot.pitch, shot.dist)
			local post = {id = n, yaw = shot.yaw, pitch = shot.pitch, dist = shot.dist, good = good,
				likes = (good and 9 or 3) + random(0, 6), turn = s.turn}
			local hook = n == C.halfMoon.left and not owns(s, C.halfMoon.right) and not s.lead
				and s.case ~= "arrived" and s.case ~= "reunited" and s.id ~= C.halfMoon.right
			if hook and good then
				s.lead = true
				s.case = "posted"
				post.comment = {who = "Inés", text = "I have the right shoe."}
				s.message = "Inés commented: “I have the right shoe.” She’ll visit after your current customer."
			elseif hook then
				s.message = "Photo posted. Nobody recognized the shoe yet. A close-up of a detail might help."
			else
				s.message = "Photo posted to your neighborhood profile."
			end
			table.insert(s.feed, 1, post)
			if #s.feed > 8 then table.remove(s.feed) end
			s.event = {kind = "posted", id = n, good = good, comment = post.comment ~= nil}
		elseif a == "join" and owns(s, C.halfMoon.left) and owns(s, C.halfMoon.right) then
			add(s, C.halfMoon.left, -1)
			add(s, C.halfMoon.right, -1)
			s.completed += 1
			s.case = "reunited"
			local paid = earn(s, C.halfMoon.bonus)
			if paid > 0 then
				s.message = {"Half Moon reunited. Exhibition bonus: %s (%s went to Inés).", C.halfMoon.bonus, paid}
			else
				s.message = {"Half Moon reunited. Exhibition bonus: %s.", C.halfMoon.bonus}
			end
			s.event = {kind = "reunited"}
		elseif a == "upgrade" and s.tier < 3 then
			local price = C.storePrice[s.tier + 1]
			if s.cash < price then
				s.message = {"You need another %s to move.", price - s.cash}
				return
			end
			s.cash -= price
			s.tier += 1
			s.message = {"Welcome to your new shop: %s.", C.stores[s.tier]}
			s.event = {kind = "moved", tier = s.tier}
		elseif a == "feature" and s.tier >= 2 and owns(s, n) then
			s.featured = n
			s.message = {"%s is now in your window. It may attract a matching collector.", C.pairs[n].name}
		elseif a == "exhibit" and s.tier >= 3 and s.completed > 0 and not s.exhibition then
			s.exhibition = true
			s.message = "Exhibition open: your reunited pairs earn tickets after each customer."
		elseif (a == "invest" or a == "divest") and s.tier >= 2 and type(n) == "number" and C.brands[n] then
			local price = s.prices[n]
			if a == "invest" and s.cash >= price then
				s.cash -= price
				s.shares[n] += 1
				s.message = {"Bought one share for %s.", price}
			elseif a == "divest" and s.shares[n] > 0 then
				earn(s, price)
				s.shares[n] -= 1
				s.message = {"Sold one share for %s.", price}
			else
				s.message = "Check your balance and shares before placing this order."
			end
		end
	end

	local function finite(x) return type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge end
	function R.sanitizeShot(shot)
		if type(shot) ~= "table" then return nil end
		local yaw, pitch, dist = shot.yaw, shot.pitch, shot.dist
		if not (finite(yaw) and finite(pitch) and finite(dist)) then return nil end
		local lim = C.photoLimits
		return {yaw = math.clamp(yaw, -100, 100), pitch = math.clamp(pitch, -lim.maxPitch, lim.maxPitch), dist = math.clamp(dist, lim.minDist, lim.maxDist)}
	end

	function R.validArg(n)
		return n == nil or type(n) == "boolean" or (type(n) == "number" and n % 1 == 0 and n >= 1 and n <= #C.pairs)
	end

	return R
end
