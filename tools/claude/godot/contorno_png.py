# Contorno negro (como el de Brawl) alrededor de la silueta de un sprite con alfa: dilata el alfa y pinta la tinta debajo.
import sys
from PIL import Image, ImageFilter
def contorno(im, g):
    im = im.convert('RGBA'); pad = g + 2
    c = Image.new('RGBA', (im.width + 2*pad, im.height + 2*pad), (0, 0, 0, 0)); c.paste(im, (pad, pad))
    a = c.getchannel('A').point(lambda v: 255 if v > 90 else 0)
    d = a.filter(ImageFilter.MaxFilter(2*g + 1)).filter(ImageFilter.GaussianBlur(0.7))
    ink = Image.new('RGBA', c.size, (7, 10, 31, 255)); ink.putalpha(d)
    ink.alpha_composite(c); return ink.crop((pad, pad, pad + im.width, pad + im.height))
if __name__ == '__main__':
    g = int(sys.argv[1])
    for p in sys.argv[2:]:
        im = Image.open(p); fmt = 'WEBP' if p.endswith('.webp') else 'PNG'
        contorno(im, g).save(p, fmt, quality=86, method=4) if fmt == 'WEBP' else contorno(im, g).save(p)
