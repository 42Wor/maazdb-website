#!/usr/bin/env python3
"""Generate production Option-C technical diagrams and brand PNG assets for MaazDB v13.6.0."""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
PUB = ROOT / "public"
OUT = PUB / "images"
OUT.mkdir(parents=True, exist_ok=True)

# Option C — Deep Slate palette
BG = (11, 14, 20, 255)              # #0B0E14
SURFACE = (18, 23, 33, 255)         # #121721
SURFACE_RAISED = (26, 33, 48, 255)  # #1A2130
GRID = (20, 26, 38, 255)            # #141A26
BORDER = (38, 48, 66, 255)          # #263042
BORDER_STRONG = (55, 69, 94, 255)   # #37455E
RED = (224, 79, 62, 255)            # #E04F3E
RED_FILL = (224, 79, 62, 32)
AMBER = (229, 169, 60, 255)         # #E5A93C
AMBER_FILL = (229, 169, 60, 30)
TEXT = (243, 245, 248, 255)         # #F3F5F8
TEXT_SEC = (180, 190, 206, 255)     # #B4BECE
TEXT_MUTED = (124, 136, 158, 255)   # #7C889E
CLEAR = (0, 0, 0, 0)

FONT_DIR = Path(r"C:\Windows\Fonts")
S = 2  # 2x supersampling for crisp anti-aliased rendering


def font(kind: str, size: int) -> ImageFont.FreeTypeFont:
    candidates = {
        "sans": [FONT_DIR / "segoeui.ttf", FONT_DIR / "arial.ttf"],
        "sans_semi": [FONT_DIR / "segoeuisl.ttf", FONT_DIR / "segoeuib.ttf", FONT_DIR / "arialbd.ttf"],
        "sans_bold": [FONT_DIR / "segoeuib.ttf", FONT_DIR / "arialbd.ttf"],
        "mono": [FONT_DIR / "consola.ttf", FONT_DIR / "cour.ttf"],
        "mono_bold": [FONT_DIR / "consolab.ttf", FONT_DIR / "courbd.ttf"],
    }[kind]
    for path in candidates:
        if path.exists():
            return ImageFont.truetype(str(path), size * S)
    return ImageFont.load_default()


def draw_grid(draw: ImageDraw.ImageDraw, w: int, h: int, step: int = 60) -> None:
    st = step * S
    for x in range(st, w * S, st):
        draw.line([(x, 0), (x, h * S)], fill=GRID, width=1)
    for y in range(st, h * S, st):
        draw.line([(0, y), (w * S, y)], fill=GRID, width=1)


def rbox(
    draw: ImageDraw.ImageDraw,
    box: tuple[int, int, int, int],
    radius: int = 8,
    fill=SURFACE,
    outline=BORDER,
    width: int = 2,
) -> None:
    x0, y0, x1, y1 = (v * S for v in box)
    draw.rounded_rectangle([x0, y0, x1, y1], radius=radius * S, fill=fill, outline=outline, width=width * S)


def pill(
    draw: ImageDraw.ImageDraw,
    x: int,
    y: int,
    label: str,
    fnt: ImageFont.FreeTypeFont,
    fg=TEXT_SEC,
    bg=SURFACE_RAISED,
    border=BORDER,
    pad_x: int = 12,
    pad_y: int = 6,
) -> int:
    tb = draw.textbbox((0, 0), label, font=fnt)
    tw = (tb[2] - tb[0]) // S
    th = (tb[3] - tb[1]) // S
    w = tw + pad_x * 2
    h = th + pad_y * 2 + 2
    rbox(draw, (x, y, x + w, y + h), radius=5, fill=bg, outline=border, width=1)
    draw.text(((x + pad_x) * S, (y + pad_y - 1) * S), label, font=fnt, fill=fg)
    return w


def txt(draw: ImageDraw.ImageDraw, x: int, y: int, label: str, fnt: ImageFont.FreeTypeFont, fill=TEXT) -> None:
    draw.text((x * S, y * S), label, font=fnt, fill=fill)


def txt_center(draw: ImageDraw.ImageDraw, cx: int, cy: int, label: str, fnt: ImageFont.FreeTypeFont, fill=TEXT) -> None:
    tb = draw.textbbox((0, 0), label, font=fnt)
    tw = tb[2] - tb[0]
    th = tb[3] - tb[1]
    draw.text((cx * S - tw // 2 - tb[0], cy * S - th // 2 - tb[1]), label, font=fnt, fill=fill)


def arrow_h(
    draw: ImageDraw.ImageDraw,
    x0: int,
    x1: int,
    y: int,
    color=RED,
    label: str | None = None,
    fnt: ImageFont.FreeTypeFont | None = None,
) -> None:
    sx0, sx1, sy = x0 * S, x1 * S, y * S
    dir_sign = 1 if sx1 > sx0 else -1
    draw.line([(sx0, sy), (sx1 - dir_sign * 10 * S, sy)], fill=color, width=3 * S)
    head = [
        (sx1, sy),
        (sx1 - dir_sign * 13 * S, sy - 7 * S),
        (sx1 - dir_sign * 13 * S, sy + 7 * S),
    ]
    draw.polygon(head, fill=color)
    if label and fnt:
        txt_center(draw, (x0 + x1) // 2, y - 16, label, fnt, fill=color)


def arrow_v(
    draw: ImageDraw.ImageDraw,
    x: int,
    y0: int,
    y1: int,
    color=AMBER,
    label: str | None = None,
    fnt: ImageFont.FreeTypeFont | None = None,
) -> None:
    sx, sy0, sy1 = x * S, y0 * S, y1 * S
    dir_sign = 1 if sy1 > sy0 else -1
    draw.line([(sx, sy0), (sx, sy1 - dir_sign * 10 * S)], fill=color, width=2 * S)
    head = [
        (sx, sy1),
        (sx - 6 * S, sy1 - dir_sign * 12 * S),
        (sx + 6 * S, sy1 - dir_sign * 12 * S),
    ]
    draw.polygon(head, fill=color)
    if label and fnt:
        txt(draw, x + 10, (y0 + y1) // 2 - 8, label, fnt, fill=color)


def draw_bullets(
    draw: ImageDraw.ImageDraw,
    x: int,
    y: int,
    items: list[str],
    fnt: ImageFont.FreeTypeFont,
    bullet_color=AMBER,
    text_color=TEXT_SEC,
    line_gap: int = 34,
) -> None:
    for i, item in enumerate(items):
        iy = y + i * line_gap
        draw.rectangle([x * S, (iy + 6) * S, (x + 6) * S, (iy + 12) * S], fill=bullet_color)
        txt(draw, x + 16, iy, item, fnt, fill=text_color)


def make_storage_engine() -> None:
    w, h = 1800, 1100
    img = Image.new("RGBA", (w * S, h * S), BG)
    d = ImageDraw.Draw(img, "RGBA")
    draw_grid(d, w, h)
    rbox(d, (1, 1, w - 2, h - 2), radius=0, fill=CLEAR, outline=BORDER, width=2)

    f_eyebrow = font("mono_bold", 14)
    f_title = font("sans_bold", 26)
    f_card_title = font("mono_bold", 16)
    f_tag = font("mono", 13)
    f_item = font("sans", 15)
    f_arrow = font("mono_bold", 12)

    # Header bar
    rbox(d, (40, 32, w - 40, 108), radius=8, fill=SURFACE, outline=BORDER, width=1)
    txt(d, 64, 48, "MAAZDB v13.6.0  ·  STORAGE ENGINE ARCHITECTURE", f_eyebrow, fill=AMBER)
    txt(d, 64, 72, "WAL -> MemTable -> Columnar Disk  |  PrimaryIndex & MVCC Snapshot Isolation", f_item, fill=TEXT_SEC)
    pill(d, w - 348, 52, "PAGE_SIZE 4096 B  ·  LRU POOL", f_tag, fg=TEXT, bg=SURFACE_RAISED, border=BORDER_STRONG)

    # Upper lane container label
    txt(d, 48, 128, "WRITE & CHECKPOINT PIPELINE", f_eyebrow, fill=RED)

    # 4 Write path cards
    cards = [
        (48, 160, 410, 470, "01 · SQL ENGINE", "src/sql/engine.rs", [
            "Assign monotonic TxID (u64)",
            "Acquire row_locks (HashMap)",
            "Parse AST (DDL / DML / Query)",
            "Track active transactions",
        ]),
        (470, 160, 865, 470, "02 · WRITE-AHEAD LOG", "{db}/wal.log", [
            "8B BE len + bincode (tbl, Row)",
            "1 MB BufWriter auto-flush",
            "500 ms background fsync()",
            "Replay on startup; truncate post-flush",
        ]),
        (925, 160, 1320, 470, "03 · MEMTABLE", "BTreeMap<u64, Arc<Row>>", [
            "Indexed by row_id (RwLock)",
            "Row versions: xmin & xmax",
            "drain_table() preserves order",
            "Flush trigger: >5s or >5 MB WAL",
        ]),
        (1380, 160, 1752, 470, "04 · COLUMNAR DISK", "{table}/{col}.bin", [
            "BufferPoolManager (15,000 pages)",
            "4,096 B pages with LRU eviction",
            "12B nonce + ChaCha20 page body",
            "Idle frames purged after 60s",
        ]),
    ]

    for idx, (x0, y0, x1, y1, title, sub, items) in enumerate(cards):
        accent = RED if idx < 3 else AMBER
        rbox(d, (x0, y0, x1, y1), radius=8, fill=SURFACE, outline=BORDER_STRONG if idx == 3 else BORDER, width=2)
        rbox(d, (x0, y0, x1, y0 + 74), radius=8, fill=SURFACE_RAISED, outline=BORDER, width=1)
        d.rectangle([x0 * S, y0 * S, x1 * S, (y0 + 4) * S], fill=accent)
        txt(d, x0 + 20, y0 + 18, title, f_card_title, fill=TEXT)
        txt(d, x0 + 20, y0 + 44, sub, f_tag, fill=accent)
        draw_bullets(d, x0 + 20, y0 + 102, items, f_item, bullet_color=accent, text_color=TEXT_SEC, line_gap=48)

    arrow_h(d, 412, 468, 315, color=RED, label="log", fnt=f_arrow)
    arrow_h(d, 867, 923, 315, color=RED, label="insert", fnt=f_arrow)
    arrow_h(d, 1322, 1378, 315, color=RED, label="flush", fnt=f_arrow)

    # Vertical connectors from upper path to lower index/MVCC plane
    arrow_v(d, 1122, 472, 560, color=AMBER, label="index pk", fnt=f_arrow)
    arrow_v(d, 1566, 472, 560, color=AMBER, label="read pages", fnt=f_arrow)

    # Lower lane label
    txt(d, 48, 526, "INDEXING & LOCK-FREE MVCC READ PATH", f_eyebrow, fill=AMBER)

    lower_cards = [
        (48, 560, 588, 975, "PRIMARY KEY INDEX", "IndexStore · root.idx -> chunk_<id>.idx", [
            "Sorted BTreeMap<String, usize> chunks",
            "Max 20,000 keys per chunk before split",
            "16-chunk LRU cache (~20 MB max RAM)",
            "primary_meta.idx stores next_row_id",
            "O(1) chunk lookup via in-memory root_map",
        ], "CHUNKED B-TREE INDEX"),
        (618, 560, 1158, 975, "SPARSE & POINT LOOKUP", "{table}/{col}.sparse + fixed offsets", [
            "Fixed types: byte_offset = row_idx * size",
            "Var-len (Text, UUID): checkpoint / 1,000 rows",
            "partition_point() jumps to nearest block",
            "4,084 B encrypted payload per page",
            "Avoids full sequential column scans",
        ], "COLUMN PROJECTION"),
        (1188, 560, 1752, 975, "MVCC SNAPSHOT ISOLATION", "TransactionManager · TxSnapshot", [
            "Monotonic TxID starting at 1 (0 reserved)",
            "Snapshot cloned once per query start",
            "Pure lock-free is_visible(&row) filter",
            "xmin <= current_tx_id & not active",
            "xmax == 0 or deleted after snapshot",
        ], "READERS NEVER BLOCK WRITERS"),
    ]

    for x0, y0, x1, y1, title, sub, items, badge in lower_cards:
        rbox(d, (x0, y0, x1, y1), radius=8, fill=SURFACE, outline=BORDER, width=2)
        rbox(d, (x0, y0, x1, y0 + 74), radius=8, fill=SURFACE_RAISED, outline=BORDER, width=1)
        d.rectangle([x0 * S, y0 * S, x1 * S, (y0 + 4) * S], fill=AMBER)
        txt(d, x0 + 22, y0 + 18, title, f_card_title, fill=TEXT)
        txt(d, x0 + 22, y0 + 44, sub, f_tag, fill=AMBER)
        draw_bullets(d, x0 + 22, y0 + 102, items, f_item, bullet_color=AMBER, text_color=TEXT_SEC, line_gap=44)
        pill(d, x0 + 22, y1 - 54, badge, f_tag, fg=AMBER, bg=AMBER_FILL, border=AMBER)

    # Bottom footer bar
    rbox(d, (48, 1005, w - 48, 1062), radius=6, fill=SURFACE, outline=BORDER, width=1)
    txt(d, 72, 1023, "DURABILITY: WAL fsync + ordered MemTable drain", f_tag, fill=TEXT_SEC)
    txt(d, 690, 1023, "STORAGE: Columnar .bin + sparse index", f_tag, fill=TEXT_SEC)
    txt(d, 1210, 1023, "ISOLATION: MVCC (xmin / xmax) + row locks", f_tag, fill=AMBER)

    out = img.resize((w, h), Image.Resampling.LANCZOS).convert("RGB")
    out.save(OUT / "storage-engine.png", "PNG", optimize=True)


def make_encryption_flow() -> None:
    w, h = 1600, 1000
    img = Image.new("RGBA", (w * S, h * S), BG)
    d = ImageDraw.Draw(img, "RGBA")
    draw_grid(d, w, h)
    rbox(d, (1, 1, w - 2, h - 2), radius=0, fill=CLEAR, outline=BORDER, width=2)

    f_eyebrow = font("mono_bold", 14)
    f_card_title = font("mono_bold", 16)
    f_tag = font("mono", 13)
    f_item = font("sans", 15)
    f_big = font("mono_bold", 20)
    f_arrow = font("mono_bold", 12)

    # Header
    rbox(d, (40, 32, w - 40, 108), radius=8, fill=SURFACE, outline=BORDER, width=1)
    txt(d, 64, 48, "AT-REST PAGE ENCRYPTION  ·  src/storage/mod.rs", f_eyebrow, fill=AMBER)
    txt(d, 64, 72, "In-place ChaCha20 encryption per 4 KB columnar page frame (no AEAD tag, no KMS)", f_item, fill=TEXT_SEC)
    pill(d, w - 270, 52, "NONCE_SIZE = 12 B", f_tag, fg=RED, bg=RED_FILL, border=RED)

    # Step 1..3 pipeline
    pipe_cards = [
        (48, 145, 485, 405, "01 · BUFFER POOL FRAME", "RAM · 4,096 B Page", [
            "Dirty page evicted or flushed",
            "Payload region: bytes 12..4096",
            "4,084 bytes columnar values",
        ], AMBER),
        (560, 145, 1040, 405, "02 · CHACHA20 IN-PLACE", "apply_cipher_in_place()", [
            "Fresh 12B nonce via thread_rng()",
            "Prefix nonce at bytes 0..12",
            "XOR keystream with 32B static key",
        ], RED),
        (1115, 145, 1552, 405, "03 · DISK COLUMN FILE", "{col}.bin", [
            "Written at offset page_idx * 4096",
            "Every page holds unique 12B nonce",
            "read_page() reverses XOR in place",
        ], AMBER),
    ]
    for x0, y0, x1, y1, title, sub, items, accent in pipe_cards:
        rbox(d, (x0, y0, x1, y1), radius=8, fill=SURFACE, outline=BORDER_STRONG if accent == RED else BORDER, width=2)
        rbox(d, (x0, y0, x1, y0 + 70), radius=8, fill=SURFACE_RAISED, outline=BORDER, width=1)
        d.rectangle([x0 * S, y0 * S, x1 * S, (y0 + 4) * S], fill=accent)
        txt(d, x0 + 20, y0 + 16, title, f_card_title, fill=TEXT)
        txt(d, x0 + 20, y0 + 42, sub, f_tag, fill=accent)
        draw_bullets(d, x0 + 20, y0 + 96, items, f_item, bullet_color=accent, text_color=TEXT_SEC, line_gap=44)

    arrow_h(d, 487, 558, 275, color=RED, label="encrypt", fnt=f_arrow)
    arrow_h(d, 1042, 1113, 275, color=RED, label="write_all", fnt=f_arrow)

    # Byte-exact page layout diagram
    rbox(d, (48, 445, w - 48, 695), radius=8, fill=SURFACE, outline=BORDER, width=2)
    txt(d, 72, 468, "ON-DISK PAGE STRUCTURE  (PAGE_SIZE = 4,096 BYTES)", f_eyebrow, fill=AMBER)

    # Byte markers
    txt(d, 72, 502, "byte 0", f_tag, fill=TEXT_MUTED)
    txt(d, 300, 502, "byte 12", f_tag, fill=AMBER)
    txt(d, w - 155, 502, "byte 4,096", f_tag, fill=TEXT_MUTED)

    # Nonce segment + Ciphertext segment
    rbox(d, (72, 530, 312, 635), radius=6, fill=AMBER_FILL, outline=AMBER, width=2)
    txt_center(d, 192, 566, "12-BYTE NONCE", f_card_title, fill=AMBER)
    txt_center(d, 192, 598, "NONCE_SIZE = 12", f_tag, fill=TEXT)

    rbox(d, (320, 530, w - 72, 635), radius=6, fill=RED_FILL, outline=RED, width=2)
    txt_center(d, 924, 566, "CHACHA20 CIPHERTEXT PAYLOAD  (4,084 BYTES)", f_big, fill=TEXT)
    txt_center(d, 924, 602, "column values encrypted in place  |  zero-padded unused tail", f_tag, fill=TEXT_SEC)

    txt(d, 72, 654, "Page layout: 12-byte random nonce || ChaCha20 ciphertext  (note: visually expanded nonce width for legibility)", f_tag, fill=TEXT_MUTED)

    # Explicit Boundaries Warning Box
    rbox(d, (48, 730, w - 48, 956), radius=8, fill=SURFACE, outline=RED, width=2)
    d.rectangle([48 * S, 730 * S, 58 * S, 956 * S], fill=RED)
    txt(d, 78, 750, "EXPLICIT CRYPTOGRAPHIC BOUNDARIES (HONEST THREAT MODEL)", f_eyebrow, fill=RED)

    bounds = [
        (78, 790, 520, 934, "01 · NOT AEAD", [
            "Raw ChaCha20 stream cipher",
            "No Poly1305 authentication tag",
            "Confidentiality only; no tamper detection",
        ]),
        (555, 790, 1020, 934, "02 · NO KMS OR ROTATION", [
            "Uses static compiled-in 32B key",
            "No external KMS integration",
            "No key config in maazdb.toml",
        ]),
        (1055, 790, 1528, 934, "03 · UNENCRYPTED AUX FILES", [
            "wal.log, system.cat, catalog.bin",
            "users.json (Argon2id hashes)",
            "*.idx, *.sparse, db_info.json",
        ]),
    ]
    for x0, y0, x1, y1, btitle, bitems in bounds:
        rbox(d, (x0, y0, x1, y1), radius=6, fill=SURFACE_RAISED, outline=BORDER, width=1)
        txt(d, x0 + 16, y0 + 14, btitle, f_card_title, fill=TEXT)
        draw_bullets(d, x0 + 16, y0 + 48, bitems, f_tag, bullet_color=RED, text_color=TEXT_SEC, line_gap=26)

    out = img.resize((w, h), Image.Resampling.LANCZOS).convert("RGB")
    out.save(OUT / "encryption-flow.png", "PNG", optimize=True)


def make_protocol_frame() -> None:
    w, h = 1800, 900
    img = Image.new("RGBA", (w * S, h * S), CLEAR)
    d = ImageDraw.Draw(img, "RGBA")

    f_eyebrow = font("mono_bold", 14)
    f_card_title = font("mono_bold", 16)
    f_tag = font("mono", 13)
    f_item = font("sans", 15)
    f_big = font("mono_bold", 18)

    # Outer translucent-friendly frame backing
    rbox(d, (8, 8, w - 8, h - 8), radius=10, fill=BG, outline=BORDER, width=2)
    draw_grid(d, w, h, step=60)

    # Header bar
    rbox(d, (36, 28, w - 36, 94), radius=8, fill=SURFACE, outline=BORDER, width=1)
    txt(d, 58, 48, "PROTOCOL v2.1  ·  8-BYTE BIG-ENDIAN WIRE FRAME", f_eyebrow, fill=AMBER)
    px = 960
    for badge_lbl, col in [
        ("TLS 1.3 (rustls)", TEXT),
        ("TCP_NODELAY", TEXT),
        ("10 MB PAYLOAD CAP", RED),
        ("16 CONCURRENT / CONN", AMBER),
    ]:
        pw = pill(d, px, 43, badge_lbl, f_tag, fg=col, bg=SURFACE_RAISED, border=BORDER_STRONG)
        px += pw + 12

    # 8-byte header bracket + frame bar
    txt(d, 58, 114, "8-BYTE BIG-ENDIAN HEADER (BYTES 0..8)", f_eyebrow, fill=AMBER)
    d.line([(40 * S, 142 * S), (964 * S, 142 * S)], fill=AMBER, width=2 * S)
    d.line([(40 * S, 142 * S), (40 * S, 152 * S)], fill=AMBER, width=2 * S)
    d.line([(964 * S, 142 * S), (964 * S, 152 * S)], fill=AMBER, width=2 * S)

    txt(d, 988, 114, "VARIABLE PAYLOAD (0 .. 10,485,760 BYTES)", f_eyebrow, fill=TEXT_SEC)

    segs = [
        (40, 210, "ptype", "u8  ·  @0  (1 B)", "0x10..0x20", RED, RED_FILL),
        (218, 398, "flags", "u8  ·  @1  (1 B)", "0x02 active", AMBER, AMBER_FILL),
        (406, 650, "req_id", "u16 BE  ·  @2..4  (2 B)", "correlation id", BORDER_STRONG, SURFACE_RAISED),
        (658, 964, "payload_len", "u32 BE  ·  @4..8  (4 B)", "<= 10 MB cap", BORDER_STRONG, SURFACE_RAISED),
        (978, 1760, "payload", "UTF-8 SQL / JSON / Auth  ·  @8..", "Multiplexed request or response body", BORDER, SURFACE),
    ]
    for x0, x1, name, meta, desc, outline, fill in segs:
        rbox(d, (x0, 158, x1, 294), radius=6, fill=fill, outline=outline, width=2)
        cx = (x0 + x1) // 2
        txt_center(d, cx, 194, name, f_big, fill=TEXT)
        txt_center(d, cx, 228, meta, f_tag, fill=AMBER if outline == AMBER else TEXT_SEC)
        txt_center(d, cx, 260, desc, f_tag, fill=TEXT_MUTED if fill == SURFACE_RAISED else TEXT)

    # Flag bitfield legend strip
    rbox(d, (40, 314, w - 40, 386), radius=6, fill=SURFACE, outline=BORDER, width=1)
    txt(d, 60, 340, "FLAGS BITFIELD:", f_eyebrow, fill=TEXT_SEC)
    pill(d, 250, 333, "0x01  FLAG_COMPRESSED [RESERVED]", f_tag, fg=TEXT_MUTED, bg=SURFACE_RAISED, border=BORDER)
    pill(d, 635, 333, "0x02  FLAG_EARLY_DATA [ACTIVE · 0-RTT READ-ONLY]", f_tag, fg=AMBER, bg=AMBER_FILL, border=AMBER)
    pill(d, 1145, 333, "0x04  FLAG_LAST_CHUNK [RESERVED]", f_tag, fg=TEXT_MUTED, bg=SURFACE_RAISED, border=BORDER)

    # Bottom two panels: Handshake & Multiplexing
    rbox(d, (40, 412, 886, 862), radius=8, fill=SURFACE, outline=BORDER, width=2)
    rbox(d, (40, 412, 886, 476), radius=8, fill=SURFACE_RAISED, outline=BORDER, width=1)
    d.rectangle([40 * S, 412 * S, 886 * S, 416 * S], fill=RED)
    txt(d, 62, 434, "3-STEP AUTHENTICATION HANDSHAKE", f_card_title, fill=TEXT)

    steps = [
        ("1 · S -> C", "0x10 CHALLENGE_REQ", "Server emits 32-byte random nonce", AMBER),
        ("2 · C -> S", "0x11 CHALLENGE_RESP", "username\\0password\\0driver_id\\0hmac_sha256_hex", RED),
        ("3 · S -> C", "0x12 AUTH_OK / 0x13 ERR", "Checks ALLOWED_DRIVERS + HMAC + Argon2id", AMBER),
    ]
    for i, (direction, code, detail, col) in enumerate(steps):
        sy = 500 + i * 116
        rbox(d, (62, sy, 864, sy + 94), radius=6, fill=BG, outline=BORDER, width=1)
        pill(d, 80, sy + 18, direction, f_tag, fg=col, bg=SURFACE_RAISED, border=col)
        txt(d, 215, sy + 20, code, f_card_title, fill=TEXT)
        txt(d, 80, sy + 58, detail, f_tag, fill=TEXT_SEC)

    rbox(d, (914, 412, w - 40, 862), radius=8, fill=SURFACE, outline=BORDER, width=2)
    rbox(d, (914, 412, w - 40, 476), radius=8, fill=SURFACE_RAISED, outline=BORDER, width=1)
    d.rectangle([914 * S, 412 * S, (w - 40) * S, 416 * S], fill=AMBER)
    txt(d, 936, 434, "MULTIPLEXING & 0-RTT IDEMPOTENCY FILTER", f_card_title, fill=TEXT)

    q_items = [
        ("0x20 QUERY (C -> S)", "Dispatches SQL with unique u16 req_id over shared TLS 1.3 socket", RED),
        ("is_mutating() Guard", "Blocks INSERT/UPDATE/DELETE/DROP/CREATE/ALTER if FLAG_EARLY_DATA set", AMBER),
        ("0x02 MSG / 0x03 DATA", "Streamed out-of-order by req_id; Semaphore(16); 60s idle timeout", TEXT),
    ]
    for i, (qtitle, qdetail, col) in enumerate(q_items):
        sy = 500 + i * 116
        rbox(d, (936, sy, w - 62, sy + 94), radius=6, fill=BG, outline=BORDER, width=1)
        d.rectangle([936 * S, sy * S, 944 * S, (sy + 94) * S], fill=col)
        txt(d, 962, sy + 18, qtitle, f_card_title, fill=TEXT)
        txt(d, 962, sy + 56, qdetail, f_tag, fill=TEXT_SEC)

    out = img.resize((w, h), Image.Resampling.LANCZOS)
    out.save(OUT / "protocol-v2-frame.png", "PNG", optimize=True)


def make_og_image() -> None:
    w, h = 1200, 630
    img = Image.new("RGBA", (w * S, h * S), BG)
    d = ImageDraw.Draw(img, "RGBA")
    draw_grid(d, w, h, step=56)
    rbox(d, (1, 1, w - 2, h - 2), radius=0, fill=CLEAR, outline=BORDER, width=2)
    d.rectangle([0, 0, w * S, 6 * S], fill=RED)

    f_eyebrow = font("mono_bold", 16)
    f_display = font("sans_bold", 70)
    f_sub = font("sans", 24)
    f_tag = font("mono", 14)

    txt(d, 64, 72, "MAAZDB  v13.6.0  ·  PROTOCOL v2.1", f_eyebrow, fill=AMBER)
    txt(d, 64, 118, "MaazDB", f_display, fill=TEXT)
    txt(d, 64, 218, "Rust relational database built for the long run.", f_sub, fill=TEXT_SEC)
    txt(d, 64, 258, "Columnar disk storage · MVCC · TLS 1.3 · ChaCha20", f_sub, fill=TEXT_MUTED)

    # Spec pills
    r1 = ["WAL + MemTable", "MVCC (xmin/xmax)", "TLS 1.3 (rustls)"]
    r2 = ["ChaCha20 Pages", "4 Official SDKs", "maazdb-cli"]
    px = 64
    for lbl in r1:
        px += pill(d, px, 352, lbl, f_tag, fg=TEXT, bg=SURFACE, border=BORDER_STRONG) + 12
    px = 64
    for lbl in r2:
        px += pill(d, px, 404, lbl, f_tag, fg=AMBER, bg=AMBER_FILL, border=AMBER) + 12

    d.line([(64 * S, 515 * S), (720 * S, 515 * S)], fill=BORDER, width=2)
    txt(d, 64, 540, "maazdb.vercel.app", f_eyebrow, fill=TEXT_SEC)

    # Right framed panel with rescued dragon emblem
    rbox(d, (772, 64, 1136, 566), radius=12, fill=SURFACE, outline=BORDER_STRONG, width=2)
    d.rectangle([772 * S, 64 * S, 1136 * S, 70 * S], fill=RED)

    icon_src = OUT / "maazdb-ican.png"
    if not icon_src.exists():
        icon_src = OUT / "maazdb-logo-512.png"
    if icon_src.exists():
        emblem = Image.open(icon_src).convert("RGBA")
        target = 270 * S
        emblem.thumbnail((target, target), Image.Resampling.LANCZOS)
        ex = (954 * S) - (emblem.width // 2)
        ey = (286 * S) - (emblem.height // 2)
        img.alpha_composite(emblem, (ex, ey))

    pill(d, 858, 488, "4 OFFICIAL SDKs · 2.0.0", f_tag, fg=TEXT, bg=SURFACE_RAISED, border=BORDER_STRONG)

    out = img.resize((w, h), Image.Resampling.LANCZOS).convert("RGB")
    out.save(OUT / "maazdb-og.png", "PNG", optimize=True)


def make_dragon_and_favicons() -> None:
    size = 1024
    canvas = Image.new("RGBA", (size, size), CLEAR)
    icon_src = OUT / "maazdb-ican.png"
    if not icon_src.exists():
        icon_src = OUT / "maazdb-logo-512.png"

    if icon_src.exists():
        emblem = Image.open(icon_src).convert("RGBA")
        pad_box = 820
        ratio = min(pad_box / emblem.width, pad_box / emblem.height)
        nw = max(1, int(round(emblem.width * ratio)))
        nh = max(1, int(round(emblem.height * ratio)))
        resized = emblem.resize((nw, nh), Image.Resampling.LANCZOS)
        canvas.alpha_composite(resized, ((size - nw) // 2, (size - nh) // 2))

    dragon_path = OUT / "maazdb-dragon.png"
    canvas.save(dragon_path, "PNG", optimize=True)

    for px, name in ((32, "favicon-32.png"), (192, "favicon-192.png"), (180, "apple-touch-icon.png")):
        icon = canvas.resize((px, px), Image.Resampling.LANCZOS)
        icon.save(PUB / name, "PNG", optimize=True)
        icon.save(OUT / name, "PNG", optimize=True)


def main() -> None:
    make_dragon_and_favicons()
    make_og_image()
    make_storage_engine()
    make_encryption_flow()
    make_protocol_frame()


if __name__ == "__main__":
    main()