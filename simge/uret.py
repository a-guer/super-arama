#!/usr/bin/env python3
"""Super Arama simgesini üretir: simge/AppIcon.icon (Icon Composer biçimi; derle.sh actool ile
Assets.car + AppIcon.icns yapar) ve önizleme için simge/onizleme.svg.

Büyüteç: halkası uygulamanın ışıltısındaki konik geçiş (mavi → kırmızı → sarı → yeşil),
sapı cam beyazı. Halkanın altındaki renkli ışıltıyı macOS'un "layer-color" gölgesi verir. Konik geçiş SVG'de yok; halka
küçük yaylarla çizilir. Tuval 1024 pt.

Çalıştır: python3 simge/uret.py
"""
import json, math, os, shutil

KOK = os.path.dirname(os.path.abspath(__file__))
IKON = os.path.join(KOK, "AppIcon.icon")

DURAK = [(0, 0x4285F4), (90, 0xEA4335), (180, 0xFBBC04), (270, 0x34A853), (360, 0x4285F4)]

def _lin(c): c /= 255; return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
def _gam(c): c = max(0.0, min(1.0, c)); return round(255 * (12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055))

def _oklab(h):
    r, g, b = (_lin((h >> s) & 0xFF) for s in (16, 8, 0))
    l = (0.4122214708*r + 0.5363325363*g + 0.0514459929*b) ** (1/3)
    m = (0.2119034982*r + 0.6806995451*g + 0.1073969566*b) ** (1/3)
    s = (0.0883024619*r + 0.2817188376*g + 0.6299787005*b) ** (1/3)
    return (0.2104542553*l + 0.7936177850*m - 0.0040720468*s,
            1.9779984951*l - 2.4285922050*m + 0.4505937099*s,
            0.0259040371*l + 0.7827717662*m - 0.8086757660*s)

def _rgb(L, a, b):
    l = (L + 0.3963377774*a + 0.2158037573*b) ** 3
    m = (L - 0.1055613458*a - 0.0638541728*b) ** 3
    s = (L - 0.0894841775*a - 1.2914855480*b) ** 3
    r = 4.0767416621*l - 3.3077115913*m + 0.2309699292*s
    g = -1.2684380046*l + 2.6097574011*m - 0.3413193965*s
    bb = -0.0041960863*l - 0.7034186147*m + 1.7076147010*s
    return "#%02x%02x%02x" % (_gam(r), _gam(g), _gam(bb))

def renk(aci):
    """Konik geçişte açıya düşen renk (OKLab'da ara değer: aralar çamurlaşmaz)."""
    aci %= 360
    for (a0, h0), (a1, h1) in zip(DURAK, DURAK[1:]):
        if a0 <= aci <= a1:
            t = (aci - a0) / (a1 - a0)
            t = t * t * (3 - 2 * t)  # renkler kendi bölgelerinde biraz daha uzun dursun
            p, q = _oklab(h0), _oklab(h1)
            return _rgb(*(x + (y - x) * t for x, y in zip(p, q)))

# Geometri (pt). Büyütecin bütünü tuvalin ortasında.
MERKEZ = (432, 432)      # halka merkezi
R = 210                  # halka orta çizgisi
KALINLIK = 72
SAP_KALINLIK = 92
SAP_BAS = R + KALINLIK / 2 + SAP_KALINLIK / 2 - 14  # yuvarlak ucu halkanın kenarına biner
SAP_SON = 230
DONUS = -120             # geçişin başlangıç açısı: mavi sol üstte, sarı sağ altta, sapa doğru

def halka(kalinlik, adim=1.0):
    cx, cy = MERKEZ
    parca = []
    n = int(360 / adim)
    for i in range(n):
        a0 = math.radians(i * adim + DONUS)
        a1 = math.radians((i + 1) * adim + DONUS + 0.6)  # üst üste bin: dikiş görünmesin
        x0, y0 = cx + R * math.cos(a0), cy + R * math.sin(a0)
        x1, y1 = cx + R * math.cos(a1), cy + R * math.sin(a1)
        parca.append(f'<path d="M{x0:.2f},{y0:.2f} A{R},{R} 0 0 1 {x1:.2f},{y1:.2f}" '
                     f'stroke="{renk(i * adim)}" stroke-width="{kalinlik}" fill="none"/>')
    return "\n".join(parca)

def svg(govde):
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">\n'
            + govde + "\n</svg>\n")

def mercek():
    cx, cy = MERKEZ
    return svg(f'<circle cx="{cx}" cy="{cy}" r="{R - KALINLIK / 2 + 1}" fill="#ffffff" fill-opacity="0.10"/>')

def sap():
    cx, cy = MERKEZ
    d = math.sqrt(0.5)
    x0, y0 = cx + SAP_BAS * d, cy + SAP_BAS * d
    x1, y1 = cx + (SAP_BAS + SAP_SON) * d, cy + (SAP_BAS + SAP_SON) * d
    return svg(f'<path d="M{x0:.1f},{y0:.1f} L{x1:.1f},{y1:.1f}" stroke="#f5f6fb" '
               f'stroke-width="{SAP_KALINLIK}" stroke-linecap="round" fill="none"/>')

def grup(katman, cam, golge="neutral", isik=True):
    g = {
        "layers": [{"image-name": f"{katman}.svg", "name": katman, "glass": cam}],
        "shadow": {"kind": golge, "opacity": 0.5},
        "translucency": {"enabled": cam, "value": 0.35},
        "specular": isik,
    }
    return g

def main():
    shutil.rmtree(IKON, ignore_errors=True)
    os.makedirs(os.path.join(IKON, "Assets"))
    katmanlar = {"sap": sap(), "halka": svg(halka(KALINLIK)), "mercek": mercek()}
    for ad, icerik in katmanlar.items():
        with open(os.path.join(IKON, "Assets", ad + ".svg"), "w") as f:
            f.write(icerik)
    # Gruplar üstten alta sıralanır.
    belge = {
        "fill": {"linear-gradient": ["srgb:0.13725,0.14902,0.30196,1.00000",
                                      "srgb:0.04314,0.04706,0.11765,1.00000"]},
        "groups": [
            grup("sap", cam=True),
            grup("halka", cam=True, golge="layer-color"),
            {**grup("mercek", cam=True), "blur-material": 0.4},
        ],
        "supported-platforms": {"squares": ["macOS"]},
    }
    with open(os.path.join(IKON, "icon.json"), "w") as f:
        json.dump(belge, f, indent=2)
        f.write("\n")
    # Önizleme: düz zemin + katmanlar (cam etkisi yok; asıl görünüm CI'daki simge karelerinde).
    ic = "".join(open(os.path.join(IKON, "Assets", k + ".svg")).read().split("\n", 1)[1].rsplit("</svg>", 1)[0]
                 for k in ["mercek", "halka", "sap"])
    zemin = ('<defs><linearGradient id="z" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#23264d"/>'
             '<stop offset="1" stop-color="#0b0c1e"/></linearGradient></defs>'
             '<rect x="0" y="0" width="1024" height="1024" rx="230" fill="url(#z)"/>')
    with open(os.path.join(KOK, "onizleme.svg"), "w") as f:
        f.write(svg(zemin + ic))

if __name__ == "__main__":
    main()
