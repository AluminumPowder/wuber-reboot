"""Build our original game textures. No UI text, screenshots or external artwork used."""
import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

out=Path("WuberReboot/Art")
out.mkdir(exist_ok=True)
rng=np.random.default_rng(534)
def save(im,name):
    im.convert("RGBA").save(out/(name+".tga"))
def gem(d,x,y,r,c):
    d.polygon([(x-r,y),(x,y-r),(x+r,y),(x,y+r)],fill='#'+c,outline='#27170c')
    d.line([(x-r+1,y),(x,y-r+1),(x+r-1,y)],fill='#ffdfa1')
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
