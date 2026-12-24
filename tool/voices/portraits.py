"""Seslerin çizim portrelerini üretir (gerçek kişi değildir).

portraits/<ses>.png gülümser, portraits/<ses>_talk.png konuşur; uygulama ses
çalarken ikisini dönüşümlü gösterir.

SVG burada yazılır, resme Microsoft Edge (penceresiz) çevirir.
Çalıştırma: python portraits.py [ses ...]
"""

import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).parent
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
SIZE = 384

# bg: zemin (açık, koyu) · skin: (açık, ana, gölge) · hair: (açık, ana, koyu)
PEOPLE = {
    "tr_ada": dict(bg=("#ff9ecb", "#7b2cbf"), skin=("#ffdcc0", "#f3bd97", "#d28f6b"),
                   hair=("#8a5236", "#5a2f1e", "#371a10"), eye="#6b4226", top=("#ff7a68", "#d94a4f"),
                   lips="#d9566a", style="long", female=True),
    "tr_kaan": dict(bg=("#7fe3d4", "#1f5f8b"), skin=("#f6cfa9", "#e3ab80", "#b97d56"),
                    hair=("#46342b", "#2a1d18", "#150d0a"), eye="#4a3020", top=("#34507c", "#1d3054"),
                    lips="#b9675c", style="short", female=False, stubble=0.34),
    "en_emma": dict(bg=("#ffd98a", "#d9653b"), skin=("#ffe6d6", "#f8cdb5", "#dba084"),
                    hair=("#e0793f", "#b44d1f", "#7c2f10"), eye="#3f7a58", top=("#2f8f7a", "#176152"),
                    lips="#cf5a5a", style="bob", female=True, freckles=True),
    "en_george": dict(bg=("#a9c4ff", "#3a3f8f"), skin=("#fbdcc6", "#ecbc9e", "#c48b6d"),
                      hair=("#b9b4b4", "#8a8486", "#5c5759"), eye="#48759c", top=("#6d4a3a", "#44291e"),
                      lips="#b86a62", style="side", female=False, beard=True, glasses=True),
    "de_lena": dict(bg=("#d3b2ff", "#5b3fb0"), skin=("#ffe3cf", "#f6c8a9", "#d79b79"),
                    hair=("#ffe19a", "#e6b356", "#b07f2d"), eye="#3f78b0", top=("#ffc857", "#e09a2b"),
                    lips="#d65f73", style="bun", female=True),
    "de_jonas": dict(bg=("#ffb48a", "#8b2f6b"), skin=("#a86f4b", "#83502f", "#5b341d"),
                     hair=("#3a2a26", "#1d1311", "#0d0807"), eye="#2e1a10", top=("#f2efe9", "#bfb8c9"),
                     lips="#8d4640", style="curly", female=False, stubble=0.25),
}

FACE = "M178 208 C176 140 206 112 256 112 C306 112 336 140 334 208 C333 262 316 300 288 322 C268 337 244 337 224 322 C196 300 179 262 178 208 Z"
FACE_M = "M176 206 C174 138 204 110 256 110 C308 110 338 138 336 206 C336 256 328 296 298 322 C274 340 238 340 214 322 C184 296 176 256 176 206 Z"


def gradient(name: str, colors: tuple, direction="x1='0' y1='0' x2='0' y2='1'") -> str:
    step = 100 / (len(colors) - 1)
    stops = "".join(f"<stop offset='{i * step:.0f}%' stop-color='{c}'/>" for i, c in enumerate(colors))
    return f"<linearGradient id='{name}' {direction}>{stops}</linearGradient>"


def hair_back(p: dict) -> str:
    return {
        "long": "<path fill='url(#hb)' d='M256 74 C158 70 128 150 138 232 C144 290 112 330 124 398 C134 446 190 440 210 420 L302 420 C324 442 380 446 389 398 C400 330 368 290 374 232 C384 150 354 70 256 74 Z'/>",
        "bob": "<path fill='url(#hb)' d='M256 78 C164 74 134 142 138 224 C140 272 132 304 150 334 C166 354 204 346 214 330 L298 330 C310 348 348 354 362 334 C380 304 372 272 374 224 C378 142 348 74 256 78 Z'/>",
        "bun": "<ellipse cx='256' cy='66' rx='54' ry='46' fill='url(#hb)'/><path fill='none' stroke='{2}' stroke-opacity='.45' stroke-width='4' d='M214 66 C232 40 284 40 298 70 M226 88 C246 62 276 60 290 84'/><path fill='url(#hb)' d='M256 88 C178 86 156 146 162 214 L350 214 C356 146 334 86 256 88 Z'/>".replace("{2}", p["hair"][2]),
        "curly": "<g fill='url(#hb)'>" + "".join(
            f"<circle cx='{x}' cy='{y}' r='{r}'/>" for x, y, r in
            [(182, 164, 26), (178, 136, 28), (196, 108, 30), (224, 90, 32), (256, 84, 34), (288, 90, 32), (316, 108, 30), (334, 136, 28), (330, 164, 26)]) + "</g>",
    }.get(p["style"], "<path fill='url(#hb)' d='M256 90 C182 86 160 142 168 214 L344 214 C352 142 330 86 256 90 Z'/>")


def hair_front(p: dict) -> str:
    dark, light = p["hair"][2], p["hair"][0]
    shine = f"<path fill='none' stroke='{light}' stroke-opacity='.75' stroke-linecap='round' stroke-width='7' d='%s'/>"
    line = f"<path fill='none' stroke='{dark}' stroke-opacity='.35' stroke-linecap='round' stroke-width='4' d='%s'/>"
    return {
        # Ortadan ayrılmış, yüzün iki yanından dalgayla inen saç
        "long": "<path fill='url(#hf)' d='M262 84 C200 80 158 116 160 190 C160 236 150 268 156 316 C162 352 152 380 166 412 C184 384 188 346 180 306 C174 268 190 230 206 196 C222 166 248 148 264 112 Z'/>"
                "<path fill='url(#hf)' d='M250 86 C316 78 354 118 352 190 C352 236 362 268 356 316 C350 352 360 380 346 412 C328 384 324 346 332 306 C338 268 326 232 312 198 C298 166 270 146 254 108 Z'/>"
                + shine % "M184 176 C190 146 208 126 232 114" + line % "M172 250 C166 290 178 330 168 372" + line % "M340 250 C346 290 334 330 344 372" + shine % "M330 172 C324 148 312 132 296 120",
        "bob": "<path fill='url(#hf)' d='M256 88 C182 84 152 132 154 208 C154 252 148 284 160 320 C178 318 186 296 182 264 C180 236 180 218 184 196 C224 200 290 192 326 170 C332 200 332 236 330 264 C326 296 334 318 352 320 C364 284 358 252 358 208 C360 132 330 84 256 88 Z'/>"
               + line % "M208 130 C202 152 196 172 190 192" + line % "M246 118 C242 146 236 170 226 194" + line % "M290 122 C294 142 290 164 280 186" + shine % "M190 160 C198 134 216 118 240 110",
        "bun": "<path fill='url(#hf)' d='M256 98 C194 94 168 136 172 212 C184 196 188 176 200 160 C224 158 262 150 286 134 C308 146 324 172 340 212 C344 136 318 94 256 98 Z'/>"
               "<path fill='url(#hf)' d='M176 196 C168 232 172 262 180 286 C188 258 184 230 186 200 Z'/><path fill='url(#hf)' d='M336 196 C344 232 340 262 332 286 C324 258 328 230 326 200 Z'/>"
               + shine % "M196 146 C208 126 228 114 252 112" + line % "M288 134 C276 122 266 112 258 100",
        "short": "<path fill='url(#hf)' d='M170 206 C160 140 180 92 246 82 C262 70 320 74 336 108 C352 130 348 176 342 206 C336 190 334 172 326 156 C304 150 286 140 272 130 C250 148 214 152 192 154 C180 170 178 190 170 206 Z'/>"
                 + shine % "M206 122 C222 106 244 98 266 98" + line % "M272 130 C284 120 296 112 312 108" + line % "M236 144 C244 130 256 118 270 112",
        "side": "<path fill='url(#hf)' d='M170 208 C158 142 186 94 252 88 C316 82 354 122 342 208 C338 190 334 176 328 162 C300 158 250 156 214 126 C204 146 184 162 180 180 C176 190 174 198 170 208 Z'/>"
                + shine % "M236 112 C266 102 296 108 316 126" + line % "M214 126 C240 120 270 124 300 140",
        "curly": "<g fill='url(#hf)'>" + "".join(
            f"<circle cx='{x}' cy='{y}' r='{r}'/>" for x, y, r in
            [(188, 150, 20), (204, 128, 23), (230, 116, 24), (258, 112, 25), (286, 117, 24), (310, 130, 22), (325, 152, 19)]) + "</g>"
            + "".join(f"<path fill='none' stroke='#6a5048' stroke-opacity='.8' stroke-width='3.5' stroke-linecap='round' d='M{x} {y} a9 9 0 0 1 14 -4'/>"
                      for x, y in [(190, 126), (214, 106), (244, 98), (274, 98), (300, 110), (204, 148), (250, 124), (292, 134)]),
    }[p["style"]]


def eyes(p: dict) -> str:
    out = []
    lash = 5.5 if p["female"] else 3.6
    for x, side in ((221, -1), (291, 1)):
        out.append(
            f"<path fill='#fffdfb' d='M{x - 18} 219 Q{x} {201 if p['female'] else 204} {x + 18} 219 Q{x} 232 {x - 18} 219 Z'/>"
            f"<clipPath id='e{x}'><path d='M{x - 18} 219 Q{x} {201 if p['female'] else 204} {x + 18} 219 Q{x} 232 {x - 18} 219 Z'/></clipPath>"
            f"<g clip-path='url(#e{x})'><circle cx='{x}' cy='217' r='10.5' fill='{p['eye']}'/><circle cx='{x}' cy='217' r='10.5' fill='none' stroke='#000' stroke-opacity='.35' stroke-width='2'/>"
            f"<circle cx='{x}' cy='217' r='5' fill='#120a08'/><path d='M{x - 20} 206 h40 v6 q-20 -6 -40 0 Z' fill='#000' opacity='.16'/></g>"
            f"<circle cx='{x + 4}' cy='212.5' r='3.2' fill='#fff'/><circle cx='{x - 4}' cy='221' r='1.6' fill='#fff' opacity='.8'/>"
            f"<path fill='none' stroke='#2a1712' stroke-width='{lash}' stroke-linecap='round' d='M{x - 18} 219 Q{x} {200 if p['female'] else 203} {x + 18} 219'/>"
        )
        if p["female"]:
            end = x + side * 18
            out.append(f"<path fill='none' stroke='#2a1712' stroke-width='4' stroke-linecap='round' d='M{end} 218 q{side * 5} -3 {side * 8} -9'/>")
        # Kaş: hafif kalkık, ilgili bakış
        brow, width = ("M{a} 188 Q{b} 175 {c} 192", 5.5) if p["female"] else ("M{a} 188 Q{b} 177 {c} 192", 8.5)
        out.append(f"<path fill='none' stroke='{p['hair'][1]}' stroke-width='{width}' stroke-linecap='round' d='"
                   + brow.format(a=x - side * 18, b=x + side * 6, c=x + side * 23) + "'/>")
    return "".join(out)


def portrait(p: dict, talk: bool) -> str:
    light, skin, shade = p["skin"]
    face = FACE if p["female"] else FACE_M
    parts = [
        "<defs>", gradient("bg", p["bg"], "x1='0' y1='0' x2='1' y2='1'"),
        gradient("sk", (light, skin, skin)), gradient("nk", (shade, skin)),
        gradient("hb", (p["hair"][1], p["hair"][2])), gradient("hf", (p["hair"][0], p["hair"][1], p["hair"][1])),
        gradient("tp", p["top"]),
        f"<radialGradient id='glow' cx='50%' cy='40%' r='55%'><stop offset='0' stop-color='#fff' stop-opacity='.45'/><stop offset='1' stop-color='#fff' stop-opacity='0'/></radialGradient>",
        f"<clipPath id='fc'><path d='{face}'/></clipPath><filter id='b6'><feGaussianBlur stdDeviation='6'/></filter><filter id='b10'><feGaussianBlur stdDeviation='10'/></filter>",
        "</defs>",
        "<rect width='512' height='512' fill='url(#bg)'/><rect width='512' height='512' fill='url(#glow)'/>",
        hair_back(p),
    ]
    # Omuzlar ve boyun; gövde yukarı alınır ki boyun kısa dursun
    parts.append("<g transform='translate(0 -36)'>")
    wide = 0 if p["female"] else 22
    parts.append(f"<path fill='url(#tp)' d='M{76 - wide} 520 C{82 - wide} 428 {150 - wide} 404 208 388 L304 388 C{362 + wide} 404 {430 + wide} 428 {436 + wide} 520 Z'/>")
    neck = 30 if p["female"] else 40
    parts.append(f"<path fill='url(#nk)' d='M{256 - neck} 296 L{256 - neck} 372 C{256 - neck} 392 {206 - wide / 2} 392 {200 - wide / 2} 398 C226 436 286 436 {312 + wide / 2} 398 C{306 + wide / 2} 392 {256 + neck} 392 {256 + neck} 372 L{256 + neck} 296 Z'/>")
    parts.append(f"<path fill='none' stroke='#000' stroke-opacity='.14' stroke-width='5' d='M{200 - wide / 2} 398 C226 438 286 438 {312 + wide / 2} 398'/>")
    parts.append(f"</g><path d='M{256 - neck} 318 Q256 366 {256 + neck} 318 L{256 + neck} 330 Q256 384 {256 - neck} 330 Z' fill='{shade}' opacity='.55' filter='url(#b6)'/>")
    # Kulaklar, yüz, yumuşak gölge ve ışık
    for x, flip in ((174, 1), (338, -1)):
        parts.append(f"<ellipse cx='{x}' cy='226' rx='15' ry='24' fill='{skin}'/><path d='M{x - 4 * flip} 214 q{8 * flip} 10 0 24' fill='none' stroke='{shade}' stroke-width='4' stroke-linecap='round'/>")
    parts.append(f"<path fill='url(#sk)' d='{face}'/><g clip-path='url(#fc)'>")
    parts.append(f"<path d='M168 120 C240 150 180 300 256 345 L160 350 Z' fill='{shade}' opacity='.28' filter='url(#b10)'/>"
                 f"<path d='M180 130 Q256 170 334 130 L340 176 Q256 196 176 180 Z' fill='{shade}' opacity='.35' filter='url(#b10)'/>"
                 f"<ellipse cx='292' cy='166' rx='40' ry='22' fill='{light}' opacity='.6' filter='url(#b10)'/>")
    blush = ".26" if p["female"] else ".12"
    parts.append(f"<ellipse cx='204' cy='256' rx='21' ry='13' fill='#ff5f6d' opacity='{blush}' filter='url(#b6)'/><ellipse cx='308' cy='256' rx='21' ry='13' fill='#ff5f6d' opacity='{blush}' filter='url(#b6)'/>")
    if p.get("beard"):
        parts.append("<path fill='url(#hf)' d='M170 226 C184 252 192 262 208 264 C226 250 286 250 304 264 C320 262 328 252 342 226 L346 350 L166 350 Z M222 278 Q256 270 290 278 Q284 308 256 308 Q228 308 222 278 Z' fill-rule='evenodd'/>")
    if p.get("stubble"):
        parts.append(f"<path fill='{p['hair'][1]}' opacity='{p['stubble']}' filter='url(#b6)' d='M168 240 C186 268 200 274 216 266 C234 256 278 256 296 266 C312 274 326 268 344 240 L350 352 L162 352 Z M226 280 Q256 274 286 280 Q280 304 256 304 Q232 304 226 280 Z' fill-rule='evenodd'/>")
    parts.append("</g>")
    if p.get("freckles"):
        parts.append("".join(f"<circle cx='{x}' cy='{y}' r='2' fill='#b5653c' opacity='.55'/>" for x, y in
                             [(208, 243), (217, 249), (201, 251), (226, 243), (304, 243), (295, 249), (311, 251), (286, 243), (250, 238), (262, 240)]))
    # Burun, konuşurken gülümseyen ağız
    parts.append(f"<path d='M252 214 C250 232 245 240 246 247 Q256 255 266 247' fill='none' stroke='{shade}' stroke-width='5' stroke-linecap='round' stroke-linejoin='round'/><ellipse cx='260' cy='237' rx='4' ry='7' fill='{light}' opacity='.8'/>")
    if talk:
        parts.append(f"<path d='M227 279 Q256 288 285 279 Q280 306 256 306 Q232 306 227 279 Z' fill='#7a1f2b'/><path d='M232 281.5 Q256 289 280 281.5 L277 290 Q256 296 235 290 Z' fill='#fff'/><path d='M241 301 Q256 293 271 301 Q264 306 256 306 Q248 306 241 301 Z' fill='#e8707c'/>"
                     f"<path d='M225 279 Q242 273 256 277 Q270 273 287 279 Q256 288 225 279 Z' fill='{p['lips']}'/><path d='M230 291 Q236 309 256 309 Q276 309 282 291' fill='none' stroke='{p['lips']}' stroke-width='5' stroke-linecap='round'/>")
    else:
        parts.append(f"<path d='M224 280 Q242 283 249 281 Q256 284 263 281 Q270 283 288 280 Q276 301 256 301 Q236 301 224 280 Z' fill='{p['lips']}'/>"
                     "<path d='M224 280 Q256 296 288 280' fill='none' stroke='#6a1c27' stroke-opacity='.7' stroke-width='3.5' stroke-linecap='round'/>")
    parts.append(f"<path d='M219 276 q-4 3 -5 7 M293 276 q4 3 5 7' fill='none' stroke='{shade}' stroke-width='3.5' stroke-linecap='round'/>")
    parts.append(eyes(p))
    parts.append(hair_front(p))
    if p.get("glasses"):
        parts.append("<g fill='#fff' fill-opacity='.1' stroke='#2b2231' stroke-width='6'><rect x='193' y='196' width='54' height='44' rx='17'/><rect x='265' y='196' width='54' height='44' rx='17'/><path d='M247 212 Q256 206 265 212 M193 212 L172 208 M319 212 L340 208' fill='none'/></g>")
    # Kıyafet ayrıntısı ve küpe
    if not p["female"]:
        c = p["top"][1]
        parts.append(f"<path transform='translate(0 -36)' d='M194 396 L176 414 L214 456 L256 432 L298 456 L336 414 L318 396 C300 428 212 428 194 396 Z' fill='url(#tp)' stroke='{c}' stroke-width='4' stroke-linejoin='round'/>")
    else:
        parts.append("<circle cx='172' cy='258' r='6' fill='#ffd98a'/><circle cx='340' cy='258' r='6' fill='#ffd98a'/>" if p["style"] == "bun" else "")
    return f"<svg xmlns='http://www.w3.org/2000/svg' width='{SIZE}' height='{SIZE}' viewBox='58 14 396 396'>{''.join(parts)}</svg>"


def main() -> None:
    out = HERE / "portraits"
    out.mkdir(exist_ok=True)
    for name in sys.argv[1:] or PEOPLE:
        for talk in (False, True):
            target = out / f"{name}{'_talk' if talk else ''}.png"
            with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
                page = Path(folder) / "p.html"
                page.write_text(f"<body style='margin:0'>{portrait(PEOPLE[name], talk)}</body>", "utf-8")
                subprocess.run([EDGE, "--headless", "--disable-gpu", f"--user-data-dir={folder}/edge", "--hide-scrollbars",
                                f"--screenshot={target}", f"--window-size={SIZE},{SIZE}", page.as_uri()],
                               check=True, capture_output=True, timeout=60)
            print(target.name, target.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
