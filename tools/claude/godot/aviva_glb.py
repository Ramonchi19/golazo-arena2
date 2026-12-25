# Aplica a las texturas de un .glb el filtro "vivo" de la web (vs3d.js aviva): saturate(1.35) contrast(1.08) brightness(1.03)
import json, struct, sys, io
import numpy as np
from PIL import Image
def filtro(im):
    a = np.asarray(im.convert('RGB')).astype(np.float32) / 255.0
    s = 1.35
    M = np.array([[0.213+0.787*s, 0.715-0.715*s, 0.072-0.072*s],
                  [0.213-0.213*s, 0.715+0.285*s, 0.072-0.072*s],
                  [0.213-0.213*s, 0.715-0.715*s, 0.072+0.928*s]], np.float32)
    a = np.clip(a @ M.T, 0, 1)
    a = np.clip((a - 0.5) * 1.08 + 0.5, 0, 1)
    a = np.clip(a * 1.03, 0, 1)
    return Image.fromarray((a * 255 + 0.5).astype(np.uint8))
def proc(path):
    d = open(path, 'rb').read()
    assert d[:4] == b'glTF'
    off = 12; js = None; bin_ = None
    while off < len(d):
        ln, ty = struct.unpack('<II', d[off:off+8]); ch = d[off+8:off+8+ln]
        if ty == 0x4E4F534A: js = json.loads(ch)
        elif ty == 0x004E4942: bin_ = ch
        off += 8 + ln
    if js.get('extras', {}).get('aviva'): print('ya', path); return
    views = js['bufferViews']; datos = [bin_[v.get('byteOffset', 0):v.get('byteOffset', 0)+v['byteLength']] for v in views]
    for im in js.get('images', []):
        if 'bufferView' not in im: continue
        i = im['bufferView']; pic = Image.open(io.BytesIO(datos[i]))
        out = io.BytesIO(); mime = im.get('mimeType', 'image/jpeg')
        f = filtro(pic)
        if mime == 'image/png': f.save(out, 'PNG', optimize=True)
        else: f.save(out, 'JPEG', quality=85, subsampling=2)
        datos[i] = out.getvalue()
    nb = bytearray()
    for v, dd in zip(views, datos):
        while len(nb) % 4: nb.append(0)
        v['byteOffset'] = len(nb); v['byteLength'] = len(dd); v['buffer'] = 0; nb += dd
    while len(nb) % 4: nb.append(0)
    js['buffers'][0]['byteLength'] = len(nb)
    js.setdefault('extras', {})['aviva'] = True
    jb = json.dumps(js, separators=(',', ':')).encode()
    while len(jb) % 4: jb += b' '
    total = 12 + 8 + len(jb) + 8 + len(nb)
    o = struct.pack('<III', 0x46546C67, 2, total) + struct.pack('<II', len(jb), 0x4E4F534A) + jb + struct.pack('<II', len(nb), 0x004E4942) + bytes(nb)
    open(path, 'wb').write(o); print('ok', path, len(o))
for p in sys.argv[1:]: proc(p)
