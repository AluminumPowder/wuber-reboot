"""Integration checks run the packaged UI callbacks and Lua network handlers."""
import unittest
from pathlib import Path
from runtime import load

def client(init=""):
    l=load()
    l.execute(init)
    return l

def pair(mode="PARTY"):
    warlock=client('Open(); W.ui.serve:Click()')
    rider=client('player="Brunna"; class="MAGE"; party={"Ashveil","Mistleaf"}; Open()')
    for l in [warlock,rider]:
        if mode=="GUILD": l.execute('W.ui.scope:Click()')
        if mode=="RAID": l.execute('raid=true')
    return warlock,rider

def deliver(src,dst,route):
    count=src.eval('#sent')
    assert count==1, count
    packet=src.eval('table.remove(sent,1)')
    assert packet[3]==route, packet[3]
    if route=="WHISPER": assert packet[4]==dst.eval("player")
    else: assert packet[4] is None
    assert dst.eval('#sent')==0
    dst.globals().Fire('CHAT_MSG_ADDON',packet[1],packet[2],packet[3],src.eval('player'))
    assert dst.eval('#sent')==0, "message handler sent a reply without user input"
    return packet[2]

def request(mode="PARTY"):
    w,r=pair(mode)
    w.execute('W.ui.share:Click(); assert(W.S.live.price==0)')
    deliver(w,r,mode)
    r.execute('assert(W.S.place=="Ratchet"); W.ui.rows[1]:Click(); W.ui.main:Click()')
    deliver(r,w,"WHISPER")
    w.execute('assert(#W.S.queue==1); W.ui.rows[1]:Click()')
    return w,r

class Prototype(unittest.TestCase):
    def test_party_full_roundtrip(self):
        w,r=request()
        w.execute('W.ui.main:Click(); assert(W.S.chosen.accepted)')
        deliver(w,r,"WHISPER")
        r.execute('assert(W.S.ride.accepted)')
        w.execute('W.ui.main:Click(); assert(#W.S.queue==0 and W.S.completed==1)')
        deliver(w,r,"WHISPER")
        r.execute('assert(not W.S.ride)')
        w.execute('W.ui.stop:Click()')
        deliver(w,r,"PARTY")
        r.execute('assert(#W.List()==0 and not W.S.selected)')
    def test_raid_cancel(self):
        w,r=request("RAID")
        r.execute('W.ui.main:Click(); assert(not W.S.ride)')
        deliver(r,w,"WHISPER")
        w.execute('assert(#W.S.queue==0 and not W.S.chosen)')
    def test_guild_decline(self):
        w,r=request("GUILD")
        w.execute('W.ui.decline:Click()')
        deliver(w,r,"WHISPER")
        r.execute('assert(not W.S.ride and W.S.note=="Request declined.")')
    def test_group_only_by_default(self):
        w,r=pair()
        w.execute('W.ui.scope:Click(); W.ui.share:Click()')
        deliver(w,r,"GUILD")
        r.execute('assert(#W.List()==0)')
    def test_public_boundary(self):
        client('''
            Open("demo"); W.ui.serve:Click()
            for _,text in ipairs({"", "free","-1","nan","1e9","67s","99s 99c",".9999","0"}) do
                W.ui.price:Type(text); W.ui.share:Click()
                assert(not W.S.live and W.S.note:find("Minimum"))
            end
            for _,n in ipairs({10000,10001,12500,100000}) do
                W.ui.price:Type(W.Money(n)); W.ui.share:Click()
                assert(W.S.live.price==n); W.ui.stop:Click(); Advance(6)
            end
            assert(#sent==0)
        ''')
    def test_public_invalid_offer_and_rerank(self):
        client('''
            Open("demo")
            W.S.offers.ashveil.price=9999
            assert(#W.List(W.S.place)==3 and not W.Request())
            W.S.offers.ashveil.price=20000
            assert(W.List(W.S.place)[1].name=="Voidroot")
            W.S.offers.ashveil.price=10000
            assert(W.List(W.S.place)[1].name=="Ashveil")
            W.Draw(); W.ui.rows[1]:Click(); assert(W.S.selected.name=="Ashveil")
            W.S.offers.ashveil.price=12500
            assert(not W.Request() and not W.S.selected)
            W.ui.rows[1]:Click(); W.S.offers.ashveil=nil
            assert(not W.Request())
        ''')
    def test_demo_no_traffic(self):
        client('''
            Open("demo"); W.ui.main:Click(); assert(W.S.ride.accepted)
            W.ui.serve:Click(); W.ui.share:Click()
            Advance(181); assert(not W.S.live and #sent==0)
            W.ui.mode:Click(); assert(not W.S.demo and #W.S.queue==0 and #W.List()==0)
            Open("off"); assert(not W.S.listening and not W.window:IsShown())
        ''')
    def test_catalog_and_search(self):
        client('''
            Open("demo")
            assert(#W.PLACES==138)
            for _,p in ipairs(W.PLACES) do
                assert(W.ByName[p.name]==p)
                if W.PlaceUsable(p) then assert(#W.SearchPlaces(p.name,200)>0,p.name) end
            end
            W.ui.search:Type("BrM"); assert(W.S.place=="Blackrock Mountain")
            W.ui.search:Type("ratche"); assert(W.S.place=="Ratchet")
            W.ui.search:Type("zzzzzzzz"); assert(not W.S.place and not W.ui.main.enabled)
            W.ui.search.ClearButton:Click(); assert(W.S.filter=="" and W.S.places>80)
            W.ui.places[1]:GetParent():Run("OnMouseWheel",-1)
            assert(W.S.offset==1)
            W.ui.places[1]:Click(); assert(W.S.place=="Booty Bay")
        ''')
    def test_native_controls(self):
        client('''
            Open(); assert(W.window.template=="PortraitFrameTemplate")
            assert(W.ui.find.selected and not W.ui.serve.selected)
            assert(W.ui.main.template=="UIPanelButtonTemplate" and not W.ui.main.enabled)
            W.ui.main:Click(); assert(#sent==0)
            W.ui.scope:Click(); assert(W.ui.scope.checked)
            W.ui.mode:Click(); assert(W.S.demo and W.ui.mode.checked)
            W.ui.serve:Click(); assert(W.ui.serve.selected and not W.ui.find.selected)
            W.ui.find:Click(); W.ui.search:Type("brm")
            W.window.CloseButton:Click(); assert(not W.window.shown)
            Open(); assert(W.ui.search.text=="brm" and W.ui.find.selected)
            W.ui.mode:Click(); assert(not W.S.demo and W.ui.search.text=="")
        ''')
    def test_coin_markup_and_tooltips(self):
        client('''
            Open("demo")
            assert(W.ui.rows[1].cost.text:find("GoldIcon"))
            assert(W.ui.rows[2].cost.text:find("SilverIcon"))
            W.ui.map:Run("OnEnter")
            assert(GameTooltip.shown and GameTooltip.lines[1]=="World Map")
            W.ui.map:Run("OnLeave"); assert(not GameTooltip.shown and #sent==0)
        ''')
    def test_native_map_and_zoom(self):
        client('''
            Open("demo"); W.ui.map:Click()
            assert(WorldMapFrame.mapID==1428 and not W.window:IsShown())
            WorldMapFrame.mapID=1413; Advance(.5)
            local pin
            for _,b in ipairs(W.pins) do if b.shown and b.place=="Ratchet" then pin=b end end
            assert(pin and math.abs(pin.x+pin.w/2-627)<.001)
            local canvas=WorldMapFrame.ScrollContainer.Child
            canvas:SetSize(2000,1400);canvas:SetScale(2); Advance(.5)
            assert(math.abs(pin.x+pin.w/2-1254)<.001 and pin.w==14.5)
            pin:Click();WorldMapFrame:Hide(); Advance(.5)
            assert(W.S.place=="Ratchet" and not W.S.ride and W.window:IsShown())
            assert(W.ui.rows[1].value.name=="Vale")
            combat=true; W.ui.map:Click(); assert(not W.MapShown())
        ''')
    def test_map_unavailable(self):
        client('Open(); C_Map=nil; WorldMapFrame=nil; W.ui.map:Click(); assert(W.window:IsShown()); assert(W.Here().name=="Ratchet")')
    def test_location_by_position(self):
        client('''
            C_Map.GetBestMapForUnit=function() return 1413 end
            C_Map.GetPlayerMapPosition=function() return {x=.627,y=.370} end
            zone=""; Open(); assert(W.Here().name=="Ratchet",W.Here().name)
        ''')
    def test_no_send_until_click(self):
        client('''
            Advance(3600); assert(not registered)
            Open(); Advance(3600); W.ui.serve:Click(); assert(#sent==0)
            W.ui.share:Click(); Advance(3600); assert(#sent==1 and not W.S.live)
        ''')
    def test_unknown_or_paid_messages(self):
        client('''
            Open()
            local function offer(amount,who,route)
                Fire("CHAT_MSG_ADDON",W.PREFIX,"D~1~abcdef~Ratchet~"..amount.."~0",route or "PARTY",who or "Brunna")
            end
            for _,v in ipairs({"1","9999","10000","-1","nan","1e5",string.rep("0",241)}) do offer(v) end
            offer("0","Outsider"); offer("0","Brunna","CHANNEL"); offer("0","Brunna","WHISPER")
            Fire("CHAT_MSG_ADDON","WUBER","D~1~abcdef~Ratchet~0~0","PARTY","Brunna")
            assert(#W.List()==0 and #sent==0)
            offer("0"); assert(#W.List()==1)
            W.ui.rows[1]:Click(); party={"Mistleaf"}; W.ui.main:Click(); assert(#sent==0)
        ''')
    def test_no_price_on_live_wire(self):
        client('Open(); assert(W.Share("5g")); assert(sent[1][2]:match("~Ratchet~0~0$"))')
    def test_replay_and_wrong_sender(self):
        w,r=request()
        w.execute('''
            local v=W.S.queue[1]
            local text=W.Encode("R",W.S.live.id,v.id,0,"Ratchet")
            Fire("CHAT_MSG_ADDON",W.PREFIX,text,"WHISPER","Brunna")
            Fire("CHAT_MSG_ADDON",W.PREFIX,W.Encode("C",v.id),"WHISPER","Mistleaf")
            assert(#W.S.queue==1 and #sent==0)
            W.ui.decline:Click()
            Fire("CHAT_MSG_ADDON",W.PREFIX,text,"WHISPER","Brunna")
            assert(#W.S.queue==0)
        ''')
        r.execute('''
            Fire("CHAT_MSG_ADDON",W.PREFIX,W.Encode("A",W.S.ride.id),"WHISPER","Mistleaf")
            assert(not W.S.ride.accepted)
        ''')
    def test_stale_listing(self):
        w,r=pair()
        w.execute("W.ui.share:Click()"); deliver(w,r,"PARTY")
        r.execute("W.ui.rows[1]:Click()")
        w.execute("Advance(6); W.ui.share:Click()"); deliver(w,r,"PARTY")
        r.execute("assert(not W.S.selected and not W.ui.main.enabled); Advance(181); assert(#W.List()==0)")
    def test_expiry_and_mode_lock(self):
        w,r=request()
        for l in (w,r):
            l.execute('Open("demo"); assert(not W.S.demo); Advance(181); assert(not W.S.live and not W.S.ride and #W.S.queue==0 and #sent==0)')
    def test_requirements_and_send_failures(self):
        client('''
            Open(); W.ui.serve:Click()
            class="MAGE"; assert(not W.Share()); class="WARLOCK"
            untrained=true; assert(not W.Share()); untrained=false
            shards=0; assert(not W.Share()); shards=2
            combat=true; assert(not W.Share()); combat=false
            sendError=3; assert(not W.Share()); sendError=nil
            party={"Brunna"}; assert(not W.Share()); party={}
            assert(not W.Share() and #sent==0 and not W.S.live)
        ''')
    def test_serialization_and_names(self):
        client('''
            assert(W.Key("Ana-Smith")==W.Key("Ana Smith-CAMWOWEU4Realm7"))
            assert(not W.Decode("D~9~abcdef"))
            assert(#W.Encode("D",string.rep("a",500))<=240)
            for n=0,100000,37 do assert(W.ParseMoney(W.Money(n+1))==n+1) end
        ''')
    def test_map_catalog(self):
        client('''
            Open("demo")
            local maps,placed={},0
            for _,p in ipairs(W.PLACES) do
                local m=p.at and p.at[1] or p.mapID
                if m and W.PlaceUsable(p) then
                    C_Map.OpenWorldMap(m); W.PaintPins()
                    local found=false
                    for _,b in ipairs(W.pins) do
                        if b.shown and b.place==p.name then found=true break end
                    end
                    assert(found,p.name)
                    placed=placed+1
                end
            end
            assert(placed>100)
        ''')
    def test_queue_bounds_and_pagination(self):
        client('''
            Open(); W.ui.serve:Click(); W.ui.share:Click()
            for i=1,12 do
                local sender="Guest"..i
                party[#party+1]=sender
                Fire("CHAT_MSG_ADDON",W.PREFIX,W.Encode("R",W.S.live.id,"ABCDEF",0,"Ratchet"),"WHISPER",sender)
            end
            assert(#sent==1 and #W.S.queue==10)
            W.ui.rows[1]:GetParent():Run("OnMouseWheel",-8)
            W.ui.rows[5]:Click()
            assert(W.S.chosen.name=="Guest10")
            Advance(181)
            assert(W.S.first==0 and not W.S.chosen)
        ''')
    def test_no_legacy_endpoints(self):
        p=Path("WuberReboot")
        code="\n".join(f.read_text(encoding="utf8") for f in p.glob("*.lua"))
        for token in ("SendChatMessage","AcceptTrade","SetTradeMoney","JoinChannelByName","InviteUnit","RunMacro","CastSpell","loadstring","https://","WuberDB","IsCreator","StarterFounders"):
            self.assertNotIn(token,code)
        self.assertEqual(code.count("C_ChatInfo.SendAddonMessage"),1)
        self.assertNotIn("SavedVariables",(p/"WuberReboot.toc").read_text())

if __name__=="__main__":
    unittest.main(verbosity=2)
