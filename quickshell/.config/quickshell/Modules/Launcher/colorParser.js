.pragma library

function parseColors(text) {
    let found = [];
    let seen = {};
    if (!text) return found;

    function add(r, g, b, a, source) {
        r = Math.max(0, Math.min(255, Math.round(r)));
        g = Math.max(0, Math.min(255, Math.round(g)));
        b = Math.max(0, Math.min(255, Math.round(b)));
        a = Math.max(0, Math.min(1, a));
        let key = r + "," + g + "," + b + "," + a;
        if (!seen[key]) {
            seen[key] = true;
            found.push({ r: r, g: g, b: b, a: a, source: source });
        }
    }

    let hexRe = /#([0-9a-fA-F]{8}|[0-9a-fA-F]{6}|[0-9a-fA-F]{4}|[0-9a-fA-F]{3})\b/g;
    let hexMatch;
    while ((hexMatch = hexRe.exec(text)) !== null) {
        let h = hexMatch[1];
        if (h.length === 3 || h.length === 4) {
            let r = parseInt(h[0] + h[0], 16);
            let g = parseInt(h[1] + h[1], 16);
            let b = parseInt(h[2] + h[2], 16);
            let a = h.length === 4 ? parseInt(h[3] + h[3], 16) / 255 : 1;
            add(r, g, b, a, hexMatch[0]);
        } else {
            let r2 = parseInt(h.substring(0, 2), 16);
            let g2 = parseInt(h.substring(2, 4), 16);
            let b2 = parseInt(h.substring(4, 6), 16);
            let a2 = h.length === 8 ? parseInt(h.substring(6, 8), 16) / 255 : 1;
            add(r2, g2, b2, a2, hexMatch[0]);
        }
    }

    let rgbRe = /rgba?\(\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*(?:,\s*(\d*\.?\d+)\s*)?\)/g;
    let rgbMatch;
    while ((rgbMatch = rgbRe.exec(text)) !== null) {
        let a = rgbMatch[4] !== undefined ? parseFloat(rgbMatch[4]) : 1;
        add(parseInt(rgbMatch[1]), parseInt(rgbMatch[2]), parseInt(rgbMatch[3]), a, rgbMatch[0]);
    }

    let hslRe = /hsla?\(\s*(\d{1,3})\s*,\s*(\d{1,3})%\s*,\s*(\d{1,3})%\s*(?:,\s*(\d*\.?\d+)\s*)?\)/g;
    let hslMatch;
    while ((hslMatch = hslRe.exec(text)) !== null) {
        let rgb = hslToRgb(
            parseInt(hslMatch[1]),
            parseInt(hslMatch[2]),
            parseInt(hslMatch[3])
        );
        let a = hslMatch[4] !== undefined ? parseFloat(hslMatch[4]) : 1;
        add(rgb[0], rgb[1], rgb[2], a, hslMatch[0]);
    }

    return found;
}

function hslToRgb(h, s, l) {
    h = ((h % 360) + 360) % 360;
    s = Math.max(0, Math.min(100, s)) / 100;
    l = Math.max(0, Math.min(100, l)) / 100;

    let c = (1 - Math.abs(2 * l - 1)) * s;
    let x = c * (1 - Math.abs((h / 60) % 2 - 1));
    let m = l - c / 2;
    let r = 0, g = 0, b = 0;

    if (h < 60) { r = c; g = x; }
    else if (h < 120) { r = x; g = c; }
    else if (h < 180) { g = c; b = x; }
    else if (h < 240) { g = x; b = c; }
    else if (h < 300) { r = x; b = c; }
    else { r = c; b = x; }

    return [(r + m) * 255, (g + m) * 255, (b + m) * 255];
}
