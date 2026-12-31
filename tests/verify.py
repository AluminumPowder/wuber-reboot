"""Integration checks run the packaged UI callbacks and Lua network handlers."""
import unittest
from pathlib import Path
from runtime import load
from network import user, refresh, book, whisper, pop, fire, public_pair, fleet

def client(init=""):
    l=load()
    l.execute(init)
    return l

def pair(mode="PARTY"):
    warlock=client('Open("group"); W.ui.serve:Click()')
    rider=client('player="Brunna"; class="MAGE"; party={"Ashveil","Mistleaf"}; Open("group")')
    for l in [warlock,rider]:
        if mode=="GUILD": l.execute('Open("guild")')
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

from network import finish
from readiness import LiveReadiness
from stress import Stress

class Reboot(unittest.TestCase):
    def test_bindings(self):
        import xml.etree.ElementTree as ET
        root=ET.parse("WuberReboot/Bindings.xml").getroot()
        self.assertEqual(len(root),4)
        for node,tab in zip(root,("find","serve","profile","settings")):
            l=load()
            self.assertTrue(l.eval("BINDING_NAME_"+node.attrib["name"]))
            l.execute(node.text)
            self.assertEqual(l.eval("W.S.tab"),tab)
            if tab in ("profile","settings"):
                self.assertFalse(l.eval("joined"))
    def test_crew_guard(self):
        w=client("""
            Open("settings"); W.ui.sections[7]:Click(); W.ui.options.crewOnly.toggle:Click()
            targetName="Stranger"; W.ui.saveCrew[1]:Click(); assert(W.opt.crew1=="")
            targetName=party[1]; W.ui.saveCrew[1]:Click(); W.ui.saveCrew[2]:Click()
            assert(W.opt.crew2==""); targetName=party[2]; W.ui.saveCrew[2]:Click()
            assert(W.CrewPresent()); Open("serve"); W.ui.share:Click(); assert(W.S.live)
            party[1]="Someone"; assert(not W.CrewPresent())
        """)
        r=user("Rider")
        fire(w,r,pop(r,"CHANNEL","Q"))
        w.execute('assert(#sent==0); party[1]="Brunna"; assert(W.CrewPresent())')
        r.execute('Advance(13)')
        refresh(r,[w])
    def test_filtered_offer_limit(self):
        client("""
            Open("public"); W.opt.favoritesOnly=true
            for i=1,120 do
                local msg=W.Encode("D","abcdef","Ratchet",10000,0,W.S.lookup,"abcdef",60)
                Fire("CHAT_MSG_ADDON",W.PREFIX,msg,"WHISPER","Warlock"..i)
            end
            assert(W.OffersFull() and #W.List()==0)
            W.opt.favoritesOnly=false; assert(#W.List()==100)
        """)
    def test_prompt_rating_and_credit(self):
        w,r=user("Ash","Blackrock Mountain"),user("Rider")
        refresh(r,[w]);book(w,r)
        r.execute("W.window:Hide()")
        finish(w,r)
        w.execute('assert(W.db.rank==1 and W.db.driven==1 and #W.db.rated==0)')
        r.execute('assert(W.window:IsShown() and W.S.review and W.ui.stars[5]:IsVisible() and #sent==0)')
        r.execute('W.ui.stars[5]:Click(); assert(not W.S.review and W.db.trips[1].stars==5)')
        pkt=pop(r,"WHISPER","T","Ash")
        fire(w,user("Imposter"),pkt)
        w.execute('assert(#W.db.rated==0)')
        valid=pkt[2]
        pkt[2]=valid[:-1]+"6"
        fire(w,r,pkt)
        w.execute('assert(#W.db.rated==0)')
        pkt[2]=valid
        fire(w,r,pkt); fire(w,r,pkt)
        w.execute('assert(#W.db.rated==1 and W.Average()==50 and W.db.medals["First Five Stars"])')
    def test_same_rider_daily_cap(self):
        w=user("Ash","Blackrock Mountain")
        for i in range(3):
            if i==2: w.execute("Advance(86400);W.ui.share:Click()")
            r=user("Rider")
            refresh(r,[w]);book(w,r);finish(w,r)
            r.execute("W.ui.skip:Click(); assert(#sent==0 and not W.S.review)")
            w.execute("Advance(13)")
            self.assertEqual(w.eval("W.db.rank"),1 if i<2 else 2)
    def test_rank_requires_cast_and_arrival(self):
        for flags in [(False,False),(True,False),(False,True)]:
            w,r=user("Ash","Blackrock Mountain"),user("Rider")
            refresh(r,[w]);book(w,r);finish(w,r,*flags)
            w.execute("assert(W.db.rank==0)")
    def test_profiles_and_rank_thresholds(self):
        client("""
            Open("profile")
            assert(#W.RANKS==16 and W.Tier(2)==0 and W.Tier(3)==1 and W.Tier(10)==2 and W.Tier(25)==3)
            for i,v in ipairs(W.RANKS) do assert(W.RankOf(v.at)==i) end
            W.ui.medals:Click(); W.ui.history:Click(); W.ui.settings:Click()
            for i=1,#W.ui.sections do W.ui.sections[i]:Click() end
            assert(not joined and #sent==0)
        """)
    def test_settings_and_persistence(self):
        client("""
            Open("settings"); W.ui.options.confirm.toggle:Click(); W.ui.options.bookMaxGold.next:Click()
            W.ui.sections[2]:Click();W.ui.options.cap.prev:Click()
            W.ui.sections[3]:Click(); W.ui.options.mapPins.toggle:Click()
            W.ui.sections[5]:Click();W.ui.note:Type("near |~ entrance")
            W.db=nil; W.Init()
            assert(W.opt.confirm and W.opt.bookMaxGold==1 and W.opt.cap==9 and not W.opt.mapPins)
            assert(W.opt.driverNote=="near entrance")
        """)
    def test_favorites_block_and_confirm(self):
        r,ws=fleet()
        r.execute("""
            W.ui.star:Click(); assert(W.db.favs.ashveil)
            W.ui.settings:Click(); W.ui.options.favoritesOnly.toggle:Click(); W.ui.options.confirm.toggle:Click()
            W.ui.find:Click(); assert(#W.List()==1)
            W.ui.rows[1]:Click(); W.ui.main:Click(); assert(#sent==0)
            W.ui.main:Click(); assert(#sent==1)
        """)
        b,ws=fleet()
        b.execute('W.ui.block:Click(); assert(W.db.hidden.ashveil and #W.List()==7)')
    def test_rank_never_changes_price_order(self):
        a,b,r=user("Ash","Ratchet"),user("Vale","Ratchet","2g"),user("Customer")
        b.execute('W.db.rank=99999;W.db.rated={5,5,5};W.opt.shareNotes=true;W.opt.driverNote="West gate"')
        refresh(r,[b,a])
        r.execute('assert(W.List()[1].name=="Ash" and W.List()[2].avg==50 and W.List()[2].note=="West gate")')
    def test_rating_optout(self):
        w,r=public_pair()
        r.execute('W.opt.ratings=false;W.opt.history=false')
        finish(w,r,False,False)
        r.execute('assert(not W.S.review and #W.db.trips==0 and #sent==0)')
    def test_party_full_roundtrip(self):
        w,r=request()
        w.execute('W.ui.main:Click(); assert(W.S.chosen.accepted)')
        deliver(w,r,"WHISPER")
        r.execute('assert(W.S.ride.accepted)')
        w.execute('W.ui.main:Click(); assert(#W.S.queue==0 and W.db.driven==1)')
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
        w.execute('Open("guild"); W.ui.share:Click()')
        deliver(w,r,"GUILD")
        r.execute('assert(#W.List()==0)')
    def test_public_boundary(self):
        l=client('Open("serve")')
        for price in ["", "free", "-1","nan","1e9","67s","99s 99c",".9999","0"]:
            l.globals().price=price
            l.execute('W.ui.price:Type(price); W.ui.share:Click(); assert(not W.S.live and W.S.note:find("Minimum"))')
        for amount in [10000,10001,12500,100000]:
            l.globals().n=amount
            l.execute('W.ui.price:Type(W.Money(n)); W.ui.share:Click(); assert(W.S.live.price==n); W.ui.stop:Click(); Advance(6)')
            pop(l,"CHANNEL","X",7)
    def test_public_solo_rider_roundtrip(self):
        w,r=public_pair()
        w.execute('assert(W.S.queue[1].price==12500); W.ui.main:Click()')
        whisper(w,r,"A")
        r.execute('assert(W.S.ride.accepted and W.S.ride.price==12500 and #party==0)')
        w.execute('W.ui.main:Click(); assert(#W.S.queue==0)')
        whisper(w,r,"F")
        r.execute('assert(not W.S.ride and #sent==0)')
    def test_public_trade_is_read_only(self):
        w,r=public_pair()
        w.execute('W.ui.main:Click()')
        whisper(w,r,"A")
        for l,partner,amount in [(r,"Ashveil","mine"),(w,"Brunna","theirs")]:
            l.globals().partner=partner
            l.execute('mine=0; theirs=0; tradeName="Other"; Fire("TRADE_SHOW");assert(W.S.tradeLine:find("partner"));tradeName=partner')
            l.execute(amount+'=12499;Fire("TRADE_MONEY_CHANGED");assert(W.S.tradeLine:find("amount"))')
            l.execute(amount+'=12500;Fire("TRADE_MONEY_CHANGED");assert(W.S.tradeLine:find("matches")); Fire("TRADE_CLOSED"); assert(not W.S.tradeLine and #sent==0)')
        r.execute('assert(W.S.ride.accepted)')
    def test_public_withdraw_and_reprice(self):
        r=user("Rider")
        a,b=user("Ash","Ratchet","2g"),user("Gray","Ratchet","1g 25s")
        refresh(r,[a,b])
        r.execute('assert(W.List()[1].name=="Gray"); W.ui.rows[2]:Click()')
        a.execute('Advance(13);W.ui.price:Type("1g"); W.ui.share:Click()')
        fire(r,a,pop(a,"CHANNEL","X",7))
        r.execute('assert(not W.S.selected and #W.List()==1); Advance(13)')
        b.execute('Advance(13)')
        refresh(r,[b,a])
        r.execute('assert(W.List()[1].name=="Ash" and W.List()[1].price==10000)')
        a.execute('W.ui.stop:Click()')
        fire(r,a,pop(a,"CHANNEL","X",7))
        r.execute('assert(#W.List()==1)')
    def test_invalid_offers_and_wrong_channel(self):
        w,r=user("Ash","Ratchet"),user("Rider")
        r.execute('W.ui.refresh:Click()')
        q=pop(r,"CHANNEL","Q",7)
        for id,name in [(1,"Trade"),(7,"Trade"),(4,None),(None,None)]:
            w.globals().Fire("CHAT_MSG_ADDON",q[1],q[2],q[3],"Rider",None,None,id,name)
        w.execute('assert(#sent==0)')
        fire(w,r,q); fire(w,r,q)
        w.execute('assert(#sent==1)')
        pkt=pop(w,"WHISPER","D")
        ref=pkt[2]
        for i,v in [(4,"9999"),(4,"0"),(4,"1e9"),(5,"100"),(6,"wrong"),(7,""),(8,"500"),(3,"Fake")]:
            fields=ref.split("~")
            fields[i]=v
            pkt[2]="~".join(fields)
            fire(r,w,pkt)
        r.execute("assert(#W.List()==0)")
        pkt[2]=ref
        fire(r,w,pkt)
        r.execute("assert(#W.List()==1); Advance(91); assert(#W.List()==0)")
    def test_public_quote_is_bound(self):
        w,r=user("Ash","Ratchet"),user("Rider")
        refresh(r,[w])
        r.execute('W.ui.rows[1]:Click();W.ui.main:Click()')
        pkt=pop(r,"WHISPER","R")
        orig=pkt[2]
        for i,v in [(4,"9999"),(4,"20000"),(5,"Booty Bay"),(6,"bad")]:
            fields=orig.split("~")
            fields[i]=v
            pkt[2]="~".join(fields);fire(w,r,pkt)
        pkt[2]=orig
        fire(w,user("Another"),pkt)
        w.execute("assert(#W.S.queue==0)")
        fire(w,r,pkt);fire(w,r,pkt)
        w.execute("assert(#W.S.queue==1)")
    def test_stale_public_quote(self):
        w,r=user("Ash","Ratchet"),user("Rider")
        refresh(r,[w])
        w.execute('Advance(6); W.ui.price:Type("2g"); W.ui.share:Click()')
        book(w,r)
        w.execute('assert(#W.S.queue==0)')
    def test_public_channel_cleanup(self):
        client("""
            Open("group"); assert(not joined); refused=true; Open("public");assert(not joined and W.S.scope=="PUBLIC");Open("group")
            refused=nil; delayed=true; Open("public");Advance(9);assert(not W.Public.joining)
            joined=true;Advance(1);assert(W.Public.connected);Open("off")
            assert(not joined and not W.S.listening and not W.window:IsShown())
            joined=true; Open("public");Open("off");assert(joined)
        """)
    def test_public_no_unsolicited_and_timeout(self):
        w=user("Ash","Ratchet")
        w.execute('Advance(901);assert(not W.S.live and #sent==0)')
        r=user("Rider")
        r.execute('assert(#sent==1); Advance(60); assert(#sent==1); W.ui.refresh:Click(); W.ui.refresh:Click(); assert(#sent==2); Advance(12); assert(not W.S.lookup)')
    def test_scope_switch_clears_prices(self):
        w,r=user("Ash","Ratchet"),user("Rider")
        refresh(r,[w])
        r.execute('Open("group");assert(not joined and #W.List()==0 and W.S.scope=="PARTY")')
    def test_concurrent_public_searches(self):
        w=user("Ash","Ratchet")
        riders=[user("Stranger"+str(i)) for i in range(16)]
        for r in riders:
            r.execute("W.ui.refresh:Click()")
            packet=pop(r,"CHANNEL","Q")
            fire(w,r,packet); fire(w,r,packet)
        w.execute("assert(#sent==1 and #W.S.live.pending==15)")
        for i,r in enumerate(riders):
            if i: w.execute("Advance(.42)")
            r.execute("Advance("+str(i*.42)+")")
            whisper(w,r,"D")
            r.execute("assert(#W.List()==1 and #sent==0)")
        w.execute("assert(#sent==0 and #W.S.live.pending==0)")
    def test_queued_queries_cancel_on_stop(self):
        w=user("Ash","Ratchet")
        for name in ["Rider","Other"]:
            r=user(name)
            r.execute("W.ui.refresh:Click()")
            fire(w,r,pop(r,"CHANNEL","Q"))
        w.execute("W.ui.stop:Click(); Advance(1); assert(#sent==2 and not W.S.live)")
        pop(w,"WHISPER","D","Rider");pop(w,"CHANNEL","X")
    def test_closed_and_moved_warlocks(self):
        for change in ["zone='Booty Bay'","shards=0","combat=true","party={}","untrained=true","W.window:Hide(); Advance(901)"]:
            w=user("Ash","Ratchet")
            w.execute(change)
            r=user("Rider")
            r.execute("W.ui.refresh:Click()")
            fire(w,r,pop(r,"CHANNEL","Q"))
            w.execute("assert(#sent==0)")
    def test_current_booking_retains_original_fare(self):
        w,r=public_pair()
        w.execute('Advance(6); W.ui.price:Type("2g"); W.ui.share:Click(); assert(W.S.live.price==20000 and W.S.queue[1].price==12500)')
        fire(r,w,pop(w,"CHANNEL","X"))
        w.execute("W.ui.main:Click()");whisper(w,r,"A")
        r.execute("assert(W.S.ride.accepted and W.S.ride.price==12500)")
    def test_public_default_delayed_join(self):
        client("""
            assert(not joined and #sent==0)
            delayed=true;Open();assert(W.S.scope=="PUBLIC" and #sent==0)
            joined=true;Advance(1);assert(#sent==1 and sent[1][2]:match("^Q~"))
            Advance(60);assert(#sent==1)
            Open("off");assert(not joined)
        """)
    def test_public_queue_cancel(self):
        w,r=public_pair()
        r.execute("W.ui.main:Click()")
        whisper(r,w,"C")
        w.execute("assert(#W.S.queue==0)")
    def test_catalog_and_search(self):
        l,_=fleet()
        l.execute('''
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
            Open("group"); assert(W.window.template=="PortraitFrameTemplate")
            assert(W.ui.find.selected and not W.ui.serve.selected)
            assert(W.ui.main.template=="UIPanelButtonTemplate" and not W.ui.main.enabled)
            W.ui.main:Click(); assert(#sent==0)
            Open("guild"); assert(W.S.scope=="GUILD")
            Open("public"); assert(W.S.scope=="PUBLIC" and not W.ui.public and not W.ui.scope)
            W.ui.serve:Click(); assert(W.ui.serve.selected and not W.ui.find.selected)
            W.ui.find:Click(); W.ui.search:Type("brm")
            W.window.CloseButton:Click(); assert(not W.window.shown)
            Open("group"); assert(W.ui.search.text=="brm" and W.ui.find.selected)
            Open("group"); assert(W.S.scope=="PARTY")
        ''')
    def test_coin_markup_and_tooltips(self):
        l,_=fleet()
        l.execute('''
            assert(W.ui.rows[1].cost.text:find("GoldIcon"))
            assert(W.ui.rows[2].cost.text:find("SilverIcon"))
            W.ui.map:Run("OnEnter")
            assert(GameTooltip.shown and GameTooltip.lines[1]=="World Map")
            W.ui.map:Run("OnLeave"); assert(not GameTooltip.shown and #sent==0)
        ''')
    def test_native_map_and_zoom(self):
        l,_=fleet()
        l.execute('''
            W.ui.map:Click()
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
        client('Open("group"); C_Map=nil; WorldMapFrame=nil; W.ui.map:Click(); assert(W.window:IsShown()); assert(W.Here().name=="Ratchet")')
    def test_location_by_position(self):
        client('''
            C_Map.GetBestMapForUnit=function() return 1413 end
            C_Map.GetPlayerMapPosition=function() return {x=.627,y=.370} end
            zone=""; Open("group"); assert(W.Here().name=="Ratchet",W.Here().name)
        ''')
    def test_no_send_until_click(self):
        client('''
            Advance(3600); assert(not registered)
            Open("group"); Advance(3600); W.ui.serve:Click(); assert(#sent==0)
            W.ui.share:Click(); Advance(3600); assert(#sent==1 and not W.S.live)
        ''')
    def test_unknown_or_paid_messages(self):
        client('''
            Open("group")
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
    def test_group_shares_are_free(self):
        client('Open("group"); assert(W.Share("5g")); assert(sent[1][2]:match("~Ratchet~0~0$"))')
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
            l.execute('Open("public"); assert(W.S.scope=="PARTY"); Advance(181); assert(not W.S.live and not W.S.ride and #W.S.queue==0 and #sent==0)')
    def test_requirements_and_send_failures(self):
        client('''
            Open("group"); W.ui.serve:Click()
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
            Open("group")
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
            Open("group"); W.ui.serve:Click(); W.ui.share:Click()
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
        for token in ("SendChatMessage","AcceptTrade","SetTradeMoney","JoinChannelByName","InviteUnit","RunMacro","CastSpell","loadstring","https://","WuberDB","IsCreator","StarterFounders","Ashveil","Demo","WRB_TEST"):
            self.assertNotIn(token,code)
        self.assertEqual(code.count("C_ChatInfo.SendAddonMessage"),1)
        self.assertIn("SavedVariablesPerCharacter: WuberRebootDB",(p/"WuberReboot.toc").read_text())

if __name__=="__main__":
    unittest.main(verbosity=2)
