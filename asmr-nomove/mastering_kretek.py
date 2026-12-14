import base64, json, os, re, subprocess
D=os.path.dirname(os.path.abspath(__file__)); os.chdir(D)
for f in os.listdir(D):
    if f.endswith(".b64"):
        open(f[:-4],"wb").write(base64.b64decode(open(f).read()))
# Mastering kretek (skill audio-mixing-mastering + cover-nyanyi + bersih-video-otomatis):
# bersih ringan saja (afftdn kecil, bukan nr=14), kompresor lembut ratio 2.5 attack lambat
# (bukan ratio 6 pumping), kretek detail diturunkan 0.35->0.16 agar desis tidak kayak hujan,
# loudnorm 2-pass linear target ASMR tidur -20 LUFS TP -3 (bukan -22 single-pass dynamic
# yang bikin suara jelek/pumping, bukan -14 bersih-video yang terlalu keras buat tidur).
CHAIN=("[0:a]volume=1.0[a0];[1:a]volume=0.16[a1];[a0][a1]amix=inputs=2:normalize=0,"
 "highpass=f=70,afftdn=nr=6:nf=-45,lowshelf=f=200:g=2,equalizer=f=3500:t=q:w=1:g=1,"
 "highshelf=f=7000:g=-4,lowpass=f=9500,"
 "acompressor=threshold=-26dB:ratio=2.5:attack=20:release=600")
def run(args): return subprocess.run(args,capture_output=True,text=True)
# pass 1: ukur
r=run(["ffmpeg","-hide_banner","-t","62","-i","suara-api-utama.mp3",
 "-stream_loop","-1","-t","62","-i","suara-kretek.mp3","-filter_complex",
 CHAIN+",loudnorm=I=-20:TP=-3:LRA=4:print_format=json[a]","-map","[a]","-f","null","-"])
m=re.search(r"\{\s*\"input_i\".*?\}",r.stderr,re.S); meas=json.loads(m.group(0))
print("QC ukur pass1",meas)
# pass 2: linear dengan measured_*
ln=(f"loudnorm=I=-20:TP=-3:LRA=4:measured_I={meas['input_i']}:measured_TP={meas['input_tp']}"
 f":measured_LRA={meas['input_lra']}:measured_thresh={meas['input_thresh']}"
 f":offset={meas['target_offset']}:linear=true")
subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y",
 "-t","62","-i","suara-api-utama.mp3","-stream_loop","-1","-t","62","-i","suara-kretek.mp3",
 "-filter_complex",CHAIN+f",{ln},alimiter=limit=0.708,aresample=48000,atrim=0:60[a]",
 "-map","[a]","-c:a","aac","-b:a","192k","suara-nomove.m4a"],check=True)
# render video sama persis (no-move), blok audio lama dibuang, pakai suara mastering
src=open("render_nomove.py").read()
src=re.sub(r"# --- SUARA.*?out=", 'out="asmr-live-api-NOMOVE-MASTERING-kretek-60dtk.mp4"\n#', src, flags=re.S)
src=src.replace('out="asmr-live-api-NOMOVE-hujan-jendela-kretek-halus-60dtk.mp4"',
                'out="asmr-live-api-NOMOVE-MASTERING-kretek-60dtk.mp4"')
open("render_mastering.py","w").write(src)
subprocess.run(["python3","render_mastering.py"],check=True)
# QC ukur final: loudness + desis band tinggi vs band kretek
out="asmr-live-api-NOMOVE-MASTERING-kretek-60dtk.mp4"
r=run(["ffmpeg","-hide_banner","-i",out,"-vn","-af","loudnorm=print_format=json","-f","null","-"])
print("QC final loudnorm",re.search(r"\{\s*\"input_i\".*?\}",r.stderr,re.S).group(0))
for name,f in [("desis-8-12k","highpass=f=8000,lowpass=f=12000"),("kretek-1-4k","highpass=f=1000,lowpass=f=4000")]:
    r=run(["ffmpeg","-hide_banner","-i",out,"-vn","-af",f+",volumedetect","-f","null","-"])
    print("QC",name,re.findall(r"mean_volume: [-\d.]+ dB",r.stderr))
print(out,os.path.getsize(out))
