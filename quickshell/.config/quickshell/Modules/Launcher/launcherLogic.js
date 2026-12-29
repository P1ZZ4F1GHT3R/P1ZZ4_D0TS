.pragma library

function evaluateMath(expr) {
    let clean = expr.trim().replace(/,/g, '.');
    if (!/^[0-9+\-*/%^().\s]+$/.test(clean)) return null;
    if (!/[+\-*/%^]/.test(clean)) return null;

    try {
        let jsExpr = clean.replace(/\^/g, '**');
        let res = Function('"use strict"; return (' + jsExpr + ')')();
        if (typeof res === 'number' && !isNaN(res) && isFinite(res)) {
            return Math.round(res * 100000000) / 100000000;
        }
    } catch (e) {
        return null;
    }
    return null;
}

function virtualModes() {
    return [
        { name: "Settings Search", command: "settings", trigger: "settings", icon: "preferences-system", type: "mode" },
        { name: "Screen Time", command: "screentime", trigger: "screentime", icon: "preferences-system-time", type: "mode" },
        { name: "Clipboard History", command: "clipboard", trigger: "clipboard", icon: "edit-paste", type: "mode" },
        { name: "File Search", command: "files", trigger: "files", icon: "system-file-manager", type: "mode" },
        { name: "Emoji Picker", command: "emoji", trigger: "emoji", icon: "face-smile", type: "mode" },
        { name: "NerdFont Icons", command: "nerdfont", trigger: "nerdfont", icon: "utilities-terminal", type: "mode" },
        { name: "Wallpaper Picker", command: "wallpaper", trigger: "wallpaper", icon: "preferences-desktop-wallpaper", type: "mode" }
    ];
}

function slashCommandItems(slashQuery) {
    let modes = virtualModes();
    let items = [];
    for (let j = 0; j < modes.length; j++) {
        let vName = modes[j].name.toLowerCase();
        let vTrig = modes[j].trigger.toLowerCase();
        if (slashQuery === "" || vName.includes(slashQuery) || vTrig.includes(slashQuery)) {
            let score = (vTrig === slashQuery) ? 110 : (vTrig.startsWith(slashQuery) ? 60 : 30);
            items.push({
                title: modes[j].name,
                data: modes[j].command,
                extra: "",
                icon: modes[j].icon,
                glyph: "",
                badge: "",
                type: modes[j].type,
                score: slashQuery === "" ? (modes.length - j) : score
            });
        }
    }
    return items;
}

function collectMatchingSettings(cats, lowerQuery, includeAllWhenEmpty) {
    let matches = [];

    for (let c = 0; c < cats.length; c++) {
        const cat = cats[c];
        const catName = (cat.name || "").toLowerCase();
        const catSub = (cat.subtitle || "").toLowerCase();

        let catScore = 0;
        if (includeAllWhenEmpty && lowerQuery.length === 0) {
            catScore = 500 - c;
        } else if (lowerQuery.length > 0) {
            if (catName === lowerQuery) catScore = 920;
            else if (catName.startsWith(lowerQuery)) catScore = 760;
            else if (catName.includes(lowerQuery) || catSub.includes(lowerQuery)) catScore = 520;
        }

        if (catScore > 0) {
            matches.push({
                title: cat.name + "  ·  " + cat.subtitle,
                data: String(c),
                extra: "",
                icon: "",
                glyph: cat.icon || "󰒓",
                badge: "Category",
                type: "setting",
                score: catScore
            });
        }

        const items = cat.settings || [];
        for (let s = 0; s < items.length; s++) {
            const item = items[s];
            if (!item.label) continue;

            const lowerLabel = item.label.toLowerCase();
            const lowerDesc = (item.description || "").toLowerCase();
            let score = 0;

            if (includeAllWhenEmpty && lowerQuery.length === 0) {
                score = 300 - (c * 20) - s;
            } else if (lowerQuery.length > 0) {
                if (lowerLabel === lowerQuery) score = 950;
                else if (lowerLabel.startsWith(lowerQuery)) score = 780;
                else if (lowerLabel.includes(" " + lowerQuery)) score = 680;
                else if (lowerLabel.includes(lowerQuery)) score = 580;
                else if (lowerDesc.includes(lowerQuery)) score = 420;
                else if (catName.includes(lowerQuery)) score = 340;
            }

            if (score > 0) {
                matches.push({
                    title: item.label,
                    data: String(c),
                    extra: item.key || item.type || "",
                    icon: "",
                    glyph: cat.icon || "󰒓",
                    badge: cat.name,
                    type: "setting",
                    score: score
                });
            }
        }
    }
    return matches;
}

function appItems(apps, lowerQuery, usageCache) {
    let scoredItems = [];

    for (let i = 0; i < apps.length; i++) {
        let entry = apps[i];
        if (!entry || entry.noDisplay) continue;

        let lowerName = (entry.name || "").toLowerCase();
        let lowerGeneric = (entry.genericName || "").toLowerCase();
        let score = 0;

        if (lowerName === lowerQuery) score = 1000;
        else if (lowerName.startsWith(lowerQuery)) score = 800;
        else if (lowerName.includes(" " + lowerQuery)) score = 700;
        else if (lowerName.includes(lowerQuery)) score = 600;
        else if (lowerGeneric === lowerQuery) score = 550;
        else if (lowerGeneric.startsWith(lowerQuery)) score = 450;
        else if (lowerGeneric.includes(" " + lowerQuery)) score = 400;
        else if (lowerGeneric.includes(lowerQuery)) score = 350;
        else {
            let queryIdx = 0;
            let fuzzyScore = 0;
            for (let c = 0; c < lowerName.length; c++) {
                if (lowerName[c] === lowerQuery[queryIdx]) {
                    fuzzyScore += 10;
                    queryIdx++;
                    if (queryIdx === lowerQuery.length) break;
                }
            }
            if (queryIdx === lowerQuery.length) {
                score = 200 + fuzzyScore;
            }
        }

        if (score > 0) {
            let usageCount = usageCache[entry.id] || 0;
            score += Math.min(usageCount * 15, 200);

            scoredItems.push({
                title: entry.name || "",
                data: entry.id,
                extra: entry.id,
                icon: entry.icon || "dialog-question",
                glyph: "",
                badge: "",
                type: "app",
                score: score
            });
        }
    }
    return scoredItems;
}

function clipboardItems(allClipboard, query, lowerQuery) {
    let scoredItems = [];

    for (let i = 0; i < allClipboard.length; i++) {
        let entry = allClipboard[i];
        let text = entry.isImage ? ("image " + entry.ext) : entry.text;
        let lowerText = text.toLowerCase();

        if (query.length === 0 || lowerText.includes(lowerQuery)) {
            let score = query.length === 0 ? (allClipboard.length - i) : 0;
            if (query.length > 0) {
                if (lowerText === lowerQuery) score = 100;
                else if (lowerText.startsWith(lowerQuery)) score = 50;
                else if (lowerText.includes(" " + lowerQuery)) score = 25;
                else score = 10;
                score += (allClipboard.length - i) * 0.01;
            }

            scoredItems.push({
                title: entry.isImage ? ("[[ Image (" + entry.ext + ") ]]") : text.replace(/\n/g, " "),
                data: entry.rawLine,
                extra: entry.ext,
                icon: entry.thumbnail || "edit-paste",
                glyph: "",
                badge: "",
                type: "clipboard",
                score: score
            });
        }
    }
    return scoredItems;
}

function emojiItems(allEmojis, query, lowerQuery) {
    let scoredItems = [];

    for (let i = 0; i < allEmojis.length; i++) {
        let e = allEmojis[i];
        let desc = e.desc.toLowerCase();
        let aliases = e.aliases.toLowerCase();
        let fullSearchStr = desc + " " + aliases;

        if (query.length === 0 || fullSearchStr.includes(lowerQuery)) {
            let score = 0;
            if (query.length > 0) {
                if (desc === lowerQuery || aliases === lowerQuery) {
                    score = 100;
                } else if (desc.startsWith(lowerQuery) || aliases.startsWith(lowerQuery)) {
                    score = 50;
                } else if (desc.includes(" " + lowerQuery) || desc.includes("_" + lowerQuery) || aliases.includes(" " + lowerQuery) || aliases.includes("_" + lowerQuery)) {
                    score = 25;
                } else {
                    score = 10;
                }
            }

            scoredItems.push({
                title: e.desc,
                data: e.char,
                extra: "",
                icon: "",
                glyph: "",
                badge: "",
                type: "emoji",
                score: score
            });
        }
    }
    return scoredItems;
}

function nerdIconItems(allNerdIcons, query, lowerQuery) {
    let scoredItems = [];

    for (let i = 0; i < allNerdIcons.length; i++) {
        let icon = allNerdIcons[i];
        let name = icon.name.toLowerCase();

        if (query.length === 0 || name.includes(lowerQuery)) {
            let score = 0;
            if (query.length > 0) {
                if (name === lowerQuery) {
                    score = 100;
                } else if (name.startsWith(lowerQuery)) {
                    score = 50;
                } else if (name.includes(" " + lowerQuery) || name.includes("-" + lowerQuery) || name.includes("_" + lowerQuery)) {
                    score = 25;
                } else {
                    score = 10;
                }
            }

            scoredItems.push({
                title: icon.name,
                data: icon.char,
                extra: "",
                icon: "",
                glyph: "",
                badge: "",
                type: "nerdfont",
                score: score
            });
        }
    }
    return scoredItems;
}
