"""Build our original game textures. No UI text, screenshots or external artwork used."""
import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageColor

out=Path("WuberReboot/Art")
out.mkdir(exist_ok=True)
rng=np.random.default_rng(534)
def save(im,name):
    im.convert("RGBA").save(out/(name+".tga"))
def grain(w,h,top,bottom,strength=4):
    y,x=np.mgrid[0:h,0:w]
    def col(c): return np.array(ImageColor.getrgb('#'+c))
    v=(y/(h-1))[:,:,None]
    a=col(top)*(1-v)+col(bottom)*v
    a+=rng.normal(0,strength,(h,w,1))
    return Image.fromarray(a.clip(0,255).astype('uint8'))
def frame(d,box,colors,r=4):
    a,b,c,e=box
    for i,t in enumerate(colors.split()):
        d.rounded_rectangle((a+i,b+i,c-i,e-i),max(0,r-i),outline='#'+t)
def gem(d,x,y,r,c):
    d.polygon([(x-r,y),(x,y-r),(x+r,y),(x,y+r)],fill='#'+c,outline='#27170c')
    d.line([(x-r+1,y),(x,y-r+1),(x+r-1,y)],fill='#ffdfa1')
def stud(d,x,y):
    for i,c in enumerate(['110e0b','816347','c0a070','745131']):
        r=5-i
        d.ellipse((x-r,y-r,x+r,y+r),fill='#'+c)
    d.point((x-1,y-1),fill='#fffed0')
metal="070604 43372e e7c88c 8b6e4b 4a3826 170f09 988065 463727 211a11"
im=grain(1024,512,'39373a','211d1b',6)
d=ImageDraw.Draw(im)
im.paste(grain(1000,40,'504335','211a15',6),(12,11))
frame(d,(0,0,1023,511),metal,13)
for y in (51,99,463):
    for i,c in enumerate(['17100b','b29055','473522','110d09']):
        d.line((10,y+i,1013,y+i),fill='#'+c)
for x in (18,1005):
    for y in (19,493): stud(d,x,y)
for x1,x2 in [(112,397),(626,911)]:
    for j in range(x1,x2):
        k=math.sin(math.pi*(j-x1)/(x2-x1))
        d.point((j,31),fill=(int(58+142*k),int(48+112*k),int(34+68*k)))
    gem(d,(x1+x2)//2,31,5,'ba8b47')
save(im,'Frame')
im=grain(512,512,'211f20','100f10',3)
d=ImageDraw.Draw(im)
frame(d,(0,0,511,511),'6f5b40 090705 69523b 30281f 080709')
save(im,'Inset')
for name,a,b,edge in [
    ('Action','b62719','570902','170905 d19d57 7f4422 490e06'),
    ('Bronze','544233','28201c','100e0c b19258 57452f 36291d'),
    ('On','866535','493019','130d09 ffcd66 a37236 604122'),
    ('Off','393536','1a1919','100d0c 736453 3b3835 252120'),
    ('Input','080808','1e1c1a','100b07 90724c 2b2119 100d09')]:
    im=grain(256,64,a,b)
    d=ImageDraw.Draw(im)
    frame(d,(0,0,255,63),edge,9)
    if name!='Input':
        d.line((6,5,249,5),fill='#edc087' if name!='Off' else '#77736b',width=2)
        for i in range(3):
            d.line((6,57+i,249,57+i),fill='#170f09')
    save(im,name)
# A portal seen through concentric, faceted brass and stone rings.
N=256
y,x=(np.mgrid[0:N,0:N]-(N-1)/2)/(N/2)
r=np.hypot(x,y)
t=np.arctan2(y,x)
light=np.cos(t+2.25)
rgb=np.zeros((N,N,3))
noise=rng.normal(0,5,(N,N))
def layer(radius,col,shade=1):
    rgb[r<radius]=(np.ones((N,N,1))*np.array(col)*np.asarray(shade)[...,None])[r<radius]
layer(.998,(18,11,9))
layer(.964,(195,150,91),.96+.38*light)
layer(.92,(82,54,34),1-.4*light)
layer(.87,(101,94,93),.91+.38*light+.16*np.cos(t*16))
layer(.855,(19,15,16))
layer(.84,(111,99,88),(.82+.25*light+.16*np.cos(16*t))*(np.abs(np.sin(8*t))>.064))
layer(.72,(30,19,13))
layer(.69,(192,147,78),1+.4*light)
layer(.65,(30,11,49))
p=t*4+r*17+.6*np.sin(3*t+r*11)
v=.5+.5*np.cos(p)
glow=.4*v+.25*v**8+.42*(.5+.5*np.cos(3*t+r*25))**4+.8*np.exp(-((r-.58)/.044)**2)
layer(.614,(159,65,255),glow+.2)
rgb+=np.exp(-(r[:,:,None]/.134)**2)*[285,270,255]
rgb+=noise[:,:,None]
im=Image.fromarray(np.dstack([rgb.clip(0,255),255*(r<.998)]).astype('uint8'))
d=ImageDraw.Draw(im)
for i in range(8):
    a=math.pi*i/4
    gem(d,128+int(100*math.cos(a)),128+int(100*math.sin(a)),11,'a568e8' if i%2==0 else '986c37')
save(im.resize((128,128),Image.Resampling.LANCZOS),'Gate')
im=Image.new('RGBA',(32,32))
d=ImageDraw.Draw(im)
d.ellipse((2,2,22,22),outline='#d6b678',width=4)
d.line((18,18,30,30),fill='#d6b678',width=5)
save(im,'Search')
