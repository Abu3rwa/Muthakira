"""Generate Bakir's Rose dawn Android launcher icons."""

from pathlib import Path

from PIL import Image, ImageDraw

BACKGROUND = "#8E3B52"
LEFT_PAGE = "#FFF4E4"
RIGHT_PAGE = "#EFC6AF"
SUN = "#F1BF70"
RAYS = "#EFC17A"

RES = Path(__file__).resolve().parents[1] / "android/app/src/main/res"
LEGACY = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
FOREGROUND = {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324, "xxxhdpi": 432}
MASTER = 4096


def cubic(start, control1, control2, end):
    points = []
    for step in range(65):
        t = step / 64
        u = 1 - t
        points.append(tuple(
            u**3 * start[axis] + 3 * u**2 * t * control1[axis]
            + 3 * u * t**2 * control2[axis] + t**3 * end[axis]
            for axis in range(2)
        ))
    return points


def glyph(size, adaptive=False):
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    # Android shows the central 72dp of a 108dp adaptive foreground.
    artwork_size = size * (2 / 3 if adaptive else 1)
    scale = artwork_size / 192
    offset = (size - artwork_size) / 2

    def shape(points):
        return [(x * scale + offset, y * scale + offset) for x, y in points]

    for start, end in [((96, 37), (96, 46)), ((61, 48), (67, 55)), ((131, 48), (125, 55))]:
        draw.line(shape([start, end]), fill=RAYS, width=round(6 * scale))
        for x, y in (start, end):
            draw.ellipse(shape([(x - 3, y - 3), (x + 3, y + 3)]), fill=RAYS)

    draw.pieslice(shape([(65, 62), (127, 124)]), 180, 360, fill=SUN)
    left = (
        cubic((41, 101), (61, 99), (80, 105), (92, 118))
        + cubic((92, 155), (77, 143), (60, 137), (41, 139))
    )
    right = [(192 - x, y) for x, y in left]
    draw.polygon(shape(left), fill=LEFT_PAGE)
    draw.polygon(shape(right), fill=RIGHT_PAGE)
    return layer


def legacy_tile(size):
    tile = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(tile)
    draw.rounded_rectangle(
        [0, 0, size - 1, size - 1], radius=43 * size / 192, fill=BACKGROUND,
    )
    tile.alpha_composite(glyph(size))
    return tile


if __name__ == "__main__":
    master_tile = legacy_tile(MASTER)
    master_glyph = glyph(MASTER, adaptive=True)

    for density, size in LEGACY.items():
        master_tile.resize((size, size), Image.Resampling.LANCZOS).save(RES / f"mipmap-{density}/ic_launcher.png")
    for density, size in FOREGROUND.items():
        master_glyph.resize((size, size), Image.Resampling.LANCZOS).save(RES / f"mipmap-{density}/ic_launcher_foreground.png")
    print("Bakir Rose dawn launcher icons written")
