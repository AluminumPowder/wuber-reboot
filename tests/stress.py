"""Repeated public sessions and UI wiring checks on independent Lua clients."""
import unittest
from pathlib import Path
import re
from runtime import load
from network import user, refresh, fire, pop, whisper, finish, book, public_pair

class Stress(unittest.TestCase):
    def test_long_shift(self):
        w=user("Ember","Blackrock Mountain","1g 25s")
        r=user("Fern")
        w.execute("W.opt.shift=60")
        for i in range(510):
            if i:
                w.execute("Advance(13)")
                r.execute('zone="Ratchet"; Advance(13)')
            if not w.eval("W.S.live"):
                w.execute("W.ui.share:Click();assert(W.S.live)")
            refresh(r,[w])
            pkt=book(w,r)
            fire(w,r,pkt)
            w.execute("assert(#W.S.queue==1)")
            finish(w,r)
            r.execute(f'W.ui.stars[{1+i%5}]:Click()')
            rating=whisper(r,w,"T")
            fire(w,r,rating)
            w.execute("assert(not next(W.S.completedRides) and #W.S.queue==0 and #sent==0)")
            r.execute("assert(not W.S.ride and not W.S.review and #sent==0)")
        w.execute("""
            assert(W.db.driven==510 and W.db.fares==6375000)
            assert(W.db.rank==1 and #W.db.trips==100)
            local avg,n=W.Average();assert(n==500 and avg==30)
        """)
        r.execute('assert(W.db.spent==6375000 and W.db.rides==510 and #W.db.trips==100)')
    def test_saturated_lookup_queue_and_recovery(self):
        w=user("Ash","Blackrock Mountain")
        riders=[user("Rider"+str(i)) for i in range(40)]
        for r in riders:
            q=pop(r,"CHANNEL","Q")
            for _ in range(3): fire(w,r,q)
        w.execute("assert(#sent==1 and #W.S.live.pending==16)")
        for i,r in enumerate(riders[:17]):
            if i: w.execute("Advance(.45)")
            r.execute(f"Advance({i*.45})")
            whisper(w,r,"D")
            r.execute("assert(#W.List()==1)")
        w.execute("assert(#sent==0 and #W.S.live.pending==0)")
        for r in riders[17:]:
            r.execute("Advance(14); assert(#W.List()==0)")
            w.execute("Advance(.45)")
            refresh(r,[w])
        for r in riders[:17]: book(w,r)
        w.execute("assert(#W.S.queue==10);Advance(181);assert(#W.S.queue==0)")
    def test_within_same_location(self):
        w,r=public_pair()
        w.execute("W.ui.main:Click()")
        whisper(w,r,"A")
        r.execute('Advance(1);assert(not W.S.ride.reported and #sent==0)')
        w.execute('targetName="Brunna";Fire("UNIT_SPELLCAST_SUCCEEDED","player","Cast",698);W.ui.main:Click();assert(W.db.rank==0)')
        whisper(w,r,"F")
    def test_minimap_and_all_options(self):
        l=load()
        l.execute("""
            Fire("PLAYER_LOGIN")
            assert(W.ui.mini:IsVisible() and not W.window:IsShown() and #sent==0)
            W.ui.mini:Run("OnClick","RightButton")
            assert(W.S.tab=="settings" and not joined)
            local count=0
            for section,button in ipairs(W.ui.sections) do
                button:Click()
                for key,o in pairs(W.ui.options) do
                    assert(o.row:IsVisible()==(section==o.section))
                    if section==o.section then
                        count=count+1
                        local val=W.opt[key]
                        if o.toggle then
                            o.toggle:Click();assert(W.opt[key]~=val,key)
                            if key=="minimap" then assert(not W.ui.mini:IsShown()) end
                            o.toggle:Click()
                        else
                            o.next:Click();assert(W.opt[key]~=val,key);o.prev:Click()
                        end
                        assert(W.opt[key]==val,key)
                    end
                end
            end
            assert(count==38 and #sent==0,count)
            W.ui.mini:Run("OnClick","LeftButton");assert(not W.window:IsShown())
            W.ui.mini:Run("OnClick","LeftButton");assert(W.window:IsShown() and #sent==1)
        """)
    def test_tab_resize_on_reopen(self):
        l=load()
        l.execute("""
            Open("profile")
            for k,width in pairs({find=133,serve=116,profile=100,history=94,medals=102,settings=117}) do
                local b=W.ui[k]
                b:Hide();b:Show();assert(b.w==width,k)
                b:Run("OnEvent","DISPLAY_SIZE_CHANGED");assert(b.w==width,k)
            end
        """)
    def test_registration_outcomes(self):
        for code in range(4):
            l=load()
            l.globals().code=code
            l.execute("""
                local register=C_ChatInfo.RegisterAddonMessagePrefix
                C_ChatInfo.RegisterAddonMessagePrefix=function(prefix)
                    if code<=1 then registered=prefix end
                    return code
                end
                Open()
                if code<=1 then assert(joined and #sent==1)
                else
                    assert(not joined and #sent==0 and not W.S.listening)
                    C_ChatInfo.RegisterAddonMessagePrefix=register
                    W.ui.refresh:Click();assert(joined and #sent==1)
                end
            """)
    def test_private_status_no_send(self):
        l=load()
        l.execute("""
            DEFAULT_CHAT_FRAME={AddMessage=function(self,text) msg=text end}
            Open("status");assert(msg:find("off") and not joined and #sent==0)
            Open();Open("status");assert(msg:find("PUBLIC") and not msg:find(player) and #sent==1)
        """)
    def test_channel_loss_cooldown_and_long_frame(self):
        r=user("Birch")
        r.execute("""
            Advance(11);assert(not W.ui.refresh.enabled)
            Advance(15);assert(W.ui.refresh.enabled)
            W.ui.refresh:Click();assert(#sent==2)
            joined=false;Advance(1);assert(not W.S.lookup and W.ui.refresh.enabled)
            W.ui.refresh:Click();Advance(2);assert(joined and #sent==3)
        """)
    def test_many_offers_and_last_page(self):
        r=user("Fox")
        r.execute("""
            for i=1,110 do
                local t=W.Encode("D","ABCDEF","Ratchet",10000+i,0,W.S.lookup,"ZZZZZZ",60)
                Fire("CHAT_MSG_ADDON",W.PREFIX,t,"WHISPER","Guest"..i)
            end
            assert(#W.List()==100)
            W.ui.rows[1]:GetParent():Run("OnMouseWheel",-100)
            W.ui.rows[5]:Click()
            assert(W.S.selected.name=="Guest100" and W.ui.star:IsVisible())
            W.ui.star:Click();assert(W.db.favs.guest100)
            W.ui.block:Click();assert(W.db.hidden.guest100 and not W.S.selected)
            Advance(61);assert(#W.List()==0 and not W.ui.main.enabled)
        """)
    def test_filters_and_note_visibility(self):
        r,w=user("Fawn"),user("Cedar","Ratchet")
        w.execute('W.opt.shareRank=false;W.opt.shareNotes=true;W.opt.driverNote="By the dock";W.db.rank=100')
        refresh(r,[w])
        r.execute("""
            local v=W.List()[1];assert(not v.rank and v.votes==0 and v.note=="By the dock")
            W.ui.rows[1]:Run("OnEnter");assert(GameTooltip.lines[2]=="By the dock")
            W.ui.settings:Click();W.ui.options.showNotes.toggle:Click()
            W.ui.find:Click();W.ui.rows[1]:Run("OnEnter");assert(GameTooltip.lines[2]~="By the dock")
        """)
    def test_public_channel_restrictions(self):
        for code in (1,2,3,4,5,6,7,8,9,10,11,12):
            w,r=public_pair()
            w.globals().sendError=code
            w.execute("W.ui.main:Click();assert(not W.S.chosen.accepted and #sent==0)")
    def test_repeated_offline_cycles(self):
        l=load()
        l.execute("""
            Fire("PLAYER_LOGIN")
            for i=1,100 do
                Open("public");assert(joined and #sent==i)
                W.ui.map:Click();Open("off");WorldMapFrame:Hide();Advance(15)
                assert(not joined and not W.window:IsShown() and not W.S.listening)
                for _,p in ipairs(W.pins) do assert(not p.shown) end
            end
            assert(#W.pins<20)
        """)
    def test_private_reopen_and_restore(self):
        for arg,scope in (("group","PARTY"),("guild","GUILD")):
            l=load()
            l.globals().arg=arg
            l.globals().scope=scope
            l.execute("""
                Open(arg);W.window.CloseButton:Click();Open()
                assert(W.S.scope==scope and not joined and #sent==0)
                W.ui.settings:Click();W.ui.options.rememberSearch.toggle:Click()
                W.ui.find:Click();W.ui.search:Type("brm");Open("off");Open(arg)
                assert(W.S.place=="Blackrock Mountain" and W.S.filter=="brm")
            """)
    def test_saved_invalid_options_and_actions(self):
        l=load()
        l.execute("""
            WuberRebootDB={prefs={scale=-5,cap=55,shift=0,driverSounds="bad",minimap="bad"}}
            Fire("PLAYER_LOGIN");Open("settings")
            assert(W.opt.scale==100 and W.opt.cap==10 and W.opt.shift==15 and W.opt.minimap)
            W.ui.options.confirm.toggle:Click()
            W.ui.sections[6]:Click()
            W.db.trips={{place="Ratchet",role="Rode",name="Ash",price=10000}}
            W.db.favs.ash=true; W.db.hidden.fen=true
            local actions={}
            local function walk(p)
                if p.action then actions[p.action]=p end
                for _,v in ipairs(p.children) do walk(v) end
            end
            walk(W.window)
            for _,key in ipairs({"favs","hidden","trips","prefs","pos"}) do
                local b=actions[key]
                b:Click(); assert(b.text=="Click again to confirm");b:Click()
            end
            assert(not next(W.db.trips) and not next(W.db.hidden) and not next(W.db.favs))
            assert(not W.opt.confirm and not joined and #sent==0)
        """)
    def test_closed_and_afk_responder(self):
        w=user("Ash","Ratchet")
        w.execute("W.opt.onlyWhenOpened=true; W.window:Hide()")
        r=user("Rider")
        fire(w,r,pop(r,"CHANNEL","Q")); w.execute("assert(#sent==0);W.window:Show();UnitIsAFK=function() return true end")
        r.execute("Advance(13);W.ui.refresh:Click()")
        fire(w,r,pop(r,"CHANNEL","Q")); w.execute("assert(#sent==0);UnitIsAFK=nil;W.opt.minShards=15")
        r.execute("Advance(13);W.ui.refresh:Click()")
        fire(w,r,pop(r,"CHANNEL","Q")); w.execute("assert(#sent==0);shards=15")
        r.execute("Advance(13)"); refresh(r,[w])
    def test_private_history_and_alerts(self):
        w,r=user("Alto","Blackrock Mountain"),user("String")
        w.execute("""
            SOUNDKIT={READY_CHECK=77}
            PlaySound=function(id,channel) heard=id end
            UIErrorsFrame={AddMessage=function(self,msg) alert=msg end}
            FlashClientIcon=function() flashes=(flashes or 0)+1 end
            W.opt.privateNames=true;W.opt.alertWindow=true;W.window:Hide()
        """)
        refresh(r,[w]);book(w,r)
        w.execute('assert(heard==77 and flashes==1 and not alert:find("String"));W.window:Show();W.Draw()')
        r.execute("W.opt.privacy=true")
        finish(w,r)
        r.execute('assert(W.db.trips[1].name=="")')
    def test_active_pins_only(self):
        r=user("Guest")
        w=user("Ash","Ratchet")
        refresh(r,[w])
        r.execute("""
            W.ui.settings:Click(); W.ui.sections[3]:Click()
            W.ui.options.offerPinsOnly.toggle:Click()
            W.ui.find:Click();W.ui.map:Click()
            local n=0
            for _,b in ipairs(W.pins) do
                if b.shown then n=n+1;assert(b.place=="Ratchet") end
            end
            assert(n==1)
        """)
    def test_shipping_manifest(self):
        addon=Path("WuberReboot")
        lines=(addon/"WuberReboot.toc").read_text().splitlines()
        listed=[n for n in lines if n.endswith(".lua")]
        self.assertEqual(sorted(listed),sorted(p.name for p in addon.glob("*.lua")))
        self.assertEqual(len(listed),len(set(listed)))
        code="\n".join((addon/p).read_text(encoding="utf8") for p in listed)
        self.assertNotRegex(code,re.compile(r"\b(?:placeholder|todo|fixme|lorem|demo|prototype|chatgpt|simulator|mock)\b",re.I))
        self.assertNotIn("Interface\\\\AddOns\\\\Wuber\\\\",code)
        self.assertTrue((addon/"Art/Gate.tga").is_file())
