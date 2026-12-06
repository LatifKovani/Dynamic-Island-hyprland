import QtQuick
import Quickshell
import Quickshell.Wayland

// Session lock for Tide-island. Replaces hyprlock.
//   lock()  -> locks every screen, starts fingerprint listening
// On success the surfaces play their unlock animation first, then the lock is released.
Scope {
    id: root

    readonly property bool locked: lock.locked
    // must be a little longer than the unlock animation in LockSurface (about 1060 ms)
    readonly property int unlockDelay: 1150

    function lock() {
        if (lock.locked)
            return;
        ctx.arm();
        lock.locked = true;
    }

    LockContext {
        id: ctx
        onSucceeded: unlockTimer.restart()
    }

    Timer {
        id: unlockTimer
        interval: root.unlockDelay
        repeat: false
        onTriggered: {
            lock.locked = false;
            ctx.disarm();
        }
    }

    WlSessionLock {
        id: lock

        WlSessionLockSurface {
            id: surface
            color: "black"

            LockSurface {
                anchors.fill: parent
                context: ctx
                screenName: surface.screen ? surface.screen.name : ""
            }
        }
    }
}
