-- Patron Planner - the earnings log: every crafting order you fill, with
-- what it paid and what it cost, kept across all your characters.
--
-- The order is read when it's claimed (the card's record when there is one,
-- else the claimed order is evaluated), and logged once the game says the
-- fill went through. Orders filled from Blizzard's own list count too.
--
--   PatronPlannerDB.earnings = {
--     list = { { at, char, class, name, icon, prof, patron, customer,
--                gold, value, cost, profit,
--                rewards = { { name, icon, count }, ... } }, ... }  oldest first
--   }
--   gold    commission after the consortium cut (copper)
--   value   gold plus what the reward items are worth (as on the card)
--   cost    what the materials you supplied were worth, 0 when none
--   profit  value less cost (and concentration, if you price it)

local _, ns = ...
local L, Util = ns.L, ns.Util

local Earnings = {}
ns.Earnings = Earnings

local MAX = 3000
local WEEK = 7 * 86400
local pending = {}   -- order key -> snapshot, from claim to fill

local function Store()
    if not ns.db then return nil end
    ns.db.earnings = ns.db.earnings or {}
    local store = ns.db.earnings
    store.list = store.list or {}
    return store
end

local function CharKey()
    return (UnitName("player") or "?") .. "-" .. (GetNormalizedRealmName() or "?")
end
Earnings.CharKey = CharKey

-- When the week holding `now` (default: this week) started, in server time:
-- this week's reset, moved by whole weeks.
function Earnings.WeekStart(now)
    local current = GetServerTime()
    now = now or current
    local ok, left = pcall(C_DateAndTime.GetSecondsUntilWeeklyReset)
    left = ok and Util.Clean(left)
    if not left then return now - (now % WEEK) end
    local start = math.floor((current + left) / 60 + 0.5) * 60 - WEEK
    return start + math.floor((now - start) / WEEK) * WEEK
end

function Earnings.Snapshot(rec)
    local rewards = {}
    for _, reward in ipairs(rec.rewards or {}) do
        if reward.name or reward.icon then
            rewards[#rewards + 1] = { name = reward.name, icon = reward.icon, count = reward.count or 1 }
        end
    end
    local value = rec.rewardValue or rec.gold or 0
    local cost = rec.cost or 0
    return {
        name = rec.name, icon = rec.icon, prof = rec.profession,
        patron = rec.isPatron or nil, customer = rec.customer,
        gold = rec.gold or 0, value = value, cost = cost,
        profit = rec.profit or (value - cost),
        rewards = rewards,
    }
end

local function Find(key)
    local rec = ns.Queue and ns.Queue.recs and ns.Queue.recs[key]
    if rec then return rec end
    for _, r in ipairs(ns.Board and ns.Board.records or {}) do
        if r.key == key then return r end
    end
    return nil
end

local function Remember()
    local ok, order = pcall(C_CraftingOrders.GetClaimedOrder)
    if not (ok and order and order.orderID) then return end
    local key = tostring(order.orderID)
    if pending[key] then return end
    local rec = Find(key)
    if not rec then
        local fine, evaluated = pcall(ns.Orders.Evaluate, order, GetServerTime())
        rec = fine and evaluated or nil
    end
    if rec then pending[key] = Earnings.Snapshot(rec) end
end

-- Totals between two times, for one character or all (char nil).
--   { count, profit, gold, value, cost, patron, best, worst,
--     profs = { [name] = { count, profit } }, chars = { [key] = { count, profit, class } },
--     items = { [name] = { count, icon } }, rewards = { [name] = { count, icon } } }
function Earnings.Summary(from, to, char)
    local s = { count = 0, profit = 0, gold = 0, value = 0, cost = 0, patron = 0,
        profs = {}, chars = {}, items = {}, rewards = {} }
    local store = Store()
    for _, e in ipairs(store and store.list or {}) do
        if (not from or e.at >= from) and (not to or e.at < to) and (not char or e.char == char) then
            s.count = s.count + 1
            s.profit = s.profit + (e.profit or 0)
            s.gold = s.gold + (e.gold or 0)
            s.value = s.value + (e.value or 0)
            s.cost = s.cost + (e.cost or 0)
            if e.patron then s.patron = s.patron + 1 end
            if not s.best or (e.profit or 0) > (s.best.profit or 0) then s.best = e end
            if not s.worst or (e.profit or 0) < (s.worst.profit or 0) then s.worst = e end
            local prof = s.profs[e.prof or "?"] or { count = 0, profit = 0 }
            s.profs[e.prof or "?"] = prof
            prof.count, prof.profit = prof.count + 1, prof.profit + (e.profit or 0)
            local c = s.chars[e.char or "?"] or { count = 0, profit = 0, class = e.class }
            s.chars[e.char or "?"] = c
            c.count, c.profit = c.count + 1, c.profit + (e.profit or 0)
            local item = s.items[e.name or "?"] or { count = 0, icon = e.icon }
            s.items[e.name or "?"] = item
            item.count = item.count + 1
            for _, r in ipairs(e.rewards or {}) do
                local reward = s.rewards[r.name or "?"] or { count = 0, icon = r.icon }
                s.rewards[r.name or "?"] = reward
                reward.count = reward.count + (r.count or 1)
            end
        end
    end
    return s
end

-- The top `n` of a Summary map by a field: { { name, count, profit, ... } }.
function Earnings.Top(map, field, n)
    local list = {}
    for name, data in pairs(map or {}) do
        local row = { name = name }
        for k, v in pairs(data) do row[k] = v end
        list[#list + 1] = row
    end
    table.sort(list, function(a, b)
        if (a[field] or 0) ~= (b[field] or 0) then return (a[field] or 0) > (b[field] or 0) end
        return a.name < b.name
    end)
    for i = #list, (n or #list) + 1, -1 do list[i] = nil end
    return list
end

-- Profit and orders for each of the last `n` weeks, oldest first; the last
-- one is this week. { { start, profit, count }, ... }
function Earnings.Weeks(n, char, now)
    now = now or GetServerTime()
    local start = Earnings.WeekStart(now)
    local weeks = {}
    for i = n, 1, -1 do
        local from = start - (i - 1) * WEEK
        local s = Earnings.Summary(from, from + WEEK, char)
        weeks[#weeks + 1] = { start = from, profit = s.profit, count = s.count }
    end
    return weeks
end

-- Weeks in a row, up to this one, with at least one order filled. This week
-- counts once it has an order; until then the run up to last week stands.
function Earnings.Streak(char, now)
    now = now or GetServerTime()
    local start = Earnings.WeekStart(now)
    local streak, i = 0, 0
    while i < 520 do
        local from = start - i * WEEK
        local count = Earnings.Summary(from, from + WEEK, char).count
        if count > 0 then
            streak = streak + 1
        elseif i > 0 then
            break
        end
        i = i + 1
    end
    return streak
end

-- The newest `n` orders between two times, newest first.
function Earnings.Recent(n, char, from, to)
    local out, store = {}, Store()
    local list = store and store.list or {}
    for i = #list, 1, -1 do
        local e = list[i]
        if (not char or e.char == char) and (not from or e.at >= from) and (not to or e.at < to) then
            out[#out + 1] = e
            if #out >= n then break end
        end
    end
    return out
end

function Earnings.Count()
    local store = Store()
    return store and #store.list or 0
end

-- Adds a filled order. Returns the line said in chat (nil when quiet).
function Earnings.Add(entry, now)
    local store = Store()
    if not store then return nil end
    now = now or GetServerTime()
    entry.at = now
    entry.char = entry.char or CharKey()
    entry.class = entry.class or select(2, UnitClass("player"))
    store.list[#store.list + 1] = entry
    while #store.list > MAX do table.remove(store.list, 1) end

    local start = Earnings.WeekStart(now)
    local week = Earnings.Summary(start, nil, nil)
    local line = L.EARN_LINE:format(entry.name or "?", Util.Paint((entry.profit or 0) < 0 and "red" or "green",
        Util.Money(entry.profit)), week.count, Util.Money(week.profit))
    -- Just passed the best earlier week: say so, once.
    local best = Earnings.BestWeek(nil, now, start)
    if best and best.profit > 0 and week.profit > best.profit and week.profit - (entry.profit or 0) <= best.profit then
        line = line .. " " .. Util.Paint("gold", L.EARN_BEST_WEEK)
    end
    if ns.EarningsWindow then ns.EarningsWindow:Refresh() end
    if ns.db.settings.earningsChat == false then return nil end
    return line
end

-- The best week by profit, { start, profit, count }, or nil; `skip` leaves
-- out the week starting then (this week, to compare against).
function Earnings.BestWeek(char, now, skip)
    local store = Store()
    local start = Earnings.WeekStart(now)
    local weeks = {}
    for _, e in ipairs(store and store.list or {}) do
        if not char or e.char == char then
            local from = start + math.floor((e.at - start) / WEEK) * WEEK
            if from ~= skip then
                local w = weeks[from] or { start = from, profit = 0, count = 0 }
                weeks[from] = w
                w.profit, w.count = w.profit + (e.profit or 0), w.count + 1
            end
        end
    end
    local best
    for _, w in pairs(weeks) do
        if not best or w.profit > best.profit then best = w end
    end
    return best
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "CRAFTINGORDERS_CLAIMED_ORDER_ADDED", "CRAFTINGORDERS_CLAIMED_ORDER_UPDATED",
    "CRAFTINGORDERS_FULFILL_ORDER_RESPONSE", "CRAFTINGORDERS_CLAIMED_ORDER_REMOVED" }) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event, ...)
    if not ns.db then return end
    if event == "CRAFTINGORDERS_FULFILL_ORDER_RESPONSE" then
        local result, orderID = ...
        local ok = result == 0 or (Enum.CraftingOrderResult and result == Enum.CraftingOrderResult.Ok)
        local key = orderID and tostring(orderID)
        if not (ok and key) then return end
        local entry = pending[key]
        if not entry then
            local rec = Find(key)
            entry = rec and Earnings.Snapshot(rec)
        end
        pending[key] = nil
        if not entry then return end
        local line = Earnings.Add(entry)
        if line then Util.Say(line) end
    elseif event == "CRAFTINGORDERS_CLAIMED_ORDER_REMOVED" then
        -- Released or filled: a fill's response has already been handled.
        C_Timer.After(2, function()
            local ok, order = pcall(C_CraftingOrders.GetClaimedOrder)
            if not (ok and order) then wipe(pending) end
        end)
    else
        Remember()
    end
end)
