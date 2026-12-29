import QtQuick
import Quickshell.Io

Item {
    id: root

    property var results: []
    property string query: ""

    signal resultsReady()

    function search(q) {
        root.query = q;
        timer.restart();
    }

    Timer {
        id: timer
        interval: 150
        onTriggered: {
            if (root.query.trim().length > 0) {
                let safeQuery = root.query.trim().replace(/'/g, "");
                process.command = ["bash", "-c", "fd -i -t f '" + safeQuery + "' $HOME -E '.git' -E '.cache' | head -n 20"];
                process.running = true;
            } else {
                root.results = [];
                root.resultsReady();
            }
        }
    }

    Process {
        id: process
        stdout: StdioCollector {
            onStreamFinished: {
                let lines = this.text.trim().split("\n");
                let paths = [];
                for (let i = 0; i < lines.length; i++) {
                    if (lines[i].length > 0) {
                        paths.push(lines[i]);
                    }
                }
                root.results = paths;
                root.resultsReady();
            }
        }
    }
}
