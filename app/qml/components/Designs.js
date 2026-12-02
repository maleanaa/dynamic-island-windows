.pragma library

// Einzige verfügbare Designidentität: Clay Studio.
var order = ["clay"]
var D = { "clay": {
        "key": "clay",
        "name": "Clay",
        "tagline": "Clay Studio: weiche, plastische Oberflächen und adaptive Akzente",
        "layout": "bottomnav",
        "compact": "dome",
        "tabs": "pill",
        "font": [
            "Nunito",
            "Manrope",
            "Noto Sans"
        ],
        "labelFont": [
            "Nunito",
            "Manrope",
            "Noto Sans"
        ],
        "numFont": [
            "Nunito",
            "Manrope",
            "Noto Sans"
        ],
        "dots": false,
        "upperLabels": false,
        "lowerLabels": false,
        "labelSpacing": 0,
        "clockWeight": 800,
        "numWeight": 800,
        "clockSize": 15,
        "fg": "#302B43",
        "fg2a": 0.74,
        "fg3a": 0.55,
        "accent": "#7357C8",
        "onAccent": "#FFFFFF",
        "ok": "#287A68",
        "warn": "#A96A2B",
        "danger": "#B94D68",
        "solid": "#E9E6F2",
        "gradTop": "#F8F5FC",
        "gradBottom": "#D8D0EA",
        "gloss": false,
        "rim": "transparent",
        "rimWidth": 0,
        "shadow": "soft",
        "shadowColor": "#A69ABF",
        "forceSolid": true,
        "contentFx": "shadow",
        "fxColor": "",
        "radius": -1,
        "radiusX": 36,
        "cardColor": "#F6F2FA",
        "cardHover": "#FFFFFF",
        "cardAlpha": 1,
        "cardHoverAlpha": 1,
        "cardRadius": 26,
        "cardBorder": 0,
        "cardClay": true,
        "cardTints": ["#F6F0FA", "#F2EAF5", "#E8EFF8", "#E7F2ED", "#F7EFE4", "#ECE8F8"],
        "navSquish": true,
        "line": "transparent",
        "cursor": false,
        "clockStyle": "text",
        "flash": false,
        "animGrad": false,
        "gradAlt1": "",
        "gradAlt2": "",
        "flicker": false,
        "tilt": 0,
        "shape": "round",
        "fx": "clay",
        "squish": true,
        "burst": false,
        "title1": "#7357C8",
        "title2": "#4E9BAA",
        "sunTop": "#F6C98B",
        "sunBottom": "#B78BEA",
        "flow": [],
        "split": false,
        "logo": "",
        "accent2": "",
        "logoMark": ""
    } }

function get(key) { return D[key] || D["clay"] }
function list() { return [D["clay"]] }

function lum(c) {
    var s = String(c)
    if (s.length === 9) s = "#" + s.substr(3)
    function ch(i) {
        var v = parseInt(s.substr(1 + i * 2, 2), 16) / 255
        return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
    }
    return 0.2126 * ch(0) + 0.7152 * ch(1) + 0.0722 * ch(2)
}

function mix(a, b, t) {
    function ch(c, i) { return parseInt(String(c).substr(1 + i * 2, 2), 16) }
    function hx(v) { var s = Math.round(v).toString(16); return s.length < 2 ? "0" + s : s }
    var A = String(a), B = String(b)
    if (A.length === 9) A = "#" + A.substr(3)
    if (B.length === 9) B = "#" + B.substr(3)
    return "#" + hx(ch(A, 0) + (ch(B, 0) - ch(A, 0)) * t)
        + hx(ch(A, 1) + (ch(B, 1) - ch(A, 1)) * t)
        + hx(ch(A, 2) + (ch(B, 2) - ch(A, 2)) * t)
}

function onColor(c) { return lum(c) > 0.20 ? "#302B43" : "#FFFFFF" }
function _hex(c) { var s = String(c); return s.length === 9 ? "#" + s.substr(3) : s }
function darken(c, maxL) {
    var x = _hex(c)
    for (var t = 0.1; t <= 1.0001 && lum(x) > maxL; t += 0.1) x = mix(_hex(c), "#000000", t)
    return x
}
function brighten(c, minL) {
    var x = _hex(c)
    for (var t = 0.1; t <= 1.0001 && lum(x) < minL; t += 0.1) x = mix(_hex(c), "#FFFFFF", t)
    return x
}

// Albumcover bleiben unverändert. Nur Island-Flächen, Karten und Akzente reagieren.
function withCover(d, pal) {
    if (!pal || pal.length === 0) return d
    var o = {}
    for (var k in d) o[k] = d[k]
    var P = []
    for (var i = 0; i < 5; i++) P.push(_hex(pal[i % pal.length]))
    o.solid = brighten(mix(P[0], "#FFFFFF", 0.50), 0.72)
    o.gradTop = brighten(mix(P[0], "#FFFFFF", 0.62), 0.82)
    o.gradBottom = brighten(mix(P[1], "#FFFFFF", 0.42), 0.66)
    o.shadowColor = mix(P[0], "#302B43", 0.16)
    o.accent = darken(P[1], 0.10)
    o.onAccent = onColor(o.accent)
    o.cardColor = brighten(mix(P[0], "#FFFFFF", 0.70), 0.78)
    o.cardHover = brighten(mix(P[1], "#FFFFFF", 0.78), 0.86)
    var tints = []
    for (var n = 0; n < 6; n++)
        tints.push(brighten(mix(P[(n * 2) % P.length], "#FFFFFF", 0.48 + (n % 3) * 0.08), 0.76 + (n % 3) * 0.04))
    o.cardTints = tints
    return o
}
