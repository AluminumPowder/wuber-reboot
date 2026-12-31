"""Group-test readiness checks. Execute the addon's own Lua and frame callbacks."""
import unittest
from runtime import load
from network import fleet, user, refresh, book, whisper, fire, pop, public_pair, finish

# Test projection only. Coordinates in real use come from Blizzard.
MAP=r"""
function CreateVector2D(x,y)
    return {x=x,y=y,GetXY=function(self) return self.x,self.y end}
end
C_Map.GetWorldPosFromMapPos=function(id,p)
    if id==1415 then return 0,CreateVector2D((p.y-.5)*20000,(p.x-.5)*20000) end
    return 1,CreateVector2D(p.x*10000,p.y*10000)
end
C_Map.GetMapPosFromWorldPos=function(c,p,id)
    if id==1415 and c==0 then return id,CreateVector2D(.5+p.y/20000,.5+p.x/20000) end
    if id==1414 and c==1 then return id,CreateVector2D(p.x/20000,p.y/20000) end
end
function pin(name)
    for _,p in ipairs(W.pins) do if p.shown and p.place==name then return p end end
end
"""
class LiveReadiness(unittest.TestCase):
    def test_every_destination_at_three_zooms_on_both_factions(self):
        for faction,count in [('Horde',112),('Alliance',115)]:
            l=load()
            l.globals().side=faction
            l.globals().total=count
            l.execute(MAP+r"""
                UnitFactionGroup=function() return side end
                Fire("PLAYER_LOGIN"); Open("group")
                local canvas=WorldMapFrame.ScrollContainer.Child
                local checked=0
                for _,scale in ipairs({.8,1,2}) do
                    canvas:SetScale(scale)
                    W.opt.pinSize=scale==.8 and 150 or 100
                    for _,p in ipairs(W.PLACES) do
                        if W.PlaceUsable(p) then
                            W.ui.search:Type(p.name)
                            assert(W.S.place==p.name,p.name)
                            W.ui.map:Click()
                            local b=pin(p.name)
                            assert(b and b:IsVisible(),p.name)
                            for _,v in ipairs(W.pins) do
                                if v.shown and v~=b then
                                    local gap=(v.w+b.w)*.5-.00001
                                    assert(math.abs(b.cx-v.cx)>=gap or math.abs(b.cy-v.cy)>=gap,p.name.."/"..v.place)
                                end
                            end
                            b:Run("OnEnter"); assert(GameTooltip.lines[1]==p.name)
                            b:Run("OnLeave"); b:Click()
                            WorldMapFrame:Hide(); Advance(.5)
                            assert(W.window:IsShown() and W.S.place==p.name and W.S.filter=="" and #sent==0,p.name)
                            local visible=false
                            for _,row in ipairs(W.ui.places) do
                                if row.shown and row.value==p and row.selection.shown then visible=true end
                            end
                            assert(visible,p.name)
                            checked=checked+1
                        end
                    end
                end
                assert(checked==total*3)
            """)
    def test_tidegear_flight_master(self):
        # Adapted from Wuber tests/net/offers_missing_test.lua 95-109.
        for faction in ('Alliance','Horde'):
            l=load()
            l.globals().side=faction
            l.execute(MAP+r"""
                UnitFactionGroup=function() return side end
                local wx,wy=-4375.7,864.8
                W.WorldPos=function() return 0,wx,wy end
                local p=W.PlaceAt(1426,.19,.152)
                if side=="Alliance" then assert(p and p.name=="Tidegear Coast") else assert(not p) end
                wx=wx+260
                assert(not W.PlaceAt(1426,.19,.152))
            """)
    def test_pin_to_paid_ritual_trade_and_review(self):
        r,ws=fleet()
        w=ws[-1]
        r.execute('zone="Booty Bay"')
        r.execute(MAP+r"""
            W.ui.map:Click()
            WorldMapFrame.mapID=1414; Advance(.4)
            local b=pin("Ratchet")
            assert(b and math.abs(b.cx-313.5)<.01)
            b:Click();WorldMapFrame:Hide();Advance(.4)
            assert(W.S.place=="Ratchet" and W.ui.rows[1].value.name=="Vale")
            W.ui.refresh:Click()
            assert(W.S.place=="Ratchet")
        """)
        w.execute("Advance(14)")
        fire(w,r,pop(r,"CHANNEL","Q"))
        whisper(w,r,"D")
        book(w,r)
        w.execute('W.ui.rows[1]:Click(); W.ui.main:Click()')
        whisper(w,r,"A")
        w.execute("""
            Fire("UNIT_SPELLCAST_SENT","player","Rowan","castID",698)
            targetName="Another"
            Fire("UNIT_SPELLCAST_SUCCEEDED","player","castID",698)
            assert(W.S.chosen.cast)
        """)
        r.execute('zone="Ratchet"; Advance(1)')
        whisper(r,w,"L")
        r.execute('tradeName="Vale";mine=11000;theirs=0;Fire("TRADE_SHOW");assert(W.S.tradeLine:find("matches"));Fire("TRADE_CLOSED")')
        w.execute('W.ui.main:Click()')
        whisper(w,r,"F")
        r.execute('assert(W.S.review);W.ui.stars[4]:Click()')
        whisper(r,w,"T")
        w.execute('assert(W.db.rank==1 and W.db.fares==11000 and W.Average()==40)')
    def test_stale_pin_canvas_replacement_and_combat(self):
        r,ws=fleet()
        r.execute(MAP+r"""
            W.ui.map:Click()
            local old=pin("Blackrock Mountain")
            WorldMapFrame.mapID=1413
            W.S.place=nil; old:Click(); assert(not W.S.place)
            local c=CreateFrame("Frame",nil,WorldMapFrame)
            c:SetSize(800,400); WorldMapFrame.ScrollContainer.Child=c
            Advance(.45);local b=pin("Ratchet")
            assert(b and b:GetParent()==c and math.abs(b.cx-501.6)<.01)
            combat=true; b:Click(); assert(not W.S.place)
            WorldMapFrame:Hide(); Advance(.5);assert(not W.window:IsShown())
            combat=false;Fire("PLAYER_REGEN_ENABLED");assert(W.window:IsShown())
            W.opt.mapPins=false;W.ui.map:Click();assert(not W.MapShown())
        """)
    def test_map_failures_and_wrong_continent(self):
        l=load()
        l.execute(MAP+r"""
            assert(not W.BlizzardPos(1413,.1,.2,1415))
            C_Map.GetMapPosFromWorldPos=function() return 123,CreateVector2D(.1,.1) end
            assert(not W.BlizzardPos(1413,.1,.2,1414))
            C_Map.GetMapPosFromWorldPos=function() return 1414,CreateVector2D(-.01,.1) end
            assert(not W.BlizzardPos(1413,.1,.2,1414))
            C_Map.GetMapPosFromWorldPos=function() error("unavailable") end
            assert(not W.BlizzardPos(1413,.1,.2,1414))
            Open("group");C_Map.OpenWorldMap=function() error("refused") end
            W.ui.map:Click();assert(W.window:IsShown() and not W.returnToList)
        """)
    def test_gamepad_does_not_open_world_map(self):
        l=load()
        l.execute("""
            Enum={InputDeviceInterfaceType={Gamepad=3}}
            C_InputInterfaceStyle={GetCurrentStyle=function() return 3 end}
            Open("group");W.ui.map:Click();assert(not W.MapShown() and W.window:IsShown())
        """)
    def test_flight_master_detection_in_world(self):
        l=load()
        l.execute(MAP+"""
            UnitFactionGroup=function() return "Alliance" end
            C_Map.GetBestMapForUnit=function() return 1415 end
            C_Map.GetPlayerMapPosition=function() return CreateVector2D(.5+864.8/20000,.5-4375.7/20000) end
            zone=""; Open("serve"); assert(W.Here().name=="Tidegear Coast")
            W.ui.share:Click(); assert(W.S.live.place=="Tidegear Coast")
        """)
    def test_offline_and_dead_assistants(self):
        for setup in ('UnitIsConnected=function(u) return u~="party2" end',
                      'UnitIsDeadOrGhost=function(u) return u=="party1" end',
                      'UnitIsDeadOrGhost=function(u) return u=="player" end'):
            w=user("Ash","Ratchet")
            w.execute(setup)
            r=user("Rider")
            fire(w,r,pop(r,"CHANNEL","Q"))
            w.execute('Advance(1);assert(#sent==0 and W.Controls.network.text=="Paused")')
    def test_delayed_withdrawal_and_cancel(self):
        r,w=user("Traveler"),user("Ash","Ratchet")
        fire(w,r,pop(r,"CHANNEL","Q"))
        delayed=pop(w,"WHISPER","D")
        w.execute("W.ui.stop:Click()")
        fire(r,w,pop(w,"CHANNEL","X"))
        fire(r,w,delayed)
        r.execute("assert(#W.List()==0); Advance(14)")
        w.execute("Advance(14); W.ui.share:Click()")
        refresh(r,[w])
        r.execute("W.ui.rows[1]:Click(); W.ui.main:Click(); W.ui.main:Click()")
        delayed=pop(r,"WHISPER","R")
        whisper(r,w,"C"); fire(w,r,delayed)
        w.execute("assert(#W.S.queue==0)")
    def test_reconnect_after_channel_loss(self):
        w=user("Ash","Ratchet")
        w.execute("""
            joined=false;Advance(1);assert(not W.S.live and W.ui.refresh:IsVisible())
            W.ui.refresh:Click();Advance(1);assert(joined and not W.S.live and not W.ui.refresh:IsVisible())
            W.ui.find:Click();assert(#sent==1)
        """)
    def test_transient_send_failure_preserves_booking(self):
        w,r=public_pair()
        w.execute("""
            local send=C_ChatInfo.SendAddonMessage
            C_ChatInfo.SendAddonMessage=function() return true,nil,3 end
            W.ui.main:Click();assert(not W.S.chosen.accepted and W.S.note:find("Wait"))
            C_ChatInfo.SendAddonMessage=send
            W.ui.main:Click()
        """)
        whisper(w,r,"A")
        r.execute("assert(W.S.ride.accepted)")
    def test_actual_spellbook_fallback(self):
        l=load()
        l.execute("""
            Open("serve");C_SpellBook=nil;IsPlayerSpell=nil
            W.ui.share:Click();assert(not W.S.live)
            C_Spell={GetSpellName=function(id) return "Ritual" end,GetSpellInfo=function(s) if s=="Ritual" then return {} end end}
            W.ui.share:Click();assert(W.S.live)
        """)
    def test_retarget_mismatched_cast_id(self):
        w,r=public_pair()
        w.execute("""
            W.ui.main:Click(); targetName="Brunna"
            Fire("UNIT_SPELLCAST_SENT","player","Brunna","before",698)
            Fire("UNIT_SPELLCAST_SUCCEEDED","player","after",698)
            assert(not W.S.chosen.cast)
        """)
    def test_rating_retry_and_expiry(self):
        w,r=public_pair()
        finish(w,r,False,False)
        r.execute("""
            sendError=3;W.ui.stars[3]:Click()
            assert(W.S.review and W.Controls.status.text:find("Wait") and #sent==0)
            sendError=nil;Advance(181);assert(not W.S.review)
        """)
        w.execute("Advance(181);assert(not next(W.S.completedRides))")
    def test_saved_search_selects_destination(self):
        l=load()
        l.execute("""
            WuberRebootDB={prefs={rememberSearch=true,search="brm"}}
            Fire("PLAYER_LOGIN");Open();assert(W.S.place=="Blackrock Mountain")
        """)
