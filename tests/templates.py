"""Generic offline stand-ins for Blizzard widget templates, using no game assets.
Inputs are the Lua frame's runtime type, size, labels, flags and texture paths.
"""
from functools import lru_cache
import numpy as np
from PIL import Image, ImageDraw, ImageColor

@lru_cache(None)
def fill(w,h,a,b,noise):
    y,x=np.mgrid[0:h,0:w]
    v=y[:,:,None]/max(1,h-1)
    rgb=(1-v)*np.array(ImageColor.getrgb(a))+v*np.array(ImageColor.getrgb(b))
    rng=np.random.default_rng(w+h)
    rgb+=rng.normal(0,noise,(h,w,1))
    rgb+=np.sin((x+y*.8)*.7)[:,:,None]*noise*.22
    return Image.fromarray(rgb.clip(0,255).astype("uint8"))

def render_template(img,o,x,y,w,h,texture,font,S):
    template=o.template
    d=ImageDraw.Draw(img)
    def box(a,b,c,e): return (x+a*S,y+b*S,x+c*S-1,y+e*S-1)
    W,H=w//S,h//S
    def panel(a,b,c,e,colors,top,bottom=None,r=3,noise=4):
        q=box(a,b,c,e)
        width,height=q[2]-q[0]+1,q[3]-q[1]+1
        mask=Image.new("L",(width,height))
        ImageDraw.Draw(mask).rounded_rectangle((0,0,width-1,height-1),r*S,fill=255)
        img.paste(fill(width,height,top,bottom or top,noise),(q[0],q[1]),mask)
        for i,s in enumerate(colors.split()):
            d.rounded_rectangle((q[0]+i,q[1]+i,q[2]-i,q[3]-i),max(r*S-i,0),outline="#"+s)
    def text(t,a,b,col="#ffdb61",size=12,align="mm"):
        face=font(size)
        d.text((x+a*S+S,y+b*S+S),t,fill="#0b0807",font=face,anchor=align)
        d.text((x+a*S,y+b*S),t,fill=col,font=face,anchor=align)
    def disc(a,b,rad,cols):
        for j,c in enumerate(cols.split()):
            v=rad-j/S
            d.ellipse(box(a-v,b-v,a+v,b+v),fill="#"+c)
    def red(a,b,c,e,enabled):
        if enabled:
            panel(a,b,c,e,"0f0905 271208 bda171 f0c786 573016 400602","#c52c14","#560b05",5,7)
            d.line((x+(a+5)*S,y+(b+3)*S,x+(c-5)*S,y+(b+3)*S),fill="#f28d4a")
            d.line((x+(a+5)*S,y+(e-3)*S,x+(c-5)*S,y+(e-3)*S),fill="#280703",width=S)
        else: panel(a,b,c,e,"0a0909 69625b 938b7d 464340 242120","#4b4845","#292524",5)
    if template=="PortraitFrameTemplate":
        panel(0,0,W,H,"040303 100e0b 6f6553 bbae91 867967 5c544a 373331 1b1918 403d36 100f0d","#373330","#211f1d",8,7)
        panel(6,4,W-5,25,"0c0c0b 857967 453b2b 181510","#342f28","#171412",4,5)
        text(o.title,W//2,15,"#ffda67",14)
        for a in [7,W-7]:
            disc(a,H-7,4,"100e0c 857963 bbb098 514538 281f16")
        disc(26,24,35,"0b0906 141210 a4997c e5d5b3 908571 726753 524a3f 322c26 271f18 15120e")
        t=texture(o.portrait,60*S,60*S)
        img.paste(t,(x-4*S,y-6*S),t)
        red(W-25,3,W-3,25,True)
        # Mirror around the half-pixel center of the actual button on both axes.
        bounds=box(W-25,3,W-3,25)
        n=bounds[2]-bounds[0]+1
        axis=np.abs(np.arange(n)-(n-1)/2)/S
        u,v=np.meshgrid(axis,axis)
        for edge,hue in [(2.25,"#531506"),(1.48,"#ffdf83")]:
            distance=np.maximum(np.abs(u-v)-edge,u+v-10.3)
            mask=Image.fromarray((np.clip(.5-S*distance,0,1)*255).astype('uint8'))
            img.paste(hue,bounds[:2],mask)
    elif template=="InsetFrameTemplate":
        panel(0,0,W,H,"0d0b09 93836c 473c2e 30291f 040404 0b0a09","#201e1d","#101010",4,4)
    elif template=="PanelTabButtonTemplate":
        # One continuous textured face to the frame edge. Only the bottom corners round.
        ht=h if o.selected else h-4*S
        top,bottom=("#42372b","#29231e") if o.selected else ("#211e1b","#131210")
        mask=Image.new("L",(w,ht))
        ImageDraw.Draw(mask).rounded_rectangle((0,0,w-1,ht-1),6*S,fill=255,corners=(False,False,True,True))
        img.paste(fill(w,ht,top,bottom,6),(x,y),mask)
        rim="100d09 b79f72 746147 372f25 18140f" if o.selected else "0a0908 726653 40372e 1c1610"
        for i,c in enumerate(rim.split()):
            d.rounded_rectangle((x+i,y,x+w-1-i,y+ht-1-i),6*S-i,outline="#"+c,corners=(False,False,True,True))
        text(o.text,W//2,15 if o.selected else 13,"#fff6d7" if o.selected else "#ffcf45")
    elif template=="UICheckButtonTemplate":
        panel(3,3,W-3,H-3,"080605 a49570 786744 2a221a","#080806","#2f2819")
        if o.checked:
            points=[(x+6*S,y+11*S),(x+11*S,y+16*S),(x+21*S,y+4*S)]
            d.line(points,fill="#b57313",width=4*S)
            d.line(points,fill="#ffda28",width=2*S)
    elif template=="UIPanelButtonTemplate":
        red(0,0,W,H,o.enabled)
        text(o.text,W//2,H//2,"#ffda53" if o.enabled else "#a5a19f")
    elif template in ("SearchBoxTemplate","InputBoxTemplate"):
        panel(0,0,W,H,"756751 332b21 060504","#080808","#171717",4)
        if template=="SearchBoxTemplate":
            d.ellipse(box(5,4,15,14),outline="#b49c70",width=3)
            d.line((x+13*S,y+13*S,x+17*S,y+17*S),fill="#c5a86a",width=3)
            if not o.text: text(o.Instructions.text,22,11,"#a8a092",12,"lm")
            else: text("×",W-11,10,"#bcab88",16)
        if o.text: text(o.text,22 if template=="SearchBoxTemplate" else 5,11,"#fff2d4",13,"lm")
    elif o.normal and "SpellbookIcon" in o.normal:
        disc(W/2,H/2,10,"100c09 b59a65 8b7342 422c18 211911")
        v=-1 if "PrevPage" in o.normal else 1
        d.polygon([(x+(W/2+a*v)*S,y+(H/2+b)*S) for a,b in [(-3,-5),(5,0),(-3,5)]],fill="#ffcf4e" if o.enabled else "#6e6454")
    elif o.tex and "QuestTitleHighlight" in o.tex:
        yy,xx=np.mgrid[0:h,0:w]
        mask=Image.fromarray((np.sin(np.pi*xx/w)**.38*np.sin(np.pi*yy/h)**.6*170).astype('uint8'))
        img.paste("#99621c",(x,y,x+w,y+h),mask)
