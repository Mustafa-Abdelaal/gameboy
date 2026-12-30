"""Puts the face strips of outfit_face_sheet.sh together with labels and the Fate/Grand Order faces of the same mood.
Plain picture copying, a few seconds, no Godot:
  uv run --no-project --with pillow python pipeline/mash/outfit_face_sheet.py <folder of strips> <out folder>
The strips folder holds default.png, gauntlets.png, full_armour.png, ringmaster.png."""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
REFERENCE = ROOT / "pipeline/mash/references/armour/outfit1_shield_and_faces.png"
CLIPS = ("neutral blink open focused half_smile smile eyes_shut_happy angry shout surprised shy hurt "
         "hurt_heavy sad eyes_shut").split()  # the strips' columns, as outfit_face_sheet.sh films them
CELL_W, CELL_H = 300, 360  # face_sheet.gd's cell
COLUMNS, LABEL_W, HEADER, GAP = 8, 190, 34, 14
OUT_WIDTH = 2000
# Where the game art has a face of the same mood: left, top in REFERENCE (each 256 x 238). No entry: no such face.
GAME_FACES = {
    "neutral": (446, 152), "open": (256, 1536), "half_smile": (768, 785), "smile": (0, 1536),
    "eyes_shut_happy": (768, 1024), "shout": (0, 1024), "surprised": (256, 1024), "shy": (512, 785), "hurt": (0, 1280),
}


def main(strips: Path, out: Path) -> None:
    out.mkdir(parents=True, exist_ok=True)
    default = Image.open(strips / "default.png").convert("RGB")
    reference = Image.new("RGBA", Image.open(REFERENCE).size, (40, 40, 48, 255))
    reference.alpha_composite(Image.open(REFERENCE).convert("RGBA"))
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf", 22)
    for look in ("gauntlets", "full_armour", "ringmaster"):
        strip = Image.open(strips / f"{look}.png").convert("RGB")
        rows = [(f"{look}\nfront", strip, 0), (f"{look}\nthree\nquarters", strip, 1),
                ("default\noutfit, front", default, 0), ("Fate/Grand\nOrder art", None, 0)]
        block = HEADER + CELL_H * len(rows) + GAP
        sheet = Image.new("RGB", (LABEL_W + CELL_W * COLUMNS, block * -(-len(CLIPS) // COLUMNS)), (18, 18, 23))
        draw = ImageDraw.Draw(sheet)
        for c, clip in enumerate(CLIPS):
            x, top = LABEL_W + CELL_W * (c % COLUMNS), block * (c // COLUMNS)
            draw.text((x + 8, top + 4), clip, font=font, fill="white")
            for r, (label, source, view) in enumerate(rows):
                y = top + HEADER + CELL_H * r
                if c % COLUMNS == 0:
                    draw.multiline_text((10, y + 140), label, font=font, fill="white")
                if source is not None:
                    left, upper = c * CELL_W, view * CELL_H
                    sheet.paste(source.crop((left, upper, left + CELL_W, upper + CELL_H)), (x, y))
                elif clip in GAME_FACES:
                    left, upper = GAME_FACES[clip]
                    art = reference.crop((left, upper, left + 256, upper + 238)).convert("RGB")
                    sheet.paste(art.resize((CELL_W, CELL_W * 238 // 256), Image.LANCZOS), (x, y))
                else:
                    draw.text((x + 60, y + 150), "(no such face)", font=font, fill=(150, 150, 150))
        sheet = sheet.resize((OUT_WIDTH, sheet.height * OUT_WIDTH // sheet.width), Image.LANCZOS)
        sheet.save(out / f"mash_faces_{look}.png")
        print("outfit_face_sheet", out / f"mash_faces_{look}.png")


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))
