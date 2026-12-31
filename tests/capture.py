"""Rasterize the actual addon's visible frame tree after operating it in Lua.
No screenshot templates. Uses the shipped TGA files. The client's font is replaced.
"""
from pathlib import Path
import argparse
import re
from functools import lru_cache
from PIL import Image,ImageDraw,ImageFont
from runtime import load
from templates import render_template

S=2
layers={"BACKGROUND":0,"BORDER":1,"ARTWORK":2,"OVERLAY":3}
def color(o):
    return tuple(round(o.color[i]*255) for i in range(1,4))
@lru_cache(None)
def font(size):
    bold=size>=16
    for file in [Path('C:/Windows/Fonts')/('georgiab.ttf' if bold else 'trebucbd.ttf'),
                 Path('/usr/share/fonts/truetype/dejavu')/('DejaVuSerif-Bold.ttf' if bold else 'DejaVuSans.ttf')]:
        if file.exists(): return ImageFont.truetype(str(file),size*S)
    raise OSError("Install DejaVu Sans and DejaVu Serif Bold or Georgia and Trebuchet MS.")
@lru_cache(None)
def texture(name,w,h):
    file=Path(name.replace("\\","/").split("AddOns/")[-1]+".tga")
    return Image.open(file).convert("RGBA").resize((w,h),Image.Resampling.LANCZOS)
def paint(root,out):
    img=Image.new("RGB",((root.w+44)*S,(root.h+75)*S),"#111014")
    d=ImageDraw.Draw(img)
    def render(o,x,y):
        if not o.shown: return
        if o.parent and o.name!='WuberRebootWindow': x,y=x+round(o.x*S),y+round(o.y*S)
        w,h=round(o.w*S),round(o.h*S)
        if o.template or o.normal or (o.tex and "QuestTitleHighlight" in o.tex):
            render_template(img,o,x,y,w,h,texture,font,S)
        elif o.kind=="Texture":
            if o.tex:
                t=texture(o.tex,w,h)
                img.paste(t,(x,y),t)
            else:
                alpha=o.color[4] if o.color[4] is not None else 1
                img.paste(color(o),(x,y,x+w,y+h),Image.new("L",(w,h),round(alpha*255)))
        if o.kind=='FontString' and o.text:
            face=font(o.size)
            t=o.text
            if "|T" in t:
                parts=re.split(r"\|TInterface\\MoneyFrame\\UI-(\w+)Icon:[^|]*\|t",t)
                tokens=list(enumerate(parts))
                cost=sum(12*S if i%2 else d.textlength(v,face) for i,v in tokens)
                assert cost<=w and o.align=="RIGHT"
                a=x+w-cost
                cy=y+h//2
                for i,v in tokens:
                    if i%2:
                        palette={"Gold":["331d08","ffc43f","94570a","e7a421","ffdd56"],
                                 "Silver":["23252b","dae6fc","63717d","9da4b0","e3e6ea"],
                                 "Copper":["3b1707","f99a57","80391d","bb612d","e78251"]}[v]
                        cx=a+6*S
                        for j,c in enumerate(palette):
                            r=5*S-j
                            d.ellipse((cx-r,cy-r,cx+r,cy+r),fill="#"+c)
                        d.line((cx-4,cy-4,cx-1,cy-6),fill="#fffbe6",width=S)
                        a+=12*S
                    else:
                        d.text((a+S,cy+S),v,font=face,anchor="lm",fill="black")
                        d.text((a,cy),v,font=face,anchor="lm",fill=color(o))
                        a+=d.textlength(v,face)
                return
            if d.textlength(t,face)>w:
                print('Truncated',t)
                while t and d.textlength(t+'...',face)>w: t=t[:-1]
                t+='...'
            left=x+{'RIGHT':w,'CENTER':w//2}.get(o.align,0)
            anchor={'RIGHT':'rm','CENTER':'mm'}.get(o.align,'lm')
            y0=y+h//2
            d.text((left+S,y0+S),t,font=face,anchor=anchor,fill='black')
            d.text((left,y0),t,font=face,anchor=anchor,fill=color(o))
        for c in sorted([o.children[i+1] for i in range(len(o.children))],key=lambda c:layers.get(c.layer,4)):
            render(c,x,y)
    render(root,22*S,26*S)
    img.save(out)
if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("out",type=Path)
    args=parser.parse_args()
    args.out.mkdir(parents=True,exist_ok=True)
    from network import fleet,book,whisper
    from verify import request,deliver
    rider,drivers=fleet()
    def shot(l,name):
        paint(l.globals().W.window,args.out/(name+'.png'))
    shot(rider,"Find-Summon")
    shot(drivers[0],"Summoner")
    rider.execute('W.ui.search:Type("brm")')
    book(drivers[0],rider)
    drivers[0].execute('W.ui.rows[4]:Click(); W.ui.main:Click()')
    whisper(drivers[0],rider,"A")
    rider.execute('assert(W.S.ride.accepted)')
    shot(rider,"Search-Request")
    drivers[0].execute('targetName="Rowan"; Fire("UNIT_SPELLCAST_SUCCEEDED","player","Cast",698)')
    rider.execute('zone="Blackrock Mountain"; Advance(1)')
    whisper(rider,drivers[0],"L")
    drivers[0].execute('W.ui.main:Click()')
    whisper(drivers[0],rider,"F")
    shot(rider,"Rating")
    rider.execute("W.ui.stars[5]:Click()")
    whisper(rider,drivers[0],"T")
    drivers[0].execute("W.ui.profile:Click()")
    shot(drivers[0],"Profile")
    rider.execute("W.ui.settings:Click()")
    shot(rider,"Settings")
    drivers[0].execute("""
        W.ui.settings:Click(); W.ui.sections[7]:Click()
        targetName=party[1]; W.ui.saveCrew[1]:Click()
        targetName=party[2]; W.ui.saveCrew[2]:Click()
        W.ui.options.crewOnly.toggle:Click()
    """)
    shot(drivers[0],"Crew")
    rider.execute("W.ui.history:Click()")
    shot(rider,"Trips")
    rider.execute("W.ui.medals:Click()")
    shot(rider,"Medals")
    warlock,rider=request()
    warlock.execute("W.ui.main:Click()")
    deliver(warlock,rider,"WHISPER")
    rider.execute("assert(W.S.ride.accepted)")
    shot(rider,"Private-Request")
