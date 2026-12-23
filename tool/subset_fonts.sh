#!/bin/bash
# 고운바탕(굵게)·고운돋움 원본을 받아 앱에 쓰는 글자만 남긴다(24MB → 약 2.6MB).
# 남기는 글자: 영문·문장부호 + KS X 1001 한글 2350자 + lib/*.dart 에 나오는 모든 글자.
# 고운 글꼴엔 한자가 없어서, lib 에 나오는 한자만 Noto Serif KR 굵게에서 뽑아 HanjaSerif 로 붙인다.
# lib 에 새 한자·드문 글자를 넣으면 다시 돌린다. 필요: pip install fonttools
set -e
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
B=https://raw.githubusercontent.com/google/fonts/main/ofl
curl -sfL -o "$tmp/GowunBatang-Bold.ttf" $B/gowunbatang/GowunBatang-Bold.ttf
curl -sfL -o "$tmp/GowunDodum-Regular.ttf" $B/gowundodum/GowunDodum-Regular.ttf
curl -sfL -o "$tmp/NotoSerifKR.ttf" "$B/notoserifkr/NotoSerifKR%5Bwght%5D.ttf"
curl -sfL -o assets/fonts/OFL-NotoSerifKR.txt $B/notoserifkr/OFL.txt
python3 - "$tmp/chars.txt" <<'PY'
import sys, glob
ks = set()
for a in range(0xB0, 0xC9):
    for b in range(0xA1, 0xFF):
        try: ks.add(bytes([a, b]).decode('euc-kr'))
        except UnicodeDecodeError: pass
used = {c for f in glob.glob('lib/*.dart') for c in open(f, encoding='utf-8').read() if ord(c) > 0x7f}
open(sys.argv[1], 'w').write(''.join(sorted(ks | used)))
open(sys.argv[1] + '.hanja', 'w').write(''.join(sorted(c for c in used if 0x4E00 <= ord(c) <= 0x9FFF)))
PY
for f in GowunBatang-Bold GowunDodum-Regular; do
  pyftsubset "$tmp/$f.ttf" --unicodes="U+0020-007E,U+00A0-00FF,U+2010-2027,U+2030-205E,U+3000-303F,U+3131-318E" \
    --text-file="$tmp/chars.txt" --layout-features='*' --output-file="assets/fonts/$f.ttf"
done
fonttools varLib.instancer "$tmp/NotoSerifKR.ttf" wght=700 -q -o "$tmp/NotoSerifKR-Bold.ttf"
pyftsubset "$tmp/NotoSerifKR-Bold.ttf" --text-file="$tmp/chars.txt.hanja" --layout-features='*' --output-file=assets/fonts/HanjaSerif-Bold.ttf
rm -rf "$tmp"
ls -la assets/fonts/*.ttf
