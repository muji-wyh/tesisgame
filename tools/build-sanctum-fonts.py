"""
Build compact, static-weight Simplified Chinese fonts for Sanctum of Runes from NotoSansSC-VF.ttf & NotoSerifSC-VF.ttf.
Extracts ALL characters used across scripts/sanctum/** and web/shell.html + full ASCII + common Chinese punctuation
+ extra digits/symbols so Web export stays super lightweight (~0.4–0.6 MB instead of 40 MB) with ZERO missing glyphs.
"""
import glob
import os
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.subset import Subsetter, Options

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_DIR = os.path.join(ROOT, "assets", "sanctum", "fonts")
os.makedirs(OUT_DIR, exist_ok=True)


def collect_text():
    chars = set()
    # Full printable ASCII + common Latin/CJK punctuation & math symbols
    for cp in range(0x20, 0x7F):
        chars.add(chr(cp))
    extra = "·×–—•−…，。、！？：；（）【】「」『』《》“”‘’％＋－＝～｜/\\0123456789"
    extra += "一二三四五六七八九十百千万零第层章阶连击步伤害生命护盾金币碎片经验等级升级胜利失败重试开始返回继续确认取消开启关闭音效静音"
    for ch in extra:
        chars.add(ch)
    for pattern in ["scripts/sanctum/**/*.gd", "web/shell.html"]:
        for path in glob.glob(os.path.join(ROOT, pattern), recursive=True):
            with open(path, "r", encoding="utf-8") as f:
                for ch in f.read():
                    if ord(ch) >= 0x20:
                        chars.add(ch)
    return "".join(sorted(chars))


def build_subset(src_vf: str, wght: int, dst_ttf: str, text: str):
    font = TTFont(src_vf)
    # Pin variable font weight axis to a clean static TTF for universal Godot + Web WOFF compatibility
    if "fvar" in font:
        font = instantiateVariableFont(font, {"wght": wght}, inplace=True)
    opts = Options()
    opts.layout_features = ["*"]
    opts.hinting = False
    opts.desubroutinize = True
    subsetter = Subsetter(options=opts)
    subsetter.populate(text=text)
    subsetter.subset(font)
    font.save(dst_ttf)
    kb = os.path.getsize(dst_ttf) / 1024.0
    print(f"Built {os.path.relpath(dst_ttf, ROOT)}: wght={wght}, {len(text)} chars -> {kb:.1f} KB")


if __name__ == "__main__":
    text = collect_text()
    print(f"Collected {len(text)} unique characters across Sanctum scripts & shell.html.")
    sans_vf = r"C:\Windows\Fonts\NotoSansSC-VF.ttf"
    serif_vf = r"C:\Windows\Fonts\NotoSerifSC-VF.ttf"
    # Slay the Spire 2 literary dark-fantasy typography:
    # Body stays ultra-legible semi-bold Sans; Heading & Display use carved high-contrast Song/Serif!
    build_subset(sans_vf, 550, os.path.join(OUT_DIR, "SanctumSC-Body.ttf"), text)
    build_subset(serif_vf, 700, os.path.join(OUT_DIR, "SanctumSC-Heading.ttf"), text)
    build_subset(serif_vf, 850, os.path.join(OUT_DIR, "SanctumSC-Display.ttf"), text)
