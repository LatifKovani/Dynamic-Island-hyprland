pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Lists the available themes and applies one by running scripts/tide-theme.
Singleton {
    id: root

    property var themes: []
    property bool loaded: false

    readonly property string scriptPath: {
        const candidate = Qt.resolvedUrl("../../scripts/tide-theme").toString();
        return candidate.startsWith("file://") ? decodeURIComponent(candidate.substring(7)) : "/usr/share/tide-island/scripts/tide-theme";
    }

    function refresh() {
        if (!listProcess.running)
            listProcess.running = true;
    }

    function apply(themeId) {
        applyProcess.command = ["python3", root.scriptPath, "apply", themeId];
        applyProcess.running = true;
    }

    // step = +1 / -1
    function cycle(step) {
        applyProcess.command = ["python3", root.scriptPath, step > 0 ? "next" : "prev"];
        applyProcess.running = true;
    }

    Process {
        id: listProcess
        command: ["python3", root.scriptPath, "list", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.themes = JSON.parse(text);
                } catch (e) {
                    root.themes = [];
                }
                root.loaded = true;
            }
        }
    }

    Process {
        id: applyProcess
        onExited: running = false
    }

    Component.onCompleted: refresh()
}
