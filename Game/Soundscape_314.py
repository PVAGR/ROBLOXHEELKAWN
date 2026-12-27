"""Mix the four bundled PCM recordings on the private Windows Studio host."""
from array import array
from pathlib import Path
import ctypes as ct
import hmac, json, math, os, threading, time, wave

ORDER=('steps','hooves','fire','village')
ROOT=Path(__file__).resolve().parent/'Sound'
LEVELS=(.60,.71,.46,.38)
FORMAT=ct.c_uint16
DWORD=ct.c_uint32
PTR=ct.c_size_t
class WaveFormat(ct.Structure):
    _pack_=1
    _fields_=[('tag',FORMAT),('channels',FORMAT),('hz',DWORD),('rate',DWORD),
              ('align',FORMAT),('depth',FORMAT),('extra',FORMAT)]
class Header(ct.Structure):
    _fields_=[('data',ct.c_void_p),('length',DWORD),('written',DWORD),('user',PTR),
              ('flags',DWORD),('loops',DWORD),('next',ct.c_void_p),('reserved',PTR)]

def samples(name):
    with wave.open(str(ROOT/(name+'.wav')),'rb') as f:
        if (f.getnchannels(),f.getframerate(),f.getsampwidth())!=(1,24000,2):
            raise ValueError('Unexpected WAV format')
        x=array('h',f.readframes(f.getnframes()))
    if len(x)<2400:raise ValueError('Short sound clip')
    # Join the tail into the head for click-free continuous play.
    n=420
    for i in range(n):x[i]=round((x[i]*i+x[i-n]*(n-i))/n)
    return x[:-n]

class Mixer:
    def __init__(self):
        self.frame=(0,(0.,)*4)
        self.lock=threading.Lock()
        self.running=False
        self.failed=False

    def listen(self,ws,token):
        for raw in ws:
            if not isinstance(raw,str) or len(raw)>400:return
            q=json.loads(raw)
            if not isinstance(q,dict) or not hmac.compare_digest(str(q.get('key','')),token):return
            gains=q.get('mix')
            if not isinstance(gains,list) or len(gains)!=4 or not all(type(x) in (int,float) and math.isfinite(x) and 0<=x<=1 for x in gains):return
            if not self.failed and os.name=='nt':
                with self.lock:
                    self.frame=(time.monotonic(),tuple(v*gain for v,gain in zip(gains,LEVELS)))
                    if not self.running and any(gains):
                        self.running=True
                        threading.Thread(target=self.play,daemon=True).start()
            ws.send('active' if self.running else ('unavailable' if self.failed or os.name!='nt' else 'quiet'))

    def play(self):
        try:self.mix()
        except Exception as exc:
            self.failed=True
            print('Optional village sounds unavailable:',str(exc)[:140],flush=True)
        finally:
            with self.lock:self.running=False

    def mix(self):
        source=[samples(k) for k in ORDER]
        sound=ct.WinDLL('winmm')
        h=ct.c_void_p()
        fmt=WaveFormat(1,1,24000,48000,2,16,0)
        def call(fn,*args):
            fault=fn(*args)
            if fault:raise OSError('Windows audio error '+str(fault))
        count=1440
        buffers=[(ct.c_int16*count)() for _ in range(3)]
        headers=[Header(ct.addressof(b),count*2) for b in buffers]
        call(sound.waveOutOpen,ct.byref(h),DWORD(0xffffffff),ct.byref(fmt),PTR(0),PTR(0),DWORD(0))
        try:
            for hdr in headers:call(sound.waveOutPrepareHeader,h,ct.byref(hdr),ct.sizeof(hdr))
            cursor=[0]*4;levels=[0.]*4;idx=0
            while True:
                hdr=headers[idx]
                if hdr.flags&16:time.sleep(.008);continue
                at,frame=self.frame
                age=time.monotonic()-at
                if age>4:return
                if age>1.1:frame=(0.,)*4
                out=[0.]*count
                for j,clip in enumerate(source):
                    start=levels[j]
                    end=start+(frame[j]-start)*(.48 if j<2 else .17)
                    if end<.0005 and frame[j]==0:end=0.
                    if not start and not end:continue
                    levels[j]=end
                    step=(end-start)/count
                    pos=cursor[j]
                    part=clip[pos:pos+count]
                    if len(part)<count:part.extend(clip[:count-len(part)])
                    for k,s in enumerate(part):out[k]+=s*(start+step*k)
                    cursor[j]=(pos+count)%len(clip)
                buffers[idx][:]=[max(-32767,min(32767,int(x))) for x in out]
                call(sound.waveOutWrite,h,ct.byref(hdr),ct.sizeof(hdr))
                idx=(idx+1)%len(headers)
        finally:
            sound.waveOutReset(h)
            for hdr in headers:sound.waveOutUnprepareHeader(h,ct.byref(hdr),ct.sizeof(hdr))
            sound.waveOutClose(h)

mixer=Mixer()
