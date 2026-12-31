"""Rasterize the actual addon's visible frame tree after operating it in Lua.
No screenshot templates. Uses the shipped TGA files. The client's font is replaced.
"""
from pathlib import Path
import argparse
from functools import lru_cache
from PIL import Image,ImageDraw,ImageFont
from runtime import load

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
    img=Image.new('RGB',((root.w+44)*S,(root.h+48)*S),'#111014')
    d=ImageDraw.Draw(img)
    def render(o,x,y):
        if not o.shown: return
        if o.parent and o.name!='WuberRebootWindow': x,y=x+round(o.x*S),y+round(o.y*S)
        w,h=round(o.w*S),round(o.h*S)
        if o.kind=="Texture":
            if o.tex:
                t=texture(o.tex,w,h)
                img.paste(t,(x,y),t)
            else: d.rectangle((x,y,x+w-1,y+h-1),fill=color(o))
        if o.kind in ('FontString','EditBox') and o.text:
            face=font(o.size)
            t=o.text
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
    lua=load()
    def shot(name,action):
        lua.execute(action)
        paint(lua.globals().W.window,args.out/(name+'.png'))
    shot("Find-Summon",'Open("demo")')
    shot("Search-Request",'W.ui.search:Type("brm"); W.ui.rows[1]:Click(); W.ui.main:Click()')
    shot("Summoner",'W.ui.main:Click(); W.ui.serve:Click(); W.ui.share:Click(); W.ui.rows[2]:Click()')
    lua.execute('assert(#sent==0)')
    from verify import request,deliver
    warlock,rider=request()
    warlock.execute("W.ui.main:Click()")
    deliver(warlock,rider,"WHISPER")
    rider.execute("assert(W.S.ride.accepted and not W.S.demo)")
    paint(rider.globals().W.window,args.out/"Private-Request.png")
