import base64, math, os, subprocess
from PIL import Image, ImageDraw, ImageFilter
D=os.path.dirname(os.path.abspath(__file__)); os.chdir(D)
for f in os.listdir(D):
    if f.endswith(".b64"):
        open(f[:-4],"wb").write(base64.b64decode(open(f).read()))
# scene: base, fire box (x,y,w,h) TERKUNCI NO MOVE, bellies [(cx,cy,rx,ry,phase,period)]
SCENES={
 "perpustakaan":("base-perpustakaan.jpg",(618,362,262,214),[(575,622,150,52,0,4.0),(855,628,105,40,1.7,3.2)]),
 "dapur":("base-dapur.jpg",(800,382,212,158),[(665,562,135,55,0.6,4.4),(925,630,105,42,2.2,3.4)]),
 "rumahbatu":("base-rumahbatu.jpg",(185,268,305,272),[(430,605,170,58,0,4.6),(855,592,165,55,1.9,3.6)]),
}
FPS,DUR=25,30
def belly(frame,cx,cy,rx,ry,amp):
    # amp 0..1: perut naik jelas, skala vertikal region hingga +9%, jangkar bawah
    x0,y0,x1,y1=int(cx-rx),int(cy-ry),int(cx+rx),int(cy+ry)
    reg=frame.crop((x0,y0,x1,y1)); w,h=reg.size; nh=int(h*(1+0.09*amp))
    scaled=reg.resize((w,nh),Image.LANCZOS).crop((0,nh-h,w,nh))
    mask=Image.new("L",(w,h),0); ImageDraw.Draw(mask).ellipse([4,4,w-4,h-4],fill=255)
    mask=mask.filter(ImageFilter.GaussianBlur(10))
    frame.paste(scaled,(x0,y0),mask)
for name,(base,fire,bellies) in SCENES.items():
    im=Image.open(base).convert("RGB").resize((1280,720),Image.LANCZOS)
    fx,fy,fw,fh=fire
    # api: crop tetap, posisi TIDAK PERNAH berubah; loop silang 10 dtk mulus
    subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-stream_loop","-1","-t",str(DUR),"-i","api.mp4",
      "-filter_complex",f"[0:v]split[a][b];[a]trim=0:10,setpts=PTS-STARTPTS[x];[b]trim=10:20,setpts=PTS-STARTPTS[y];[x][y]xfade=transition=fade:duration=1:offset=9,scale={fw}:{fh},fps={FPS}[v]",
      "-map","[v]","-c:v","rawvideo","-pix_fmt","rgb24",f"api-{name}.raw"],check=True)
    raw=open(f"api-{name}.raw","rb").read(); fsize=fw*fh*3
    out=f"asmr-{name}-anjing-kucing-PREVIEW-30dtk.mp4"
    p=subprocess.Popen(["ffmpeg","-hide_banner","-loglevel","error","-y","-f","rawvideo","-pix_fmt","rgb24","-s","1280x720","-r",str(FPS),"-i","-",
      "-i",f"suara-{name}.mp3","-t",str(DUR),"-c:v","libx264","-pix_fmt","yuv420p","-crf","20","-preset","medium","-c:a","aac","-b:a","160k","-shortest",out],stdin=subprocess.PIPE)
    for i in range(FPS*DUR):
        t=i/FPS; frame=im.copy()
        off=(i%(FPS*10))*fsize
        frame.paste(Image.frombytes("RGB",(fw,fh),raw[off:off+fsize]),(fx,fy))
        for cx,cy,rx,ry,ph,per in bellies:
            amp=0.5+0.5*math.sin(2*math.pi*t/per+ph)
            belly(frame,cx,cy,rx,ry,amp)
        if i in (0,FPS*15,FPS*DUR-1):
            frame.save(f"qc-{name}-{i//FPS}.jpg",quality=90)
        p.stdin.write(frame.tobytes())
    p.stdin.close(); p.wait()
    print(out,"fire locked at",fire)
