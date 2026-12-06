import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam

// Shared state and authentication for all lock surfaces:
// one PAM stack for the password, one for the fingerprint reader.
Scope {
    id: root

    property string password: ""
    property string pendingSecret: ""
    property string errorText: ""
    property bool armed: false
    property bool unlocking: false
    property bool fingerprintAvailable: true
    readonly property bool verifying: passwordPam.active
    readonly property int maxLength: 128

    // wallpaper (the lock surface covers the desktop, so it has to draw it itself)
    property string awwwText: ""
    property string savedWallpaper: ""

    signal succeeded(string source)
    signal failed(string source)

    readonly property string pamDirectory: {
        const candidate = Qt.resolvedUrl("../../pam").toString();
        return candidate.startsWith("file://") ? decodeURIComponent(candidate.substring(7)) : "/usr/share/tide-island/pam";
    }

    // ---- typing ----
    function append(text) {
        if (unlocking || verifying || password.length >= maxLength)
            return;
        password += text;
    }
    function backspace() {
        if (unlocking || verifying)
            return;
        password = password.slice(0, -1);
    }
    function clear() {
        if (unlocking || verifying)
            return;
        password = "";
    }
    function submit() {
        if (unlocking || verifying || password.length === 0)
            return;
        pendingSecret = password;
        passwordPam.start();
    }

    // ---- lifecycle ----
    function arm() {
        unlocking = false;
        password = "";
        pendingSecret = "";
        errorText = "";
        fingerprintAvailable = true;
        armed = true;
        if (!awwwProc.running)
            awwwProc.running = true;
        startFingerprint();
    }
    function disarm() {
        armed = false;
        unlocking = false;
        retryTimer.stop();
        if (passwordPam.active)
            passwordPam.abort();
        if (fingerprintPam.active)
            fingerprintPam.abort();
        password = "";
        pendingSecret = "";
    }
    function finish(source) {
        if (unlocking)
            return;
        unlocking = true;
        retryTimer.stop();
        if (passwordPam.active)
            passwordPam.abort();
        if (fingerprintPam.active)
            fingerprintPam.abort();
        succeeded(source);
    }
    function startFingerprint() {
        if (!armed || unlocking || !fingerprintAvailable || fingerprintPam.active)
            return;
        fingerprintPam.start();
    }

    // ---- wallpaper lookup ----
    function wallpaperFor(name) {
        const lines = String(root.awwwText || "").split("\n");
        let first = "";
        for (let i = 0; i < lines.length; i++) {
            const m = lines[i].match(/^\s*:?\s*([^:]+):\s.*currently displaying:\s*image:\s*(.+?)\s*$/);
            if (!m)
                continue;
            if (name !== "" && m[1].trim() === name)
                return m[2];
            if (first === "")
                first = m[2];
        }
        return first !== "" ? first : root.savedWallpaper;
    }

    Process {
        id: awwwProc
        command: ["awww", "query"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: root.awwwText = text
        }
    }

    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/tide-island/wallpaper-path"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.savedWallpaper = text().trim()
    }

    Component.onCompleted: awwwProc.running = true

    // ---- PAM ----
    PamContext {
        id: passwordPam
        config: "tide-password.conf"
        configDirectory: root.pamDirectory

        onPamMessage: {
            if (this.responseRequired) {
                this.respond(root.pendingSecret);
                root.pendingSecret = "";
            }
        }

        onCompleted: result => {
            if (root.unlocking || !root.armed)
                return;
            if (result === PamResult.Success) {
                root.finish("password");
                return;
            }
            root.errorText = result === PamResult.MaxTries ? "Too many attempts" : "Incorrect password";
            root.password = "";
            root.failed("password");
        }

        onError: {
            if (root.unlocking || !root.armed)
                return;
            root.errorText = "Authentication error";
            root.password = "";
            root.failed("password");
        }
    }

    PamContext {
        id: fingerprintPam
        config: "tide-fingerprint.conf"
        configDirectory: root.pamDirectory

        onCompleted: result => {
            if (root.unlocking || !root.armed)
                return;
            if (result === PamResult.Success) {
                root.finish("fingerprint");
                return;
            }
            if (result === PamResult.Error) {
                // no reader / fprintd not running: stop trying until the next lock
                root.fingerprintAvailable = false;
                return;
            }
            root.errorText = "Fingerprint not recognized";
            root.failed("fingerprint");
            retryTimer.restart();
        }

        onError: root.fingerprintAvailable = false
    }

    Timer {
        id: retryTimer
        interval: 1500
        repeat: false
        onTriggered: root.startFingerprint()
    }
}
