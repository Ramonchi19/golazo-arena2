# Video de Flow (fondo verde) → cuadros con alfa, integrados a la escena: nitidez, color, luz de borde de la escena y contorno fino.
# uso: video_a_cuadros.py <entrada.mp4> <respira.mp4> <carpeta_salida> [rim=ffb0e0] [contorno=2]
import sys, os, glob, json, subprocess
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance
def frames(path, fps):
    d = '/tmp/_vf'; os.makedirs(d, exist_ok=True)
    for f in glob.glob(d + '/*.png'): os.remove(f)
    subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-vf', f'fps={fps},scale=-2:1100:flags=lanczos', d + '/f%03d.png'], check=True)
    return [np.asarray(Image.open(f).convert('RGB')) for f in sorted(glob.glob(d + '/f*.png'))]
FONDO = 'verde'
def key(a):
    a = a.astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]; o = a.copy()
    if FONDO == 'magenta':   # magenta (aunque tenga degradado): r y b muy por encima de g
        m = np.minimum(r, b) - g; al = np.clip(1 - (m - 30) / 45, 0, 1)
        sp = np.clip(m, 0, None) * 0.85; o[..., 0] = r - sp; o[..., 2] = b - sp
    else:
        m = g - np.maximum(r, b); al = np.clip(1 - (m - 25) / 45, 0, 1)
        o[..., 1] = np.where(m > 0, np.minimum(g, np.maximum(r, b)), g)
    return np.dstack([np.clip(o, 0, 255), al * 255]).astype(np.uint8)
def integra(im, rim, cont):
    rgb = im.convert('RGB'); a = im.getchannel('A')
    rgb = rgb.filter(ImageFilter.UnsharpMask(radius=2, percent=90, threshold=2))
    rgb = ImageEnhance.Contrast(rgb).enhance(1.10); rgb = ImageEnhance.Color(rgb).enhance(1.12)
    # luz de borde: franja interior del contorno, más fuerte arriba
    ab = a.point(lambda v: 255 if v > 128 else 0)
    er = ab.filter(ImageFilter.MinFilter(9))
    banda = np.asarray(ab).astype(np.float32) - np.asarray(er).astype(np.float32)
    banda = np.asarray(Image.fromarray(banda.astype(np.uint8)).filter(ImageFilter.GaussianBlur(3))).astype(np.float32) / 255
    h = banda.shape[0]; grad = np.linspace(1.0, 0.35, h)[:, None]
    R = np.array([int(rim[i:i+2], 16) for i in (0, 2, 4)], np.float32) if rim != 'no' else np.ones(3, np.float32) * 255
    x = np.asarray(rgb).astype(np.float32); k = (banda * grad * (0.0 if rim == 'no' else 0.55))[..., None]
    x = x + (255 - x) * k * (R / 255)   # aclarado tipo pantalla con el color de la escena
    out = Image.fromarray(np.clip(x, 0, 255).astype(np.uint8)); out.putalpha(a)
    if cont > 0:
        d = ab.filter(ImageFilter.MaxFilter(2 * cont + 1)).filter(ImageFilter.GaussianBlur(0.6))
        ink = Image.new('RGBA', out.size, (7, 10, 31, 255)); ink.putalpha(d); ink.alpha_composite(out); out = ink
    return out
def main():
    global FONDO
    ent, res, sal = sys.argv[1:4]; rim = sys.argv[4] if len(sys.argv) > 4 else 'ffb0e0'; cont = int(sys.argv[5]) if len(sys.argv) > 5 else 2
    FONDO = sys.argv[6] if len(sys.argv) > 6 else 'verde'
    entra_de_fuera = len(sys.argv) > 7 and sys.argv[7] == 'camina'   # la entrada empieza fuera de cuadro: se alinea con su último cuadro
    FPS = 24; os.makedirs(sal, exist_ok=True)
    acc = sys.argv[8] if len(sys.argv) > 8 else ''
    for f in glob.glob(sal + '/*.webp'): os.remove(f)
    E = [key(a) for a in frames(ent, FPS)]
    R0 = frames(res, FPS); sm = [a[::8, ::8].astype(np.float32) for a in R0]; n = len(R0); best = (1e9, 0, n - 1)
    for i in range(0, n // 3):
        for j in range(i + n // 2, n):
            dd = np.abs(sm[i] - sm[j]).mean()
            if dd < best[0]: best = (dd, i, j)
    R = [key(a) for a in R0[best[1]:best[2]]]
    A = [key(a) for a in frames(acc, FPS)] if acc else []
    H = 460; W2, H2 = 560, int(H * 1.12); cnt = {}
    clips = [('e', E), ('r', R)] + ([('a', A)] if A else [])
    for nom, cl in clips:
        ref = cl[-1] if (nom == 'e' and entra_de_fuera) else cl[0]
        al = ref[..., 3]; cs = (al > 128).sum(0); rs = (al > 128).sum(1)
        xs = np.nonzero(cs > 3)[0]; ys = np.nonzero(rs > 3)[0]
        s = H / (ys[-1] - ys[0]); cx = (xs[0] + xs[-1]) / 2; pies = ys[-1]
        for k, f in enumerate(cl):
            im = Image.fromarray(f); im = im.resize((int(im.width * s), int(im.height * s)), Image.LANCZOS)
            c = Image.new('RGBA', (W2, H2), (0, 0, 0, 0)); c.paste(im, (int(W2 / 2 - cx * s), int(H2 - 8 - pies * s)), im)
            integra(c, rim, cont).save(f'{sal}/{nom}_{k:03d}.webp', 'WEBP', quality=88, method=4)
        cnt[nom] = len(cl)
    n = 8; r0 = Image.open(f'{sal}/r_000.webp').convert('RGBA')
    for i in range(n):
        for nom in [c for c in cnt if c != 'r']:
            k = cnt[nom] - n + i; t = (i + 1) / n; e = Image.open(f'{sal}/{nom}_{k:03d}.webp').convert('RGBA')
            Image.blend(e, r0, t).save(f'{sal}/{nom}_{k:03d}.webp', 'WEBP', quality=88, method=4)
        if 'a' in cnt:   # la acción también arranca fundida desde respira
            k = i; t = 1 - (i + 1) / n; e = Image.open(f'{sal}/a_{k:03d}.webp').convert('RGBA')
            Image.blend(e, r0, t).save(f'{sal}/a_{k:03d}.webp', 'WEBP', quality=88, method=4)
    json.dump({'fps': FPS, 'e': cnt['e'], 'r': cnt['r'], 'a': cnt.get('a', 0), 'w': W2, 'h': H2}, open(sal + '/clip.json', 'w'))
    print(cnt, 'bucle', best)
main()
