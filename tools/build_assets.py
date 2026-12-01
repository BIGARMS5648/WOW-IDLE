#!/usr/bin/env python3
"""외부 무료 에셋을 게임용 텍스처로 변환한다.

    python3 tools/build_assets.py <원본 에셋 폴더> [글꼴 폴더]

원본 에셋 폴더에는 CREDITS.md 에 적힌 팩들의 압축을 푼 폴더가 들어 있어야 한다.
결과물:
    AzerothIdle/Assets/**.tga      2의 거듭제곱 크기의 32비트 TGA (RLE)
    AzerothIdle/Data/Assets.lua    프레임 좌표 등 텍스처 목록
"""
import glob
import math
import os
import shutil
import sys

from PIL import Image, ImageDraw, ImageFilter

SRC = sys.argv[1]
FONT_DIR = sys.argv[2] if len(sys.argv) > 2 else None
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "AzerothIdle", "Assets")
LUA = os.path.join(ROOT, "AzerothIdle", "Data", "Assets.lua")
MAX = 1024
PAD = 2


def pot(n):
    p = 1
    while p < n:
        p *= 2
    return p


def find(directory, name):
    """대소문자를 가리지 않고 파일을 찾는다."""
    base = os.path.join(SRC, directory)
    for f in os.listdir(base):
        if f.lower() == name.lower():
            return os.path.join(base, f)
    raise FileNotFoundError(f"{directory}/{name}")


def save(im, rel):
    assert im.mode == "RGBA"
    w, h = im.size
    assert w == pot(w) and h == pot(h), (rel, im.size)
    path = os.path.join(OUT, rel + ".tga")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path, format="TGA", compression="tga_rle")
    return rel.replace("/", "\\\\")


def clean(im):
    """완전히 투명한 픽셀의 색을 0으로 맞춘다 (압축 효율 + 가장자리 번짐 방지)."""
    im = im.convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y][3] == 0:
                px[x, y] = (0, 0, 0, 0)
    return im


def strip_frames(path, fw=None):
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    fw = fw or h
    n = max(1, w // fw)
    return [im.crop((i * fw, 0, i * fw + fw, h)) for i in range(n)]


def subsample(frames, maxn):
    n = len(frames)
    if n <= maxn:
        return frames
    return [frames[round(i * (n - 1) / (maxn - 1))] for i in range(maxn)]


def union_bbox(frames):
    box = None
    for fr in frames:
        bb = fr.getbbox()
        if not bb:
            continue
        box = bb if box is None else (min(box[0], bb[0]), min(box[1], bb[1]), max(box[2], bb[2]), max(box[3], bb[3]))
    return box


def pack_grid(frames, cw, ch):
    """같은 크기의 프레임들을 격자로 묶는다. (이미지, 열 수) 반환"""
    cell_w, cell_h = cw + PAD, ch + PAD
    n = len(frames)
    best = None
    for cols in range(1, n + 1):
        rows = math.ceil(n / cols)
        w, h = pot(cols * cell_w), pot(rows * cell_h)
        if w > MAX or h > MAX:
            continue
        area = w * h
        if best is None or area < best[0] or (area == best[0] and abs(w - h) < abs(best[2] - best[3])):
            best = (area, cols, w, h)
    if best is None:
        return None, 0
    _, cols, w, h = best
    sheet = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        sheet.paste(fr, ((i % cols) * cell_w, (i // cols) * cell_h))
    return sheet, cols


# ============================================================ 스프라이트
M1 = "monsters-creatures-fantasy__Monsters_Creatures_Fantasy/Monsters_Creatures_Fantasy/"
M2 = "monsters-creatures-fantasy-2__Monsters_Creatures_Fantasy_2/Monsters Creatures Fantasy 2/"
DOG = "pet-dogs-pack__Pet_Dogs_Pack/Pet Dogs Pack/"
CAT = "pet-cat-pack__Pet_Cats_Pack/Pet Cats Pack/"

# anims: 이름 -> (파일, 최대 프레임 수, 초당 프레임)
SPRITES = {
    "hero_adventurer": dict(dir="hero-knight-2__Hero_Knight_2/Hero Knight 2/Sprites", anims=dict(
        idle=("Idle.png", 6, 8), run=("Run.png", 8, 12), attack=("Attack.png", 6, 16), hit=("Take Hit.png", 3, 10), death=("Death.png", 8, 10))),
    "hero_warrior": dict(dir="fantasy-warrior__Fantasy_Warrior/Fantasy Warrior/Sprites", anims=dict(
        idle=("Idle.png", 6, 8), run=("Run.png", 8, 12), attack=("Attack1.png", 7, 18), attack2=("Attack2.png", 7, 18),
        hit=("Take hit.png", 3, 10), death=("Death.png", 7, 10))),
    "hero_hunter": dict(dir="huntress-2__Huntress_2/Huntress 2/Sprites/Character", anims=dict(
        idle=("Idle.png", 6, 8), run=("Run.png", 8, 12), attack=("Attack.png", 6, 16), hit=("Get Hit.png", 3, 10), death=("Death.png", 8, 10))),
    "hero_mage": dict(dir="wizard-pack__Wizard_Pack/Wizard Pack", fw=231, anims=dict(
        idle=("Idle.png", 6, 8), run=("Run.png", 8, 12), attack=("Attack1.png", 8, 18), attack2=("Attack2.png", 8, 18),
        hit=("Hit.png", 3, 10), death=("Death.png", 7, 10))),

    "goblin": dict(dir=M1 + "Goblin", anims=dict(
        idle=("Idle.png", 4, 8), run=("Run.png", 8, 12), attack=("Attack.png", 8, 14), hit=("Take Hit.png", 3, 10), death=("Death.png", 4, 8))),
    "mushroom": dict(dir=M1 + "Mushroom", anims=dict(
        idle=("Idle.png", 4, 8), run=("Run.png", 8, 12), attack=("Attack.png", 8, 14), hit=("Take Hit.png", 3, 10), death=("Death.png", 4, 8))),
    "skeleton": dict(dir=M1 + "Skeleton", anims=dict(
        idle=("Idle.png", 4, 8), run=("Walk.png", 4, 8), attack=("Attack.png", 8, 14), hit=("Take Hit.png", 3, 10), death=("Death.png", 4, 8))),
    "eye": dict(dir=M1 + "Flying eye", fly=26, anims=dict(
        idle=("Flight.png", 8, 12), run=("Flight.png", 8, 12), attack=("Attack.png", 8, 14), hit=("Take Hit.png", 3, 10), death=("Death.png", 4, 8))),
    "slime": dict(dir=M2 + "Slime", anims=dict(
        idle=("idle.png", 6, 8), run=("walk.png", 6, 10), attack=("attack.png", 8, 14), hit=("hurt.png", 3, 10), death=("death.png", 8, 12))),
    "rat": dict(dir=M2 + "Rat", anims=dict(
        idle=("idle.png", 6, 8), run=("run.png", 8, 14), attack=("attack_bite.png", 8, 16), hit=("hurt.png", 3, 10), death=("rat-death.png", 6, 10))),
    "bat": dict(dir=M2 + "Bat", fly=30, anims=dict(
        idle=("fly.png", 8, 14), run=("fly.png", 8, 14), attack=("attack.png", 8, 16), hit=("hurt.png", 3, 10), death=("death.png", 4, 8))),
    "mimic": dict(dir=M2 + "Mimic", anims=dict(
        idle=("idle_transformed.png", 6, 8), run=("walk.png", 6, 10), attack=("attack_1.png", 8, 16), hit=("hurt.png", 3, 10), death=("death.png", 6, 10))),
    "bandit": dict(dir="medieval-warrior-pack-3__Medieval_Warrior_Pack_3/Medieval Warrior Pack 3/Sprites", anims=dict(
        idle=("Idle.png", 6, 8), run=("Run.png", 6, 12), attack=("Attack1.png", 4, 12), hit=("Get Hit.png", 3, 10), death=("Death.png", 8, 10))),
    "rogue": dict(dir="medieval-warrior-pack-2__Medieval_Warrior_Pack_2/Medieval Warrior Pack 2/Sprites", anims=dict(
        idle=("Idle.png", 6, 8), run=("Run.png", 8, 12), attack=("Attack1.png", 4, 12), hit=("Take Hit.png", 3, 10), death=("Death.png", 6, 10))),
    "samurai": dict(dir="martial-hero__Martial_Hero/Martial Hero/Sprites", anims=dict(
        idle=("Idle.png", 6, 8), run=("Run.png", 8, 12), attack=("Attack1.png", 6, 14), hit=("Take Hit.png", 3, 10), death=("Death.png", 6, 10))),

    "firemage": dict(dir="evil-wizard__Evil_Wizard/Evil Wizard/Sprites", anims=dict(
        idle=("Idle.png", 6, 8), run=("Move.png", 8, 12), attack=("Attack.png", 8, 12), hit=("Take Hit.png", 3, 10), death=("Death.png", 5, 8))),
    "darkmage": dict(dir="evil-wizard-2__EVil_Wizard_2/EVil Wizard 2/Sprites", anims=dict(
        idle=("Idle.png", 6, 8), run=("Run.png", 6, 10), attack=("Attack1.png", 8, 12), hit=("Take hit.png", 3, 10), death=("Death.png", 7, 8))),
    "necro": dict(dir="evil-wizard-3__Evil_Wizard_3/Evil Wizard 3/Sprites", anims=dict(
        idle=("Idle.png", 6, 8), run=("Walk.png", 8, 12), attack=("Attack.png", 8, 12), hit=("Get hit.png", 3, 10), death=("Death.png", 8, 10))),
    "worm": dict(dir="fire-worm__Fire_Worm/Fire Worm/Sprites/Worm", anims=dict(
        idle=("Idle.png", 6, 8), run=("Walk.png", 8, 12), attack=("Attack.png", 8, 12), hit=("Get Hit.png", 3, 10), death=("Death.png", 8, 10))),
    "king": dict(dir="medieval-king-pack-2__Medieval_King_Pack_2/Medieval King Pack 2/Sprites", fw=160, anims=dict(
        idle=("Idle.png", 6, 8), run=("Run.png", 8, 12), attack=("Attack1.png", 4, 10), hit=("Take Hit.png", 3, 10), death=("Death.png", 6, 8))),
    "knight": dict(dir="hero-knight__Hero_Knight/Hero Knight/Sprites", anims=dict(
        idle=("Idle.png", 6, 8), run=("Run.png", 8, 12), attack=("Attack1.png", 7, 14), hit=("Take Hit.png", 3, 10), death=("Death.png", 8, 10))),

    "chest": dict(dir=M2 + "Mimic", anims=dict(
        idle=("Idle_closed.png", 1, 1), open=("opening.png", 6, 14), opened=("idle_open.png", 1, 1))),
}
for key, folder, prefix in [("dog_retriever", "Dog-1-Golden-Retriever", "Golden-Retriever"), ("dog_akita", "Dog-2-Akita", "Akita"),
                            ("dog_dane", "Dog-3-Great-Dane", "Great-Dane"), ("dog_schnauzer", "Dog-4-Schnauzer", "Schnauzer"),
                            ("dog_bernard", "Dog-5-Saint-Bernard", "Saint-Bernard"), ("dog_husky", "Dog-6-Siberian-Husky", "Siberian-Husky")]:
    SPRITES[key] = dict(dir=DOG + folder, anims=dict(
        idle=(prefix + "-idle.png", 6, 8), run=(prefix + "-run.png", 8, 14), attack=(prefix + "-bark.png", 3, 10)))
for i in range(1, 7):
    SPRITES[f"cat{i}"] = dict(dir=CAT + f"Cat-{i}", anims=dict(
        idle=(f"Cat-{i}-Idle.png", 6, 8), run=(f"Cat-{i}-Run.png", 8, 14), attack=(f"Cat-{i}-Meow.png", 4, 10)))

sprite_meta = {}
sprite_idle = {}     # 초상화/아이콘용 대기 프레임


def build_sprite(key, spec):
    scale = 1.0
    while True:
        anims, frames = {}, []
        for name, (fname, maxn, fps) in spec["anims"].items():
            fr = strip_frames(find(spec["dir"], fname), spec.get("fw"))
            fr = [f for f in fr if f.getbbox()]
            fr = subsample(fr, max(1, int(maxn * scale)))
            anims[name] = (len(frames), len(fr), fps)
            frames.extend(fr)
        box = union_bbox(frames)
        cw, ch = box[2] - box[0], box[3] - box[1]
        cropped = [clean(f.crop(box)) for f in frames]
        sheet, cols = pack_grid(cropped, cw, ch)
        if sheet is not None:
            break
        scale *= 0.8      # 너무 크면 프레임 수를 줄여 다시 시도
    idle0 = frames[anims["idle"][0]]
    ib = idle0.getbbox()
    ax = (ib[0] + ib[2]) / 2 - box[0]         # 발 중심 (칸 안 좌표)
    ay = ib[3] - box[1]                       # 발바닥 높이 (위에서부터)
    tex = save(sheet, f"Sprites/{key}")
    sprite_meta[key] = dict(tex=tex, w=sheet.width, h=sheet.height, cw=cw, ch=ch, cols=cols, ax=round(ax, 1), ay=ay,
                            bw=ib[2] - ib[0], bh=ib[3] - ib[1], fly=spec.get("fly", 0), anims=anims)
    sprite_idle[key] = idle0.crop(ib)
    return sheet


# ============================================================ 효과
FXP = "pixelart-effect-pack__Free_Pixel_Effects_Pack/"
FX_GRID = {            # 이름: (파일, 최대 프레임 수, 초당 프레임)
    "hit": ("10_weaponhit_spritesheet.png", 10, 30),
    "fire": ("16_sunburn_spritesheet.png", 14, 26),
    "flame": ("6_flamelash_spritesheet.png", 12, 24),
    "ice": ("19_freezing_spritesheet.png", 14, 24),
    "frost": ("12_nebula_spritesheet.png", 12, 24),
    "shadow": ("18_midnight_spritesheet.png", 12, 24),
    "vortex": ("13_vortex_spritesheet.png", 12, 24),
    "holy": ("14_phantom_spritesheet.png", 12, 26),
    "arcane": ("1_magicspell_spritesheet.png", 12, 26),
    "bolt": ("5_magickahit_spritesheet.png", 12, 28),
    "nature": ("17_felspell_spritesheet.png", 14, 24),
    "heal": ("20_magicbubbles_spritesheet.png", 12, 22),
    "buff": ("7_firespin_spritesheet.png", 12, 24),
    "cast": ("4_casting_spritesheet.png", 12, 26),
}
FX_STRIP = {           # 이름: (폴더, 파일, 프레임 폭, 초당 프레임)
    "fireball": ("fire-worm__Fire_Worm/Fire Worm/Sprites/Fire Ball", "Move.png", 46, 14),
    "fireball_hit": ("fire-worm__Fire_Worm/Fire Worm/Sprites/Fire Ball", "Explosion.png", 46, 18),
    "orb": ("evil-wizard-3__Evil_Wizard_3/Evil Wizard 3/Sprites/Projectile", "Moving.png", 50, 12),
    "orb_hit": ("evil-wizard-3__Evil_Wizard_3/Evil Wizard 3/Sprites/Projectile", "Explode.png", 50, 18),
    "arrow": ("huntress-2__Huntress_2/Huntress 2/Sprites/Arrow", "Move.png", 24, 12),
}
fx_meta = {}


def build_fx(key, frames, fps):
    frames = [f for f in frames if f.getbbox()]
    box = union_bbox(frames)
    cw, ch = box[2] - box[0], box[3] - box[1]
    sheet, cols = pack_grid([clean(f.crop(box)) for f in frames], cw, ch)
    tex = save(sheet, f"FX/{key}")
    fx_meta[key] = dict(tex=tex, w=sheet.width, h=sheet.height, cw=cw, ch=ch, cols=cols, n=len(frames), fps=fps)


# ============================================================ 아이콘
ICON_SRC = "oga_496_RPG_icons"
ICON_CELL = 36


def icon_names():
    names = sorted(os.path.basename(f)[:-4] for f in glob.glob(os.path.join(SRC, ICON_SRC, "*.png")))

    def pick(prefix, count):
        pool = [n for n in names if n.startswith(prefix)]
        if len(pool) <= count:
            return pool
        return [pool[round(i * (len(pool) - 1) / (count - 1))] for i in range(count)]

    wanted = set()
    # 장비
    for prefix, count in [("W_Sword0", 6), ("W_Dagger", 5), ("W_Fist", 5), ("A_Shoes", 5), ("Ac_Necklace", 5),
                          ("W_Book", 5), ("W_Bow", 4), ("W_Staff", 4), ("W_Axe", 4), ("W_Mace", 4), ("W_Spear", 3)]:
        wanted.update(pick(prefix, count))
    wanted.update(n for n in names if n.startswith(("A_Arm", "A_Clothing", "Ac_Ring", "Ac_Medal", "C_Elm", "C_Hat",
                                                    "E_Metal", "E_Wood", "E_Gold", "S_", "I_Key", "I_Chest", "I_Rock",
                                                    "I_Crystal", "I_Scroll", "I_Feather", "W_Gold")))
    wanted.update(["I_GoldCoin", "I_SilverCoin", "I_BronzeCoin", "I_Diamond", "I_Ruby", "I_Sapphire", "I_Jade", "I_Opal",
                   "I_Agate", "I_Amethist", "I_Clock", "I_Map", "I_Book", "I_GoldBar", "I_SilverBar", "I_BronzeBar",
                   "I_Coal", "I_Fabric", "I_WolfFur", "I_FoxTail", "I_Leaf", "I_Clover", "I_Torch01", "I_Torch02",
                   "I_Telescope", "I_Mirror", "I_Eye", "I_Fang", "I_Bone", "I_Ink", "I_C_Meat", "I_C_Fish", "I_C_Bread",
                   "I_C_Cheese", "I_C_Mushroom", "I_Cannon01", "I_Antidote", "P_Red01", "P_Blue01", "P_Green01",
                   "P_Yellow01", "P_Pink01", "P_Orange01", "P_White01", "P_Medicine01", "I_RabbitPaw", "I_BatWing",
                   "I_Tentacle", "I_SnailShell"])
    return sorted(n for n in wanted if n in names)


def fit_icon(im, size=30):
    """스프라이트 프레임을 아이콘 칸에 맞춘다."""
    w, h = im.size
    k = min(size / w, size / h)
    if k >= 1:
        k = max(1, int(k))
        im = im.resize((w * k, h * k), Image.NEAREST)
    else:
        im = im.resize((max(1, round(w * k)), max(1, round(h * k))), Image.LANCZOS)
    cell = Image.new("RGBA", (34, 34), (0, 0, 0, 0))
    cell.paste(im, ((34 - im.width) // 2, 34 - 2 - im.height), im)
    return cell


def portrait(im):
    """영웅 초상화: 대기 프레임의 윗부분(머리)"""
    w, h = im.size
    side = min(w, max(12, int(h * 0.55)))
    x0 = max(0, (w - side) // 2)
    head = im.crop((x0, 0, x0 + side, side))
    k = max(1, 34 // side)
    head = head.resize((side * k, side * k), Image.NEAREST)
    if head.width > 34:
        head = head.resize((34, 34), Image.LANCZOS)
    cell = Image.new("RGBA", (34, 34), (0, 0, 0, 0))
    cell.paste(head, ((34 - head.width) // 2, (34 - head.height) // 2), head)
    return cell


icon_map = {}


def build_icons():
    cells = []
    for name in icon_names():
        cells.append((name, Image.open(os.path.join(SRC, ICON_SRC, name + ".png")).convert("RGBA")))
    for key, im in sorted(sprite_idle.items()):
        if key == "chest":
            continue
        cells.append(("spr_" + key, fit_icon(im)))
        if key.startswith("hero_"):
            cells.append(("por_" + key, portrait(im)))
    width, height = 1024, 512
    cols = width // ICON_CELL
    assert len(cells) <= cols * (height // ICON_CELL), len(cells)
    sheet = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    for i, (name, im) in enumerate(cells):
        x, y = (i % cols) * ICON_CELL + 1, (i // cols) * ICON_CELL + 1
        sheet.paste(clean(im), (x, y))
        icon_map[name] = (x, y)
    return save(sheet, "icons"), (width, height)


# ============================================================ UI
UIP = "kenney_ui-pack-adventure/PNG/Double/"
# 이름: (파일, 9분할 여백(원본 픽셀))
UI_PARTS = {
    "panel_dark": ("panel_brown_dark.png", 28),
    "panel_light": ("panel_brown.png", 28),
    "panel_slot": ("panel_grey_dark.png", 28),
    "panel_grey": ("panel_grey.png", 28),
    "button_brown": ("button_brown.png", 16),
    "button_red": ("button_red.png", 16),
    "button_grey": ("button_grey.png", 16),
    "check_off": ("checkbox_brown_empty.png", 0),
    "check_on": ("checkbox_brown_checked.png", 0),
    "round": ("round_brown.png", 0),
    "round_dark": ("round_brown_dark.png", 0),
}
ui_meta = {}


def extrude(im, pad=2):
    """가장자리 픽셀을 바깥으로 늘려 붙여, 확대 시 옆 조각이 번져 보이지 않게 한다."""
    w, h = im.size
    out = Image.new("RGBA", (w + pad * 2, h + pad * 2), (0, 0, 0, 0))
    out.paste(im, (pad, pad))
    for i in range(pad):
        out.paste(im.crop((0, 0, 1, h)), (i, pad))
        out.paste(im.crop((w - 1, 0, w, h)), (w + pad + i, pad))
    row_top = out.crop((0, pad, w + pad * 2, pad + 1))
    row_bot = out.crop((0, pad + h - 1, w + pad * 2, pad + h))
    for i in range(pad):
        out.paste(row_top, (0, i))
        out.paste(row_bot, (0, h + pad + i))
    return out


def build_ui():
    parts = []
    for name, (fname, slice_px) in UI_PARTS.items():
        parts.append((name, Image.open(os.path.join(SRC, UIP, fname)).convert("RGBA"), slice_px))
    # 직접 그린 단순 도형: 그림자, 빛무리, 흰 점
    shadow = Image.new("RGBA", (64, 24), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).ellipse((4, 4, 60, 20), fill=(0, 0, 0, 150))
    parts.append(("shadow", shadow.filter(ImageFilter.GaussianBlur(2)), 0))
    glow = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
    gp = glow.load()
    for y in range(96):
        for x in range(96):
            d = math.hypot(x - 47.5, y - 47.5) / 47.5
            gp[x, y] = (255, 255, 255, int(255 * max(0.0, 1 - d) ** 1.6))
    parts.append(("glow", glow, 0))
    parts.append(("white", Image.new("RGBA", (8, 8), (255, 255, 255, 255)), 0))

    size = 512
    sheet = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    x = y = row_h = 0
    for name, im, slice_px in parts:
        ex = extrude(im, 2)
        if x + ex.width > size:
            x, y, row_h = 0, y + row_h, 0
        sheet.paste(ex, (x, y))
        ui_meta[name] = dict(x=x + 2, y=y + 2, w=im.width, h=im.height, slice=slice_px)
        x += ex.width
        row_h = max(row_h, ex.height)
    assert y + row_h <= size
    return save(sheet, "ui"), size


# ============================================================ 배경
bg_meta = {}


def compose(paths, height=None):
    base = None
    for p in paths:
        im = Image.open(os.path.join(SRC, p)).convert("RGBA")
        if base is None:
            base = Image.new("RGBA", im.size, (0, 0, 0, 0))
        if im.size != base.size:
            canvas = Image.new("RGBA", base.size, (0, 0, 0, 0))
            canvas.paste(im, (0, base.height - im.height))
            im = canvas
        base = Image.alpha_composite(base, im)
    return base


def bg_layer(key, im, speed):
    """레이어 하나: 내용은 텍스처 왼쪽 위에 두고 실제 크기를 기록한다 (가로로 이어 붙여 흐르게 한다)."""
    w, h = im.size
    sheet = Image.new("RGBA", (pot(w), pot(h)), (0, 0, 0, 0))
    sheet.paste(clean(im), (0, 0))
    tex = save(sheet, f"BG/{key}")
    return dict(tex=tex, w=sheet.width, h=sheet.height, cw=w, ch=h, speed=speed)


def build_backgrounds():
    f = "oga_parallax_forest_pack/parallax_forest_pack/layers/parallax-forest-"
    bg_meta["forest"] = [
        bg_layer("forest_far", compose([f + "back-trees.png", f + "lights.png"]), 0.15),
        bg_layer("forest_mid", compose([f + "middle-trees.png"]), 0.4),
        bg_layer("forest_near", compose([f + "front-trees.png"]), 0.8),
    ]
    m = "oga_parallax_mountain_pack/parallax_mountain_pack/layers/parallax-mountain-"
    sky = compose([m + "bg.png", m + "montain-far.png"])
    bg_meta["mountain"] = [
        bg_layer("mountain_sky", sky, 0.0),
        bg_layer("mountain_far", compose([m + "mountains.png"]), 0.15),
        bg_layer("mountain_mid", compose([m + "trees.png"]), 0.4),
        bg_layer("mountain_near", compose([m + "foreground-trees.png"]), 0.8),
    ]
    # 지면: 풀 + 흙 타일 (2배 확대)
    t = Image.open(os.path.join(SRC, "tiny-platformer-hills-asset-pack__Tiny_Platformer_-_Hills_Asset_Pack",
                                "Tiny Platformer - Hills Asset Pack", "Tileset(16x16)", "Tileset.png")).convert("RGBA")
    grass, dirt = t.crop((48, 16, 64, 32)), t.crop((48, 48, 64, 64))
    strip = Image.new("RGBA", (256, 32), (0, 0, 0, 0))
    for i in range(16):
        strip.paste(grass, (i * 16, 0))
        strip.paste(dirt, (i * 16, 16))
    strip = strip.resize((512, 64), Image.NEAREST)
    bg_meta["ground"] = dict(tex=save(strip, "BG/ground"), w=512, h=64, cw=512, ch=64, speed=1.0)


# ============================================================ Lua 출력
def lua(v, indent=1):
    pad = "    " * indent
    if isinstance(v, dict):
        items = []
        for k, val in v.items():
            key = k if isinstance(k, str) and k.isidentifier() else f"[{lua(k)}]"
            items.append(f"{key} = {lua(val, indent + 1)}")
        one = "{ " + ", ".join(items) + " }"
        if len(one) < 150 and "\n" not in one:
            return one
        return "{\n" + "".join(f"{pad}{it},\n" for it in items) + "    " * (indent - 1) + "}"
    if isinstance(v, (list, tuple)):
        one = "{ " + ", ".join(lua(x, indent + 1) for x in v) + " }"
        if len(one) < 150 and "\n" not in one:
            return one
        return "{\n" + "".join(f"{pad}{lua(x, indent + 1)},\n" for x in v) + "    " * (indent - 1) + "}"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str):
        return '"' + v + '"'
    if isinstance(v, float) and v == int(v):
        return str(int(v))
    return str(v)


def main():
    if os.path.isdir(OUT):
        shutil.rmtree(OUT)
    os.makedirs(OUT)

    for key, spec in SPRITES.items():
        build_sprite(key, spec)
    for key, (fname, maxn, fps) in FX_GRID.items():
        im = Image.open(os.path.join(SRC, FXP, fname)).convert("RGBA")
        n = im.width // 100
        frames = [im.crop((c * 100, r * 100, c * 100 + 100, r * 100 + 100)) for r in range(im.height // 100) for c in range(n)]
        frames = [f for f in frames if f.getbbox()]
        build_fx(key, subsample(frames, maxn), fps * maxn / max(1, len(frames)) if len(frames) > maxn else fps)
    for key, (directory, fname, fw, fps) in FX_STRIP.items():
        build_fx(key, strip_frames(find(directory, fname), fw), fps)
    icons_tex, icons_size = build_icons()
    ui_tex, ui_size = build_ui()
    build_backgrounds()

    # 애드온 목록용 아이콘
    chest = Image.open(os.path.join(SRC, ICON_SRC, "I_Chest01.png")).convert("RGBA").resize((64, 64), Image.NEAREST)
    save(clean(chest), "addon")

    if FONT_DIR:
        os.makedirs(os.path.join(OUT, "Fonts"), exist_ok=True)
        shutil.copy(os.path.join(FONT_DIR, "Jua-Regular.ttf"), os.path.join(OUT, "Fonts", "Jua-Regular.ttf"))
        shutil.copy(os.path.join(FONT_DIR, "Jua-OFL.txt"), os.path.join(OUT, "Fonts", "OFL.txt"))

    for meta in fx_meta.values():
        meta["fps"] = round(meta["fps"], 1)
    with open(LUA, "w", encoding="utf8") as f:
        f.write("-- 자동 생성 파일 (tools/build_assets.py). 직접 고치지 마세요.\n")
        f.write("-- 외부 무료 에셋으로 만든 텍스처 목록과 프레임 좌표. 출처와 라이선스는 CREDITS.md 참고.\n")
        f.write("local _, ns = ...\nlocal A = {}\nns.Assets = A\n\n")
        f.write('A.DIR = "Interface\\\\AddOns\\\\AzerothIdle\\\\Assets\\\\"\n')
        f.write('A.EXT = ".tga"\n')
        f.write('A.FONT = A.DIR .. "Fonts\\\\Jua-Regular.ttf"\n\n')
        f.write("-- 스프라이트: cw/ch 칸 크기, ax/ay 발 위치(칸 안), bw/bh 대기 자세 크기, anims = { 시작, 개수, fps }\n")
        f.write("A.SPRITES = " + lua({k: dict(v, anims={a: list(t) for a, t in v["anims"].items()}) for k, v in sprite_meta.items()}) + "\n\n")
        f.write("A.FX = " + lua(fx_meta) + "\n\n")
        f.write(f'A.ICONS = {{ tex = "{icons_tex}", w = {icons_size[0]}, h = {icons_size[1]}, cell = 34, map = ' + lua({k: list(v) for k, v in icon_map.items()}, 2) + " }\n\n")
        f.write(f'A.UI = {{ tex = "{ui_tex}", size = {ui_size}, parts = ' + lua(ui_meta, 2) + " }\n\n")
        f.write("A.BG = " + lua(bg_meta) + "\n")

    total = sum(os.path.getsize(p) for p in glob.glob(os.path.join(OUT, "**", "*"), recursive=True) if os.path.isfile(p))
    print(f"sprites {len(sprite_meta)}, fx {len(fx_meta)}, icons {len(icon_map)}, ui parts {len(ui_meta)}")
    print(f"assets total {total / 1048576:.1f} MB")
    for k, v in sprite_meta.items():
        print(f"  {k:16s} {v['w']}x{v['h']} cell {v['cw']}x{v['ch']} idle {v['bw']}x{v['bh']}")


if __name__ == "__main__":
    main()
