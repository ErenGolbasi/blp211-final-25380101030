"""VoxCPM2 modelini 8 baglantiyla indirir: yuzde, hiz ve kalan sureyi gosterir.
Kapatilip yeniden acilirsa kaldigi yerden surer; sonunda dosyayi dogrular."""
import hashlib, json, os, shutil, sys, threading, time, urllib.request
from collections import deque
from pathlib import Path
from queue import Queue, Empty

REPO = "openbmb/VoxCPM2"
OUT = Path(r"C:\Users\Excalibur\AI\okibi-vox\models\VoxCPM2")
PART = 8 * 1024 * 1024
UA = {"User-Agent": "okibi-indirici"}
os.system("")  # Windows terminalinde renk/satir kodlari

def get(url, headers=None, timeout=30):
    return urllib.request.urlopen(urllib.request.Request(url, headers={**UA, **(headers or {})}), timeout=timeout)

while True:
    try:
        info = json.load(get(f"https://huggingface.co/api/models/{REPO}?blobs=true")); break
    except Exception:
        print("internet bekleniyor...", flush=True); time.sleep(5)
files = [(f["rfilename"], f.get("size") or 0, (f.get("lfs") or {}).get("sha256")) for f in info["siblings"]
         if not f["rfilename"].startswith(("assets/", ".git")) ]
files.sort(key=lambda f: f[1])
total = sum(f[1] for f in files)
lock = threading.Lock(); done_bytes = 0; note = ""; retries = 0
jobs = Queue(); states = {}
OUT.mkdir(parents=True, exist_ok=True)
for name, size, sha in files:
    target = OUT / name; target.parent.mkdir(parents=True, exist_ok=True)
    if target.exists() and target.stat().st_size == size:
        done_bytes += size; continue
    part, log = target.with_name(target.name + ".part"), target.with_name(target.name + ".json")
    have = set(json.loads(log.read_text())) if log.exists() and part.exists() else set()
    if not part.exists():
        with open(part, "wb") as f: f.truncate(size)
    count = max(1, -(-size // PART))
    states[name] = dict(part=part, log=log, have=have, count=count, size=size, sha=sha, target=target)
    for i in range(count):
        length = min(PART, size - i * PART)
        if i in have: done_bytes += length
        else: jobs.put((name, i, length))

def worker():
    global done_bytes, retries
    while True:
        try: name, i, length = jobs.get_nowait()
        except Empty: return
        s = states[name]; got = 0
        while got < length:
            try:
                begin = i * PART + got
                with get(f"https://huggingface.co/{REPO}/resolve/main/{name}", {"Range": f"bytes={begin}-{i * PART + length - 1}"}) as r, open(s["part"], "r+b") as f:
                    if length and r.status not in (200, 206): raise OSError(r.status)
                    f.seek(begin)
                    while got < length:
                        data = r.read(min(65536, length - got))
                        if not data: break
                        f.write(data); got += len(data)
                        with lock: done_bytes += len(data)
            except Exception:
                with lock: retries += 1
                time.sleep(3)
        with lock:
            s["have"].add(i); s["log"].write_text(json.dumps(sorted(s["have"])))

threads = [threading.Thread(target=worker, daemon=True) for _ in range(8)]
print(f"\nVoxCPM2 ses modeli  -  toplam {total/1e9:.2f} GB\n", flush=True)
[t.start() for t in threads]
seen = deque(); 
while any(t.is_alive() for t in threads):
    now = time.time(); seen.append((now, done_bytes))
    while now - seen[0][0] > 15: seen.popleft()
    speed = (done_bytes - seen[0][1]) / max(.5, now - seen[0][0])
    left = (total - done_bytes) / speed if speed > 1000 else None
    pct = done_bytes / total * 100
    eta = "?" if left is None else (f"{int(left//3600)}sa {int(left%3600//60)}dk" if left > 3600 else f"{int(left//60)}dk {int(left%60)}sn")
    # Satir pencereye sigdirilir; yoksa her saniye alta yeni satir eklenir.
    wide = shutil.get_terminal_size((80, 20)).columns - 1
    text = f" %{pct:.1f} {done_bytes/1e9:.2f}/{total/1e9:.2f}GB {speed/1e6:.1f}MB/sn kalan {eta}"
    room = min(30, wide - len(text) - 3)
    bar = f"[{'#' * int(pct / 100 * room):<{room}}]" if room >= 6 else ""
    print("\r\033[2K" + (bar + text)[:wide], end="", flush=True)
    time.sleep(1)
print("\n\nDosyalar dogrulaniyor...", flush=True)
ok = True
for name, s in states.items():
    if s["sha"]:
        h = hashlib.sha256()
        with open(s["part"], "rb") as f:
            for block in iter(lambda: f.read(1 << 22), b""): h.update(block)
        if h.hexdigest() != s["sha"]:
            print("BOZUK:", name, "- yeniden calistirin"); s["log"].unlink(missing_ok=True); ok = False; continue
    os.replace(s["part"], s["target"]); s["log"].unlink(missing_ok=True)
print("INDIRME BITTI" if ok else "EKSIK VAR", flush=True)
