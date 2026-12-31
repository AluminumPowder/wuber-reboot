"""A virtual realm. Route only the wire packets produced by each independent Lua client."""
from runtime import load

def user(name,location=None,fare="1g"):
    l=load()
    l.globals().player=name
    if location is not None:
        l.globals().zone=location
        l.globals().initial=fare
        l.execute('party={"Assistant One","Assistant Two"}; Open("serve"); W.ui.price:Type(initial); W.ui.share:Click();assert(W.S.live,W.S.note)')
    else:
        l.execute('party={}; class="MAGE"; Open()')
    return l

def pop(src,route,kind,target=None):
    pkt=src.eval("table.remove(sent,1)")
    assert pkt and pkt[3]==route and pkt[2].startswith(kind+"~1~"),(kind,route,pkt and pkt[2])
    if target is not None: assert pkt[4]==target
    return pkt

def fire(dst,src,pkt):
    channel=pkt[3]=="CHANNEL"
    if channel: assert pkt[4]==7 and dst.eval('joined')
    else: assert dst.eval("player")==pkt[4]
    dst.globals().Fire("CHAT_MSG_ADDON",pkt[1],pkt[2],pkt[3],src.eval('player'),None,None,7 if channel else None,"WuberReboot" if channel else None)

def whisper(src,dst,kind):
    pkt=pop(src,"WHISPER",kind,dst.eval("player"))
    fire(dst,src,pkt)
    return pkt

def refresh(rider,drivers):
    rider.execute("W.ui.refresh:Click()")
    q=pop(rider,"CHANNEL","Q",7)
    for w in drivers:
        fire(w,rider,q)
        whisper(w,rider,"D")
    return q

def book(w,r):
    r.execute("W.ui.rows[1]:Click(); W.ui.main:Click();assert(W.S.ride,W.S.note)")
    return whisper(r,w,"R")

def public_pair():
    w=user("Ashveil","Ratchet","1g 25s")
    r=user("Brunna")
    refresh(r,[w])
    book(w,r)
    w.execute("assert(#W.S.queue==1); W.ui.rows[1]:Click()")
    return w,r

def finish(w,r,arrive=True,cast=True):
    w.execute("W.ui.rows[1]:Click(); W.ui.main:Click()")
    whisper(w,r,"A")
    if cast:
        w.globals().targetName=r.eval("player")
        w.execute('Fire("UNIT_SPELLCAST_SUCCEEDED","player","Cast",698)')
    if arrive:
        r.globals().zone=w.eval("zone")
        r.execute('Advance(1)')
        whisper(r,w,"L")
    w.execute("W.ui.main:Click()")
    whisper(w,r,"F")

def fleet():
    drivers=[user(*entry) for entry in [
        ("Ashveil","Blackrock Mountain","1g"),("Voidroot","Blackrock Mountain","1g 25s"),
        ("Nyxen","Blackrock Mountain","1.5"),("Emberfell","Blackrock Mountain","2g"),
        ("Fenwick","Booty Bay"),("Morrow","Dire Maul","1g 25s"),("Rosemere","Gadgetzan"),("Vale","Ratchet","1g 10s")]]
    riders=[user(name) for name in ("Thornwick","Mistleaf","Brunna")]
    for r in riders:
        refresh(r,[drivers[0]])
        book(drivers[0],r)
        drivers[0].execute("Advance(1)")
    drivers[0].execute('W.ui.rows[1]:Click(); W.ui.main:Click()')
    whisper(drivers[0],riders[0],"A")
    drivers[0].execute('W.ui.rows[2]:Click()')
    rider=user("Rowan")
    refresh(rider,drivers)
    rider.execute('W.ui.rows[1]:Click();Advance(13)')
    return rider,drivers
