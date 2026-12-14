# Tema BARU Rumah Pohon Hutan Hujan Tropis Malam (Jo 2026-12-15): beda total tema lama.
# Rumah pohon kayu/bambu hangat, batang pohon hidup kanan, jendela lengkung daun tropis hujan,
# tungku kayu besi hitam. Karakter PERTAMA (golden retriever + kucing oranye, jangan dirubah,
# kepala bersih tanpa flek), pohon Natal ASLI fotorealistik pojok belakang kiri + lampu warna-warni
# kerlip, api TERBARU Pexels 7330824 NO MOVE di mulut tungku, hujan hanya di kaca jendela,
# kembang-kempis KUAT, mug kopi asap, subscribe+lonceng, suara tetap V2 copy-stream.
import base64, math, os, random, re, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
D=os.path.dirname(os.path.abspath(__file__)); os.chdir(D)
for f in ["base-rumah-pohon.jpg.b64","api-terbaru-pexels7330824.mp4.b64","pohon-natal-asli.webp.b64"]:
    if os.path.exists(f): open(f[:-4],"wb").write(base64.b64decode(open(f).read()))
for need in ["base-rumah-pohon.jpg","api-terbaru-pexels7330824.mp4","pohon-natal-asli.webp","suara-tetap-v2.m4a"]:
    if not os.path.exists(need): sys.exit(f"STOP {need} hilang")
FPS,W,H=25,1280,720
DUR=int(os.environ.get("DUR","60"))
base=Image.open("base-rumah-pohon.jpg").convert("RGB").resize((W,H),Image.LANCZOS)
# --- pohon Natal ASLI pojok belakang kiri, key latar hitam ---
tree=Image.open("pohon-natal-asli.webp").convert("RGB").crop((70,90,1050,1780))
TW,TH=200,370; tree=tree.resize((TW,TH),Image.LANCZOS)
ta=np.asarray(tree,dtype=np.float32); lum=ta.max(axis=2)
alpha=np.clip((lum-14)/55,0,1)**0.8
alpha[int(TH*0.90):,:]*=np.linspace(1,0,TH-int(TH*0.90),dtype=np.float32)[:,None]
TX,TY=0,225
reg=np.asarray(base,dtype=np.float32)
# gelapkan tumpukan kayu bawah pohon agar menyatu (feather, tanpa tepi persegi)
_dm=Image.new("L",(W,H),0); ImageDraw.Draw(_dm).ellipse([-60,480,230,640],fill=255)
_da=np.asarray(_dm.filter(ImageFilter.GaussianBlur(30)),dtype=np.float32)[:,:,None]/255.0
reg=reg*(1-0.45*_da)
reg[TY:TY+TH,TX:TX+TW]=reg[TY:TY+TH,TX:TX+TW]*(1-alpha[:,:,None])+ta*alpha[:,:,None]
base_np=reg
TREE_LIGHTS=[]; rngl=random.Random(20261225)
cols=[(255,70,60),(70,140,255),(80,255,140),(255,190,70),(255,110,220)]
tries=0
while len(TREE_LIGHTS)<46 and tries<6000:
    tries+=1; lx=rngl.uniform(0.14,0.86); ly=rngl.uniform(0.08,0.88)
    if alpha[int(ly*TH),int(lx*TW)]>0.75:
        TREE_LIGHTS.append((TX+lx*TW,TY+ly*TH,rngl.uniform(0,6.283),rngl.choice(cols)))
print("QC pohon asli lampu warna-warni",len(TREE_LIGHTS))
# --- API TERBARU NO MOVE mulut tungku x880-988 y415-501 ---
FX,FY,FW,FH=880,415,108,86
subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-i","api-terbaru-pexels7330824.mp4",
 "-vf",f"crop=668:530:335:115,scale={FW}:{FH},fps={FPS}","-frames:v","300",
 "-c:v","rawvideo","-pix_fmt","rgb24","-f","rawvideo","api.raw"],check=True)
raw=np.fromfile("api.raw",dtype=np.uint8); n=len(raw)//(FW*FH*3)
raw=raw[:300*FW*FH*3].reshape(300,FH,FW,3).astype(np.float32)
def grade(a):
    l=a.mean(axis=2,keepdims=True); return (l+(a-l)*0.88)*np.array([0.80,0.64,0.48],dtype=np.float32)
plate=grade(np.percentile(raw[::3],10,axis=0))
raw=raw*np.array([0.94,0.72,0.48],dtype=np.float32)
yy,xx=np.mgrid[0:FH,0:FW].astype(np.float32)
shadow=(0.72+0.28*np.exp(-(((xx-FW*0.52)/(FW*0.42))**2+((yy-FH*0.62)/(FH*0.55))**2)))[:,:,None]
plate=plate*shadow
mi=Image.new("L",(FW,FH),0)
ImageDraw.Draw(mi).rounded_rectangle([3,3,FW-4,FH-4],radius=7,fill=255)
mask=(np.asarray(mi.filter(ImageFilter.GaussianBlur(2)),dtype=np.float32)/255.0)[:,:,None]
LOOP,XF,OFF=250,50,113
def fire_frame(i):
    j=(i+OFF)%LOOP
    if j<LOOP-XF: src=raw[j+XF]
    else:
        a=(j-(LOOP-XF)+1)/(XF+1); src=raw[j+XF]*(1-a)+raw[j-(LOOP-XF)]*a
    src=src*shadow; lum=src.max(axis=2,keepdims=True)
    al=np.clip((lum-95)/90,0,1)**1.1
    return plate*(1-al)+src*al
# --- hujan hanya kaca jendela lengkung daun tropis ---
panes=[[(180,360),(205,180),(275,95),(380,72),(468,80),(468,578),(215,592),(185,500)],[(492,120),(575,155),(655,235),(700,360),(680,495),(610,540),(492,552)]]
gm=Image.new("L",(W,H),0); gd=ImageDraw.Draw(gm)
for p in panes: gd.polygon(p,fill=255)
glass_np=np.asarray(gm)>0
rng=random.Random(20261215); flakes=[]
for _ in range(260):
    poly=rng.choice(panes); xs=[p[0] for p in poly]; ys=[p[1] for p in poly]
    top,bot,left,right=min(ys),max(ys),min(xs),max(xs); span=(bot-top)+30; width=(right-left)+16
    flakes.append(dict(x0=rng.uniform(left,right),y0=rng.uniform(top,bot),top=top,span=span,left=left,width=width,
      vy=rng.choice([90,120,150,180])*span/60.0/10.0,vx=rng.choice([1,2])*width/60.0,
      r=rng.uniform(7,15),al=rng.randint(35,95),sway=rng.uniform(0.5,1.5),cyc=rng.choice([9,12,15]),ph=rng.uniform(0,6.283)))
def draw_particles(frame,t):
    layer=Image.new("RGBA",(W,H),(0,0,0,0)); d=ImageDraw.Draw(layer)
    for f in flakes:
        y=f["top"]-15+((f["y0"]-f["top"]+15+f["vy"]*t)%f["span"])
        x=f["left"]-8+((f["x0"]-f["left"]+8+f["vx"]*t)%f["width"])+f["sway"]*math.sin(2*math.pi*f["cyc"]*t/60+f["ph"])
        r=f["r"]; d.line([x,y,x-2,y+r],fill=(205,225,240,f["al"]),width=1)
    la=np.asarray(layer.filter(ImageFilter.GaussianBlur(0.6)),dtype=np.float32)
    al=(la[:,:,3:4]/255.0)*glass_np[:,:,None]
    return frame*(1-al)+la[:,:,:3]*al
def belly(frame,cx,cy,rx,ry,amp,phase):
    x0,x1,y0,y1=int(cx-rx),int(cx+rx),int(cy-ry),int(cy+ry)
    reg=frame[y0:y1,x0:x1]; h,w=reg.shape[:2]
    gy,gx=np.mgrid[0:h,0:w].astype(np.float32)
    weight=np.clip(1-(((gx-w/2)/(w/2))**2+((gy-h/2)/(h/2))**2),0,1)**1.5
    src_y=np.clip(gy-amp*phase*weight,0,h-1.001)
    yi=src_y.astype(np.int32); frac=(src_y-yi)[:,:,None]
    frame[y0:y1,x0:x1]=reg[yi,np.arange(w)[None,:]]*(1-frac)+reg[yi+1,np.arange(w)[None,:]]*frac
    return frame
try: FONT=ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",17)
except Exception: FONT=ImageFont.load_default()
def draw_subscribe(img,t):
    al=int(255*(0.75+0.20*math.sin(2*math.pi*t/3.0)))
    layer=Image.new("RGBA",(W,H),(0,0,0,0)); d=ImageDraw.Draw(layer)
    x1,y1,x0,y0=W-24,H-24,W-24-152,H-24-38
    d.rounded_rectangle([x0,y0,x1-44,y1],radius=10,fill=(204,0,0,al))
    d.text(((x0+x1-44)/2,(y0+y1)/2),"SUBSCRIBE",font=FONT,fill=(255,255,255,al),anchor="mm")
    cx,cy,r=x1-20,(y0+y1)//2,17
    d.ellipse([cx-r,cy-r,cx+r,cy+r],fill=(255,255,255,al))
    d.polygon([(cx-7,cy+5),(cx-4,cy-6),(cx+4,cy-6),(cx+7,cy+5)],fill=(60,60,60,al))
    d.ellipse([cx-3,cy-10,cx+3,cy-5],fill=(60,60,60,al)); d.ellipse([cx-3,cy+6,cx+3,cy+11],fill=(60,60,60,al))
    out=img.convert("RGBA"); out.alpha_composite(layer); return np.asarray(out.convert("RGB"))
# Jo 2026-12-15: kembang-kempis perut LEBIH CEPAT (anjing 13->20 napas/menit = 3,0 dtk/napas,
# kucing 17->25 napas/menit = 2,4 dtk/napas; bilangan bulat per 60 dtk = loop seamless)
DOG_P,CAT_P=60/20,60/25
def compose(i):
    t=i/FPS; frame=base_np.copy()
    comp=fire_frame(i); region=frame[FY:FY+FH,FX:FX+FW]
    frame[FY:FY+FH,FX:FX+FW]=region*(1-mask)+comp*mask
    frame=draw_particles(frame,t)
    # kembang-kempis KUAT + LEBIH CEPAT: anjing 9.5px/3,0dtk kucing 6.8px/2,4dtk, torso saja
    frame=belly(frame,500,585,85,32,9.5,0.5+0.5*math.sin(2*math.pi*t/DOG_P+0.4))
    frame=belly(frame,790,600,65,26,6.8,0.5+0.5*math.sin(2*math.pi*t/CAT_P+2.1))
    # asap kopi mug (1075,665)
    layer=Image.new("L",(W,H),0); d=ImageDraw.Draw(layer)
    for k in range(5):
        ph=((t/4.0)+k/5.0)%1.0; cx=1075+6*math.sin(ph*6.28+k); cy=650-ph*70
        r=3+ph*11; d.ellipse([cx-r,cy-r*1.5,cx+r,cy+r*1.5],fill=int(90*math.sin(math.pi*ph)))
    la=np.asarray(layer.filter(ImageFilter.GaussianBlur(4)),dtype=np.float32)/255.0
    frame=frame*(1-la[:,:,None])+235.0*la[:,:,None]
    # lampu warna-warni kerlip periode 3dtk
    glow=Image.new("RGBA",(W,H),(0,0,0,0)); gd2=ImageDraw.Draw(glow)
    for lx,ly,lph,lcol in TREE_LIGHTS:
        al=int(130+115*math.sin(2*math.pi*t/3.0+lph))
        gd2.ellipse([lx-4.5,ly-4.5,lx+4.5,ly+4.5],fill=lcol+(max(al,0),))
        gd2.ellipse([lx-1.6,ly-1.6,lx+1.6,ly+1.6],fill=(255,255,240,255))
    ga=np.asarray(glow.filter(ImageFilter.GaussianBlur(2.5)),dtype=np.float32)
    a=(ga[:,:,3:4]/255.0)*0.8; frame=frame*(1-a)+ga[:,:,:3]*a
    return draw_subscribe(Image.fromarray(np.clip(frame,0,255).astype(np.uint8)),t)
if os.environ.get("STILL"):
    for i in (0,1,75,299):
        Image.fromarray(compose(i)).save(f"still-rumahpohon-{i}.jpg",quality=92)
    print("still ok"); sys.exit(0)
out=os.environ.get("OUT","asmr-live-TEMA-RUMAH-POHON-60dtk.mp4")
p=subprocess.Popen(["ffmpeg","-hide_banner","-loglevel","error","-y","-f","rawvideo","-pix_fmt","rgb24",
 "-s",f"{W}x{H}","-r",str(FPS),"-i","-","-i","suara-tetap-v2.m4a","-t",str(DUR),
 "-c:v","libx264","-pix_fmt","yuv420p","-preset",os.environ.get("PRESET","medium"),"-crf",os.environ.get("CRF","18"),
 "-tune","stillimage","-g","50","-keyint_min","50","-sc_threshold","0",
 "-b:v","3000k","-maxrate","3000k","-bufsize","6000k","-c:a","copy","-movflags","+faststart",out],stdin=subprocess.PIPE)
ph=[0.5+0.5*math.sin(2*math.pi*(i/FPS)/DOG_P+0.4) for i in range(250)]
IP,IT=int(np.argmax(ph)),int(np.argmin(ph)); qc={}
for i in range(FPS*DUR):
    fr=compose(i)
    if i in (0,1,IP,IT,75,FPS*DUR-1): qc[i]=fr.astype(np.float32); Image.fromarray(fr).save(f"qc-rumahpohon-{i}.jpg",quality=92)
    p.stdin.write(fr.tobytes())
p.stdin.close(); rc=p.wait(); assert rc==0 and os.path.getsize(out)>500000,rc
def diff(a,b,box):
    y0,y1,x0,x1=box; return float(np.abs(a[y0:y1,x0:x1]-b[y0:y1,x0:x1]).mean())
a,b=qc[0],qc[75]
print("QC dinding diff 0",diff(a,b,(60,180,1120,1200)))
print("QC mullion diff 0",diff(a,b,(150,450,472,490)))
print("QC kaca hujan antar-frame >0",diff(qc[0],qc[1],(100,500,220,450)))
print("QC perut anjing puncak-lembah",diff(qc[IP],qc[IT],(553,617,415,585)))
print("QC karpet diff 0",diff(a,b,(665,712,300,600)))
r=subprocess.run(["ffmpeg","-hide_banner","-i",out,"-vn","-af","silencedetect=noise=-50dB:d=0.02","-f","null","-"],capture_output=True,text=True)
print("QC silencedetect",re.findall(r"silence_start: [\d.]+",r.stderr) or "0 jeda")
r=subprocess.run(["ffprobe","-v","error","-select_streams","v:0","-show_entries","packet=flags","-of","csv",out],capture_output=True,text=True)
print("QC keyframe count",r.stdout.count("K"),"dur",DUR)
print(out,os.path.getsize(out))
