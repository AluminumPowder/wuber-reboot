-- Wuber Reboot. Read-only adaptation of Wuber/Drive/Trade.lua (Anita Lift, 2026).
-- A displayed amount is never proof that the trade completed.
local _,W=...
local function read(fn)
    if type(fn)~="function" then return nil end
    local ok,value=pcall(fn)
    if ok then return W.Num(value) end
end
function W.Trade(event)
    local s=W.S
    if event=="TRADE_CLOSED" then s.trading=nil s.tradeLine=nil W.Draw() return end
    if event=="TRADE_SHOW" then s.trading=true end
    if not W.opt.tradeCheck or not s.trading or s.scope~="PUBLIC" then return end
    local key=W.Key(W.UnitName("NPC"))
    local row,money,other
    if s.ride and s.ride.accepted and s.ride.key==key then
        row,money,other=s.ride,read(GetPlayerTradeMoney),read(GetTargetTradeMoney)
    else
        for _,r in ipairs(s.queue) do
            if r.accepted and r.key==key then
                row,money,other=r,read(GetTargetTradeMoney),read(GetPlayerTradeMoney)
                break
            end
        end
    end
    if not row then
        s.tradeLine="Check your trade partner. No accepted summon matches."
    elseif not money or other~=0 then
        s.tradeLine="Check both sides of the trade. Agreed fare "..W.Money(row.price).."."
    elseif money~=row.price then
        s.tradeLine="Check the gold amount. Agreed fare "..W.Money(row.price).."."
    else
        s.tradeLine="Fare matches "..W.Money(row.price)..". Check the player and items before accepting."
    end
    W.Draw()
end
