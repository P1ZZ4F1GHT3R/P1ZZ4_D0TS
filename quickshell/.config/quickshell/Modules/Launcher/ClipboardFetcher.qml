import QtQuick
import Quickshell.Io

Item {
    id: root

    property var entries: []

    function refresh() {
        fetcher.running = true;
    }

    Process {
        id: fetcher
        command: ["bash", "-c",
            "mkdir -p \"$HOME/.cache/clipthumbs\"; " +
            "cliphist list | head -n 50 | while IFS= read -r line; do " +
                "id=\"${line%%$'\\t'*}\"; " +
                "rest=\"${line#*$'\\t'}\"; " +
                "if [[ \"$rest\" == \"[[ binary data\"*\" ]]\" ]]; then " +
                    "words=($rest); ext=\"${words[-2]}\"; ext=\"$(printf '%s' \"$ext\" | tr -cd 'a-z0-9')\"; " +
                    "out=\"$HOME/.cache/clipthumbs/$id.$ext\"; " +
                    "if [ ! -s \"$out\" ]; then printf '%s\\n' \"$line\" | cliphist decode > \"$out\" 2>/dev/null; fi; " +
                    "if [ -s \"$out\" ]; then " +
                        "small=\"${out%.*}_s.$ext\"; " +
                        "if [ ! -s \"$small\" ] && command -v magick >/dev/null 2>&1; then magick \"$out\" -resize 96x96\\> \"$small\" 2>/dev/null; fi; " +
                        "if [ -s \"$small\" ]; then printf '%s\\t%s\\n' \"$line\" \"$small\"; else printf '%s\\t%s\\n' \"$line\" \"$out\"; fi; " +
                    "else printf '%s\\n' \"$line\"; fi; " +
                "else " +
                    "printf '%s\\n' \"$line\"; " +
                "fi; " +
            "done"]
        stdout: StdioCollector {
            onStreamFinished: {
                let lines = this.text.trim().split("\n");
                let parsedCb = [];
                for (let i = 0; i < lines.length; i++) {
                    let sep = lines[i].indexOf("\t");
                    if (sep !== -1) {
                        let preview = lines[i].substring(sep + 1);
                        let thumb = "";
                        let thumbSep = preview.indexOf("\t");
                        if (thumbSep !== -1) {
                            thumb = preview.substring(thumbSep + 1);
                            preview = preview.substring(0, thumbSep);
                        }

                        let ext = "";
                        let isImage = false;
                        if (thumb !== "") {
                            isImage = true;
                            ext = thumb.substring(thumb.lastIndexOf(".") + 1);
                        }

                        let rawEnd = thumb !== "" ? sep + 1 + thumbSep : lines[i].length;

                        parsedCb.push({
                            id: lines[i].substring(0, sep),
                            text: preview,
                            rawLine: lines[i].substring(0, rawEnd),
                            isImage: isImage,
                            ext: ext,
                            thumbnail: thumb
                        });
                    }
                }
                root.entries = parsedCb;
            }
        }
    }
}
