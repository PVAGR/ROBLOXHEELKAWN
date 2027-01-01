"""Deterministic, periodic surfaces. Run with Python, numpy and Pillow."""
from pathlib import Path
import numpy as np
from PIL import Image

root = Path(__file__).resolve().parent / "Maps"
rng = np.random.default_rng(371)
N = 1024
y,x = np.indices((N,N),dtype=np.float32)/N
wave = lambda t: np.sin(t*2*np.pi)
limit = lambda t: np.clip(t,0,1)

def noise(w,h=None):
    # Wrap a random field before bicubic interpolation.
    h = h or w
    a = rng.random((h,w), dtype=np.float32)
    im = Image.fromarray(np.pad(a,2,mode="wrap"))
    return np.asarray(im.resize((N,N),Image.Resampling.BICUBIC,
                                box=(2,2,w+2,h+2))) - .5

cloud = noise(5)*.62+noise(13)*.32+noise(37)*.22+noise(79)*.14
fine = noise(173)*.65+noise(417)*.35
dust = noise(N)
def surface(name,a,b,t,height,rough,metal=0):
    folder = root/name
    folder.mkdir(parents=True,exist_ok=True)
    def save(kind,data):
        Image.fromarray(np.clip(data,0,255).round().astype("uint8")).save(folder/(kind+".png"))
    rgb = np.array(a)+(np.array(b)-a)*limit(t)[...,None]
    save("Color",rgb)
    save("Roughness",255*limit(rough))
    save("Metalness",255*np.broadcast_to(metal,x.shape))
    dx,dy = [(np.roll(height,-1,k)-np.roll(height,1,k))*.5 for k in (1,0)]
    v = np.stack([-dx,dy,np.ones_like(dx)],axis=-1)
    save("Normal",127.5+127.5*v/np.linalg.norm(v,axis=-1,keepdims=True))
    print(name,flush=True)

u = x+.026*noise(6,4)+.007*noise(13,7)+.002*noise(36,13)
ring = (.5+.5*wave(42*u+noise(10,4)))**5
fiber = noise(300,8)+noise(120,4)
surface("Honey Ash",[87,45,25],[206,152,88],.6+.43*cloud+.24*fiber-.35*ring+.1*dust,
        .45*fiber-.42*ring+.08*dust,.54+.14*ring+.11*fiber)
fissure = (.5+.5*wave(18*u+noise(16,5)))**6
ridge = noise(93,13)+.45*noise(220,24)
surface("Greatwood Bark",[40,24,19],[147,107,72],.55-.45*fissure+.43*ridge+.32*cloud+.27*fine,
        3*ridge-5*fissure+fine+.24*dust,.82+.13*fine+.08*fissure)
moss = limit(.25+2*cloud+.5*fine)
surface("Lichen Granite",[61,65,71],[149,157,91],moss+.18*dust+.4*fine,
        5*cloud+2*moss+1.4*fine+.27*dust,.76+.13*moss+.14*fine)
vein = limit((wave(6*y+2*x+cloud*2+.08*fine)-.87)*8)
surface("Tide Slate",[36,55,67],[127,150,153],.32+cloud+.45*vein+.22*fine,
        6*cloud+.35*vein+.65*fine+.1*dust,.43+.24*cloud+.13*fine)
row = np.floor(8*y)
dist = np.minimum(np.abs((x*4+row*.5)%1-.5)*256, np.minimum(y*8%1,1-y*8%1)*128)
edge = limit((dist+fine*4-3)/6)
kiln = rng.random((8,4))[row.astype(int),np.floor(x*4+row*.5+.5).astype(int)%4]
surface("Kiln Brick",[66,39,32],[211,114,72],edge*(.43+.4*kiln+.38*cloud+.23*fine)+.08*dust,
        7*edge+2*cloud+.68*fine+.15*dust,.9-.16*edge+.12*fine)
patina = limit((cloud+.25*fine+.05*dust)*6+.24)
surface("Verdigris Copper",[204,119,69],[52,119,108],patina+.12*fine,
        .5*patina+.38*fine+.06*dust,.32+.43*patina+.12*fine,1-patina)
hammer = noise(24)+.5*noise(51)
surface("Forged Iron",[81,83,87],[182,176,163],.55+.42*hammer+.29*cloud+.13*dust,
        2.6*hammer+.26*fine+.05*dust,.38+.17*hammer+.15*fine,1)
for name,a,b,n in [("Woad Linen",[25,48,65],[85,143,165],96),("Flax Canvas",[122,89,53],[234,208,159],64)]:
    s,t = n*x+.08*noise(8),n*y+.08*noise(9)
    warp,weft = wave(s),wave(t)
    over = wave(.5*s+.125)*wave(.5*t+.125)
    weave = .5*(warp+weft)+over*(warp-weft)
    thread = noise(n*2,4)+noise(4,n*2)
    surface(name,a,b,.54+.14*weave+.26*thread+.2*cloud+.11*dust,
            .63*weave+.2*thread+.11*dust,.81+.08*thread+.07*dust)
