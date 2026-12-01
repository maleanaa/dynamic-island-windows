"""Akzentfarbe aus einem Cover-Bild."""
import colorsys

from PySide6.QtGui import QImage


def accent_from_image(path):
    """Kräftige Akzentfarbe aus dem Cover."""
    img = QImage(path)
    if img.isNull():
        return ""
    img = img.scaled(28, 28)
    r_sum = g_sum = b_sum = w_sum = 0.0
    for y in range(img.height()):
        for x in range(img.width()):
            c = img.pixelColor(x, y)
            r, g, b = c.redF(), c.greenF(), c.blueF()
            h, s, v = colorsys.rgb_to_hsv(r, g, b)
            w = (s * s) * v + 0.02
            r_sum += r * w
            g_sum += g * w
            b_sum += b * w
            w_sum += w
    if w_sum <= 0:
        return ""
    h, s, v = colorsys.rgb_to_hsv(r_sum / w_sum, g_sum / w_sum, b_sum / w_sum)
    s = max(s, 0.45) if s > 0.08 else s
    v = max(v, 0.88)
    r, g, b = colorsys.hsv_to_rgb(h, min(s, 0.85), v)
    return "#%02x%02x%02x" % (int(r * 255), int(g * 255), int(b * 255))


def palette_from_image(path, n=5):
    """Bis zu n Hauptfarben des Covers (kräftig, unterschiedliche Farbtöne), als "#rrggbb"."""
    img = QImage(path)
    if img.isNull():
        return []
    img = img.scaled(32, 32)
    bins = {}
    gray = [0.0, 0.0, 0.0, 0.0]
    for y in range(img.height()):
        for x in range(img.width()):
            c = img.pixelColor(x, y)
            r, g, b = c.redF(), c.greenF(), c.blueF()
            h, s, v = colorsys.rgb_to_hsv(r, g, b)
            if v < 0.12:
                continue
            if s < 0.14:
                gray[0] += r; gray[1] += g; gray[2] += b; gray[3] += 1
                continue
            k = int(h * 18) % 18
            w = s * v + 0.05
            e = bins.setdefault(k, [0.0, 0.0, 0.0, 0.0])
            e[0] += r * w; e[1] += g * w; e[2] += b * w; e[3] += w
    ranked = sorted(bins.items(), key=lambda kv: -kv[1][3])
    picked = []
    for k, e in ranked:
        # benachbarte Farbtöne überspringen, damit sich die Farben unterscheiden
        if any(min(abs(k - p), 18 - abs(k - p)) < 2 for p, _ in picked):
            continue
        picked.append((k, e))
        if len(picked) >= n:
            break
    out = []
    for k, e in picked:
        h, s, v = colorsys.rgb_to_hsv(e[0] / e[3], e[1] / e[3], e[2] / e[3])
        r, g, b = colorsys.hsv_to_rgb(h, min(0.85, max(0.45, s)), max(0.75, v))
        out.append((h, "#%02x%02x%02x" % (int(r * 255), int(g * 255), int(b * 255))))
    if not out and gray[3] > 0:
        out.append((0.0, "#%02x%02x%02x" % tuple(int(255 * gray[i] / gray[3]) for i in range(3))))
    # fehlende Farben aus der Hauptfarbe ableiten (Nachbartöne bzw. Grautöne)
    grayish = bool(out) and not picked
    base = out[0][0] if out else 0.6
    i = 1
    while out and len(out) < n:
        h = (base + 0.035 * i * (1 if i % 2 else -1)) % 1.0
        r, g, b = colorsys.hsv_to_rgb(h, 0.0 if grayish else 0.6, max(0.35, 0.9 - 0.12 * i))
        out.append((h, "#%02x%02x%02x" % (int(r * 255), int(g * 255), int(b * 255))))
        i += 1
    return [c for _, c in out]
