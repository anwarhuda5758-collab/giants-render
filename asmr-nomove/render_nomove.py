import base64, math, os, random, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
D=os.path.dirname(os.path.abspath(__file__)); os.chdir(D)
for f in os.listdir(D):
    if f.endswith(".b64"):
        open(f[:-4],"wb").write(base64.b64decode(open(f).read()))
FPS,DUR=25,60
W,H=1280,720
base=Image.open("base.jpg").convert("RGB").resize((W,H),Image.LANCZOS)
# --- API NO MOVE: kotak terkunci, kayu/bara dari plate median BEKU ---
FX,FY,FW,FH=620,352,212,198
# crop dalam perapian asli Mixkit 2707, skala ke kotak terkunci
subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-t","10","-i","api-asli.mp4",
  "-vf",f"crop=460:420:320:240,scale={FW}:{FH},fps={FPS}",
  "-c:v","rawvideo","-pix_fmt","rgb24","-f","rawvideo","api.raw"],check=True)
raw=np.fromfile("api.raw",dtype=np.uint8)
n=len(raw)//(FW*FH*3); raw=raw[:n*FW*FH*3].reshape(n,FH,FW,3)
plate=np.median(raw[::5],axis=0).astype(np.float32)  # kayu/bara BEKU, tidak bisa bergeser
# mask lengkung mulut perapian, feather
mask=Image.new("L",(FW,FH),0); md=ImageDraw.Draw(mask)
md.rounded_rectangle([2,0,FW-3,FH-1],radius=46,fill=255)
mask=np.asarray(mask.filter(ImageFilter.GaussianBlur(2)),dtype=np.float32)/255.0
mask=mask[:,:,None]
def fire_frame(i):
    # loop 10 dtk: 1 dtk terakhir crossfade lidah api ke awal, plate tetap beku
    j=i%(FPS*10); src=raw[j].astype(np.float32)
    if j>=FPS*9:
        a=(j-FPS*9)/FPS; src=src*(1-a)+raw[j-FPS*9].astype(np.float32)*a
    lum=src.max(axis=2,keepdims=True)
    alpha=np.clip((lum-70)/150.0,0,1)**1.3  # hanya lidah api terang yang hidup
    comp=plate*(1-alpha)+src*alpha          # kayu/bara gelap = plate beku NO MOVE
    return comp
# --- HUJAN DERAS di luar jendela: bingkai DIAM, hanya hujan gerak ---
# panel kaca saja (bingkai/mullion tidak disentuh)
panes=[(8,12,82,148),(98,28,165,148),(8,165,82,343),(98,165,165,343),(8,360,82,518),(98,360,165,518)]
rain_mask=Image.new("L",(W,H),0); rd=ImageDraw.Draw(rain_mask)
for x0,y0,x1,y1 in panes: rd.rectangle([x0,y0,x1,y1],fill=255)
rain_mask=rain_mask.filter(ImageFilter.GaussianBlur(1))
rng=random.Random(20261214)
drops=[]
for _ in range(420):  # hujan deras
    x0,y0,x1,y1=rng.choice(panes)
    drops.append((rng.uniform(x0,x1),rng.uniform(0,540),rng.randint(48,84)*9.0,
                  rng.uniform(16,44),rng.randint(45,120),rng.choice([1,1,2])))
def draw_rain(frame,t):
    layer=Image.new("RGBA",(W,H),(0,0,0,0)); d=ImageDraw.Draw(layer)
    for x,y0,sp,ln,al,wd in drops:
        y=(y0+sp*t)%540-10
        d.line([x,y,x-3,y+ln],fill=(190,215,240,al),width=wd)
    layer.putalpha(Image.composite(layer.split()[3],Image.new("L",(W,H),0),rain_mask))
    frame.paste(Image.alpha_composite(frame.convert("RGBA"),layer).convert("RGB"),(0,0))
    return frame
# --- perut hewan kembang kempis (sempit, hanya perut) ---
def belly(frame,cx,cy,rx,ry,amp):
    x0,y0,x1,y1=int(cx-rx),int(cy-ry),int(cx+rx),int(cy+ry)
    reg=frame.crop((x0,y0,x1,y1)); w,h=reg.size; nh=int(h*(1+0.07*amp))
    scaled=reg.resize((w,nh),Image.LANCZOS).crop((0,nh-h,w,nh))
    m=Image.new("L",(w,h),0); ImageDraw.Draw(m).ellipse([4,4,w-4,h-4],fill=255)
    frame.paste(scaled,(x0,y0),m.filter(ImageFilter.GaussianBlur(10)))
# --- SUARA kretek super halus, TANPA hujan/jangkrik/desis ---
# utama 20-82dtk + kretek detail loop pelan; dehiss+lowpass+kompresor+loudnorm kalem
subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y",
  "-ss","20","-t","62","-i","suara-api-utama.mp3",
  "-stream_loop","-1","-t","62","-i","suara-kretek.mp3",
  "-filter_complex",
  "[0:a]volume=1.0[a0];[1:a]volume=0.35[a1];[a0][a1]amix=inputs=2:normalize=0,"
  "highpass=f=85,afftdn=nr=14:nf=-38,lowpass=f=7200,highshelf=f=6000:g=-6,"
  "equalizer=f=3000:t=q:w=1:g=1.5,acompressor=threshold=-30dB:ratio=6:attack=5:release=450,"
  "alimiter=limit=0.5,loudnorm=I=-22:TP=-6:LRA=2,atrim=0:60[a]",
  "-map","[a]","-c:a","aac","-b:a","160k","suara-nomove.m4a"],check=True)
out="asmr-live-api-NOMOVE-hujan-jendela-kretek-halus-60dtk.mp4"
p=subprocess.Popen(["ffmpeg","-hide_banner","-loglevel","error","-y","-f","rawvideo","-pix_fmt","rgb24",
  "-s",f"{W}x{H}","-r",str(FPS),"-i","-","-i","suara-nomove.m4a","-t",str(DUR),
  "-c:v","libx264","-pix_fmt","yuv420p","-crf","19","-preset","medium","-g","1500","-keyint_min","1500","-sc_threshold","0","-b:v","3000k","-maxrate","3000k","-bufsize","6000k",
  "-c:a","copy","-movflags","+faststart",out],stdin=subprocess.PIPE)
base_np=np.asarray(base,dtype=np.float32)
qc={}
for i in range(FPS*DUR):
    t=i/FPS; frame=base.copy()
    comp=fire_frame(i)
    region=base_np[FY:FY+FH,FX:FX+FW]
    blended=(region*(1-mask)+comp*mask).astype(np.uint8)
    frame.paste(Image.fromarray(blended),(FX,FY))
    frame=draw_rain(frame,t)
    belly(frame,560,625,95,28,0.5+0.5*math.sin(2*math.pi*t/4.0))
    belly(frame,850,632,70,22,0.5+0.5*math.sin(2*math.pi*t/3.0+1.7))
    if i in (0,FPS*15,FPS*30,FPS*59):
        frame.save(f"qc-nomove-{i//FPS}.jpg",quality=90); qc[i]=np.asarray(frame,dtype=np.float32)
    p.stdin.write(frame.tobytes())
p.stdin.close(); rc=p.wait()
assert rc==0 and os.path.getsize(out)>1000000, f"render gagal rc={rc}"
# QC terukur: bingkai jendela diff=0, hujan diff>0, dasar kayu api diff kecil
a,b=qc[0],qc[FPS*15]
print("QC bingkai-jendela diff", float(np.abs(a[150:165,0:180]-b[150:165,0:180]).mean()))
print("QC hujan-kaca diff", float(np.abs(a[180:340,10:80]-b[180:340,10:80]).mean()))
print("QC latar-rak diff", float(np.abs(a[50:350,250:600]-b[50:350,250:600]).mean()))
print("QC dasar-kayu-api diff", float(np.abs(a[510:545,650:800]-b[510:545,650:800]).mean()))
print(out,os.path.getsize(out),"fire locked",FX,FY,FW,FH)
