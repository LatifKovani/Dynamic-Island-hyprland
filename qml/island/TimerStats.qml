import QtQuick
import QtQuick.LocalStorage

// Persistent Pomodoro statistics (sessions per day) -> today / streak / total.
Item {
    id: root

    visible: false
    width: 0
    height: 0

    property int today: 0
    property int streak: 0
    property int total: 0
    property var database: null

    function pad(n) {
        return n < 10 ? "0" + n : String(n);
    }

    function dayKey(d) {
        return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate());
    }

    function db() {
        if (!database) {
            database = LocalStorage.openDatabaseSync("QuickshellPomodoro", "1.0", "Pomodoro stats", 100000);
            database.transaction(function (tx) {
                tx.executeSql("CREATE TABLE IF NOT EXISTS pomodoro_days (day TEXT PRIMARY KEY, count INTEGER NOT NULL DEFAULT 0)");
            });
        }
        return database;
    }

    function recordSession() {
        const key = dayKey(new Date());
        try {
            db().transaction(function (tx) {
                tx.executeSql("INSERT OR IGNORE INTO pomodoro_days (day, count) VALUES (?, 0)", [key]);
                tx.executeSql("UPDATE pomodoro_days SET count = count + 1 WHERE day = ?", [key]);
            });
        } catch (e) {
            console.log("[TimerStats] could not record session:", e);
        }
        refresh();
    }

    function refresh() {
        try {
            db().transaction(function (tx) {
                const rs = tx.executeSql("SELECT day, count FROM pomodoro_days");
                const map = {};
                let sum = 0;
                for (let i = 0; i < rs.rows.length; i++) {
                    const r = rs.rows.item(i);
                    map[r.day] = r.count;
                    sum += r.count;
                }
                const now = new Date();
                const todayKey = dayKey(now);
                let cursor = new Date(now.getFullYear(), now.getMonth(), now.getDate());
                if (!(map[todayKey] > 0))
                    cursor.setDate(cursor.getDate() - 1); // today may still be empty without breaking the streak
                let s = 0;
                while (map[dayKey(cursor)] > 0) {
                    s++;
                    cursor.setDate(cursor.getDate() - 1);
                }
                root.today = map[todayKey] || 0;
                root.total = sum;
                root.streak = s;
            });
        } catch (e) {
            console.log("[TimerStats] could not read stats:", e);
        }
    }

    Component.onCompleted: refresh()
}
