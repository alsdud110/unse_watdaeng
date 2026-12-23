# 아이콘·스플래시 합성. 방향 = 앱과 같은 한지 + 먹 + 인주 도장(吉)
# python3 tool/brand.py . <미리보기 폴더>  (Pillow 필요, 원본 얼굴 ~/Downloads/uw_icon2.png · 전신 assets/dogs/gamja.png)
import glob, os, random, sys
from PIL import Image, ImageDraw, ImageFont, ImageChops
root, out = sys.argv[1], sys.argv[2]
PAPER, INK, SOFT, SEAL = (0xFB, 0xF5, 0xEA), (0x33, 0x26, 0x1D), (0x7A, 0x6A, 0x5C), (0xC2, 0x3B, 0x26)
F = lambda n: f'{root}/assets/fonts/{n}'

def seal(px, rot=-6):
    """인주 도장: 붉은 사각 + 안쪽 테두리 + 吉, 찍힌 듯 살짝 빈 곳"""
    k = 4; n = px * k
    im = Image.new('RGBA', (n, n), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 0, n - 1, n - 1), radius=n // 14, fill=SEAL + (255,))
    w = max(k, n // 26); m = n // 11
    d.rounded_rectangle((m, m, n - 1 - m, n - 1 - m), radius=n // 20, outline=PAPER + (255,), width=w)
    f = ImageFont.truetype(F('HanjaSerif-Bold.ttf'), int(n * 0.62))
    d.text((n / 2, n / 2 + n * 0.02), '吉', font=f, fill=PAPER + (255,), anchor='mm')
    rnd = random.Random(7)  # 인주가 덜 묻은 자국
    a = im.getchannel('A'); da = ImageDraw.Draw(a)
    for _ in range(60):
        x, y, r = rnd.uniform(0, n), rnd.uniform(0, n), rnd.uniform(n * .004, n * .014)
        da.ellipse((x - r, y - r, x + r, y + r), fill=0)
    im.putalpha(a)
    return im.rotate(rot, resample=Image.BICUBIC, expand=True).resize(((n + n // 6) // k,) * 2, Image.LANCZOS)

def paste(bg, im, xy):
    bg.alpha_composite(im, (int(xy[0]), int(xy[1])))

# 얼굴 그림: 크림 배경을 가장자리부터 지워 투명하게(검은 외곽선이 막아 줌)
src = Image.open(os.path.expanduser('~/Downloads/uw_icon2.png')).convert('RGB')
mark = src.copy()
for p in [(0, 0), (src.width - 1, 0), (2, src.height // 2), (src.width - 3, src.height // 2), (src.width // 2, 2)]:
    ImageDraw.floodfill(mark, p, (255, 0, 255), thresh=40)
alpha = ImageChops.difference(mark, Image.new('RGB', mark.size, (255, 0, 255))).convert('L').point(lambda v: 255 if v > 8 else 0)
face = src.convert('RGBA'); face.putalpha(alpha)

def icon(n=1024):
    """iOS 아이콘: 귀가 둥근 모서리 안으로 들어오게 82%로 줄여 아래에 붙이고"""
    bg = Image.new('RGBA', (n, n), PAPER + (255,))
    s = int(n * 0.82); f = face.resize((s, s), Image.LANCZOS)
    paste(bg, f, ((n - s) / 2, n - s))
    return bg.convert('RGB')

dog = Image.open(f'{root}/assets/dogs/gamja.png')
dog = dog.crop(dog.getchannel('A').getbbox())

def fg(n):
    """안드로이드 적응형 아이콘 전경(108dp): 앉은 감자 전신이 가운데 66dp 안에"""
    im = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    h = int(n * 0.54); w = int(dog.width * h / dog.height); d = dog.resize((w, h), Image.LANCZOS)
    paste(im, d, ((n - w) / 2, (n - h) / 2))
    return im

def splash(k):
    """스플래시(pt 240x340): 감자 + 운세왔댕 + 도장 + 한 줄"""
    W, H = 240 * k, 340 * k
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0)); dr = ImageDraw.Draw(im)
    h = 200 * k; w = int(dog.width * h / dog.height)
    paste(im, dog.resize((w, h), Image.LANCZOS), ((W - w) / 2, 0))
    tf = ImageFont.truetype(F('GowunBatang-Bold.ttf'), 40 * k)
    tw = dr.textlength('운세왔댕', font=tf); st = seal(30 * k, rot=-8)
    x0 = (W - tw - st.width - 6 * k) / 2
    dr.text((x0, 262 * k), '운세왔댕', font=tf, fill=INK, anchor='ls')
    paste(im, st, (x0 + tw + 6 * k, 262 * k - 34 * k))
    dr.text((W / 2, 300 * k), '강아지가 봐주는 오늘의 운세', font=ImageFont.truetype(F('GowunDodum-Regular.ttf'), 15 * k), fill=SOFT, anchor='ms')
    return im

big = icon()
for f in glob.glob(f'{root}/ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png'):
    n = Image.open(f).size[0]; big.resize((n, n), Image.LANCZOS).save(f, optimize=True)
for d, n in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]:
    big.resize((n, n), Image.LANCZOS).save(f'{root}/android/app/src/main/res/mipmap-{d}/ic_launcher.png', optimize=True)
    fg(n * 9 // 4).save(f'{root}/android/app/src/main/res/mipmap-{d}/ic_launcher_foreground.png', optimize=True)
for k, name in [(1, 'LaunchImage.png'), (2, 'LaunchImage@2x.png'), (3, 'LaunchImage@3x.png')]:
    splash(k).save(f'{root}/ios/Runner/Assets.xcassets/LaunchImage.imageset/{name}', optimize=True)
splash(3).save(f'{root}/android/app/src/main/res/drawable-xxhdpi/splash_dog.png', optimize=True)

# 미리보기: 아이콘(iOS 모서리 마스크, 60pt 크기) + 안드로이드 원형 + 스플래시 화면
os.makedirs(out, exist_ok=True)
def rounded(im, n):
    m = Image.new('L', (n * 4, n * 4), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, n * 4 - 1, n * 4 - 1), radius=int(n * 4 * .2237), fill=255)
    r = im.resize((n, n), Image.LANCZOS).convert('RGBA'); r.putalpha(m.resize((n, n), Image.LANCZOS)); return r
pv = Image.new('RGBA', (1400, 760), (60, 60, 66, 255))
paste(pv, rounded(big, 420), (30, 30)); paste(pv, rounded(big, 180), (40, 500)); paste(pv, rounded(big, 60), (250, 560))
a = Image.new('RGBA', (432, 432), PAPER + (255,)); a.alpha_composite(fg(432))
cm = Image.new('L', (432, 432), 0); ImageDraw.Draw(cm).ellipse((72, 72, 360, 360), fill=255)
ac = a.crop((72, 72, 360, 360)); ac.putalpha(cm.crop((72, 72, 360, 360))); paste(pv, ac, (480, 30))
ph = Image.new('RGBA', (393, 700), PAPER + (255,)); s1 = splash(1); paste(ph, s1, ((393 - s1.width) / 2, (700 - s1.height) / 2))
paste(pv, ph, (980, 30))
pv.convert('RGB').save(f'{out}/brand_preview.png')
print('ok')
