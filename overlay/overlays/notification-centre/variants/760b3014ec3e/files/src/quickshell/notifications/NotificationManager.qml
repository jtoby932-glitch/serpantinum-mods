pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "../"

Item {
    id: root

    property var liveNotifs: ({})
    property int popupCounter: 0
    property bool isStartup: true
    property bool sysPanelOpen: false
    property real lastNotifTime: 0
    property bool _isBatchUpdating: false

    ListModel { id: historyModel }
    ListModel { id: archiveModel }   // notification-centre: restored after a restart (no live object)
    ListModel { id: popupsModel }
    ListModel { id: groupedHistoryModel }

    property alias globalNotificationHistory: historyModel
    property alias activePopupsModel: popupsModel
    property alias groupedHistory: groupedHistoryModel

    property var _resolveCache: ({})
    property var manualAliasTable: ({
        "telegram": "org.telegram.desktop",
        "discord": "discord",
        "slack": "slack",
        "spotify": "spotify"
    })

    readonly property var notificationTypes: [
        { id: "weather", file: "Weather.qml", minTimeoutMs: 0, appNames: ["weather"], imagePattern: /weather-kind-/ },
        { id: "battery", file: "Battery.qml", minTimeoutMs: 10000, appNames: [], imagePattern: /battery-kind-/ },
        { id: "screenshot", file: "Screenshot.qml", minTimeoutMs: 0, appNames: ["screenshot", "screen recorder"], imagePattern: null },
        { id: "update", file: "Update.qml", minTimeoutMs: 0, appNames: ["update", "updater", "serpantinum updater"], imagePattern: null },
        { id: "bluetooth", file: "Bluetooth.qml", minTimeoutMs: 0, appNames: ["bluetooth"], imagePattern: null }
    ]

    function resolveType(notif, basePrefix) {
        let prefix = (basePrefix !== undefined && basePrefix !== null) ? String(basePrefix) : "types/";
        let app = notif ? String(notif.appName || notif.displayName || "").toLowerCase().trim() : "";
        let img = notif ? String(notif.image || notif.imagePath || "") : "";
        for (let i = 0; i < root.notificationTypes.length; i++) {
            let desc = root.notificationTypes[i];
            let appMatch = desc.appNames.indexOf(app) !== -1;
            let imgMatch = desc.imagePattern ? desc.imagePattern.test(img) : false;
            if (appMatch || imgMatch) {
                return {
                    id: desc.id,
                    componentUrl: prefix + desc.file,
                    minTimeoutMs: desc.minTimeoutMs
                };
            }
        }
        return {
            id: "default",
            componentUrl: prefix + "Default.qml",
            minTimeoutMs: 0
        };
    }

    signal popupAdded(int uid, var notif)

    onSysPanelOpenChanged: {
        if (sysPanelOpen) {
            popupsModel.clear();
            _resolveCache = {};
        }
    }

    // ---- notification-centre: history kept across restarts + timed Do Not Disturb ----------------------
    // History is saved (newest 60, last 3 days, no live objects) to ~/.cache/serp-settings/notif-history.json
    // and restored at startup as plain entries (no action buttons). Off with look.notif_history=false in
    // ~/.config/serp-settings/hypr.ini, which also deletes the saved copy.
    property bool keepHistory: true
    property bool _historyRestored: false
    readonly property string _historyPath: Quickshell.env("HOME") + "/.cache/serp-settings/notif-history.json"

    FileView {
        path: Quickshell.env("HOME") + "/.config/serp-settings/hypr.ini"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            let on = !/^look\.notif_history=false$/m.test(text());
            if (root.keepHistory && !on) historyFile.setText("[]");
            root.keepHistory = on;
            if (on) historySave.restart();
        }
    }

    FileView {
        id: historyFile
        path: root._historyPath
        atomicWrites: true
        printErrors: false
        onLoaded: root._restoreHistory(text())
        onLoadFailed: root._historyRestored = true
    }

    function _restoreHistory(txt) {
        if (root._historyRestored) return;
        root._historyRestored = true;
        if (!root.keepHistory) return;
        let saved = [];
        try { saved = JSON.parse(txt) || []; } catch (e) { return; }
        let cutoff = Date.now() - 3 * 86400000;
        let have = {};
        for (let i = 0; i < historyModel.count; i++) {
            let h = historyModel.get(i);
            have[h.appName + "|" + h.summary + "|" + h.body] = true;
        }
        root._isBatchUpdating = true;
        for (let i = 0; i < saved.length; i++) {
            let s = saved[i];
            if (!s || !(s.timestamp > cutoff) || have[s.appName + "|" + s.summary + "|" + s.body]) continue;
            root.popupCounter++;
            // separate model: these have no live notification object, and mixing entries with and without
            // one in the same ListModel crashes Qt when a new notification is inserted
            archiveModel.append({
                "appName": String(s.appName || "System"), "summary": String(s.summary || ""), "body": String(s.body || ""),
                "iconPath": String(s.iconPath || ""), "image": String(s.image || ""), "imagePath": String(s.image || ""),
                "actionsJson": "[]", "hasActions": false, "uid": root.popupCounter,
                "timestamp": Number(s.timestamp), "urgency": s.urgency === 2 ? 1 : Number(s.urgency || 1), "read": true
            });
        }
        root._isBatchUpdating = false;
        root.rebuildGroups();
    }

    function _saveHistory() {
        if (!root._historyRestored || !root.keepHistory) return;
        let out = [], cutoff = Date.now() - 3 * 86400000;
        let all = [];
        for (let i = 0; i < historyModel.count; i++) all.push(historyModel.get(i));
        for (let i = 0; i < archiveModel.count; i++) all.push(archiveModel.get(i));
        for (let i = 0; i < all.length && out.length < 60; i++) {
            let h = all[i];
            if (!h || !(h.timestamp > cutoff)) continue;
            let img = String(h.image || "");
            if (img.indexOf("image://") === 0) img = "";   // in-memory images don't survive a restart
            out.push({ appName: h.appName, summary: h.summary, body: h.body, iconPath: h.iconPath, image: img,
                       timestamp: h.timestamp, urgency: h.urgency });
        }
        historyFile.setText(JSON.stringify(out));
    }

    Timer { id: historySave; interval: 1500; onTriggered: root._saveHistory() }
    Connections {
        target: historyModel
        function onCountChanged() { historySave.restart(); }
    }
    Connections {
        target: archiveModel
        function onCountChanged() {
            historySave.restart();
            if (!root._isBatchUpdating) root.rebuildGroups();
        }
    }

    // Do Not Disturb with an end time: notifications.dndUntil (ms since epoch, 0 = no end)
    function setDnd(on, minutes) {
        let n = Config.getSetting("notifications", { "dnd": false });
        if (typeof n !== "object" || n === null) n = {};
        n.dnd = !!on;
        n.dndUntil = (on && minutes > 0) ? Date.now() + minutes * 60000 : 0;
        Config.setSetting("notifications", n);
    }
    Timer {
        interval: 20000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            let n = Config.getSetting("notifications", { "dnd": false });
            if (n && n.dnd && n.dndUntil > 0 && Date.now() >= n.dndUntil) root.setDnd(false, 0);
        }
    }

    Timer {
        id: startupGraceTimer
        interval: 500
        running: true
        onTriggered: root.isStartup = false
    }

    function resolveApp(n) {
        if (!n) return { groupKey: "system", displayName: "System", icon: "", desktopEntry: null };

        let rawAppName = n.appName || "";
        let appName = rawAppName.toLowerCase().trim();
        appName = appName.replace(/\s*(canary|beta|nightly|-git|git|dev|development)\s*$/g, "");

        let desktopEntry = (n.desktopEntry || "").trim();
        let key = (desktopEntry + "|" + appName);
        if (_resolveCache[key] !== undefined) return _resolveCache[key];

        let entry = null;
        if (desktopEntry) {
            entry = DesktopEntries.byId(desktopEntry);
        }
        if (!entry && appName) {
            let alias = manualAliasTable[appName];
            if (alias) {
                entry = DesktopEntries.byId(alias);
            } else {
                entry = DesktopEntries.heuristicLookup(rawAppName);
            }
        }

        let resolved = {
            groupKey: entry ? entry.id : (appName || "system"),
            displayName: entry ? entry.name : (rawAppName || "System"),
            icon: n.appIcon || (entry ? entry.icon : ""),
            desktopEntry: entry
        };
        _resolveCache[key] = resolved;
        return resolved;
    }

    function markGroupRead(groupKey) {
        let changed = false;
        for (let i = 0; i < historyModel.count; i++) {
            let nData = historyModel.get(i);
            if (!nData) continue;
            let resolved = resolveApp(nData);
            let gKey = resolved.groupKey;
            if (nData.urgency === 2) {
                gKey += "_crit_" + nData.uid;
            }
            if (gKey === groupKey && !nData.read) {
                historyModel.setProperty(i, "read", true);
                changed = true;
            }
        }
        if (changed) rebuildGroups();
    }

    function markAsRead(uid) {
        let changed = false;
        for (let i = 0; i < historyModel.count; i++) {
            let nData = historyModel.get(i);
            if (nData && nData.uid === uid && !nData.read) {
                historyModel.setProperty(i, "read", true);
                changed = true;
                break;
            }
        }
        if (changed) rebuildGroups();
    }

    function rebuildGroups() {
        let groupedMap = {};
        let newOrder = [];

        let _all = [];
        for (let i = 0; i < historyModel.count; i++) _all.push(historyModel.get(i));
        for (let i = 0; i < archiveModel.count; i++) _all.push(archiveModel.get(i));   // notification-centre
        for (let i = 0; i < _all.length; i++) {
            let nData = _all[i];
            if (!nData) continue;
            let n = root.liveNotifs[nData.uid] || nData.notif;
            let resolved = resolveApp(n || nData);
            let gKey = resolved.groupKey;

            if (nData.urgency === 2) {
                gKey += "_crit_" + nData.uid;
            }

            if (!groupedMap[gKey]) {
                groupedMap[gKey] = {
                    groupKey: gKey,
                    displayName: resolved.displayName,
                    icon: resolved.icon,
                    members: [],
                    count: 0,
                    unreadCount: 0,
                    latestSummary: nData.summary,
                    latestBody: nData.body,
                    latestTimestamp: (n && n.timestamp) ? n.timestamp : (nData.timestamp || Date.now())
                };
                newOrder.push(gKey);
            }

            let ts = (n && n.timestamp) ? n.timestamp : (nData.timestamp || Date.now());
            if (ts >= groupedMap[gKey].latestTimestamp) {
                groupedMap[gKey].latestTimestamp = ts;
                groupedMap[gKey].latestSummary = nData.summary;
                groupedMap[gKey].latestBody = nData.body;
            }

            groupedMap[gKey].members.push({
                "appName": nData.appName,
                "summary": nData.summary,
                "body": nData.body,
                "iconPath": nData.iconPath,
                "image": nData.image,
                "imagePath": nData.imagePath,
                "actionsJson": nData.actionsJson,
                "hasActions": nData.hasActions,
                "uid": nData.uid,
                "notif": nData.notif,
                "timestamp": ts,
                "urgency": nData.urgency,
                "read": nData.read
            });
            groupedMap[gKey].count = groupedMap[gKey].members.length;
            if (!nData.read) {
                groupedMap[gKey].unreadCount++;
            }
        }

        for (let i = groupedHistoryModel.count - 1; i >= 0; i--) {
            let item = groupedHistoryModel.get(i);
            if (!item || !groupedMap[item.groupKey]) {
                groupedHistoryModel.remove(i, 1);
            }
        }

        for (let i = 0; i < newOrder.length; i++) {
            let gKey = newOrder[i];
            let gData = groupedMap[gKey];
            let itemsJsonStr = JSON.stringify(gData.members);

            let existingIndex = -1;
            for (let j = 0; j < groupedHistoryModel.count; j++) {
                let item = groupedHistoryModel.get(j);
                if (item && item.groupKey === gKey) {
                    existingIndex = j;
                    break;
                }
            }

            let modelEntry = {
                "groupKey": gKey,
                "displayName": gData.displayName,
                "icon": gData.icon,
                "count": gData.count,
                "unreadCount": gData.unreadCount,
                "latestSummary": gData.latestSummary,
                "latestBody": gData.latestBody,
                "latestTimestamp": gData.latestTimestamp,
                "itemsJson": itemsJsonStr
            };

            if (existingIndex === -1) {
                groupedHistoryModel.insert(i, modelEntry);
            } else {
                if (existingIndex !== i && existingIndex < groupedHistoryModel.count && i < groupedHistoryModel.count) {
                    groupedHistoryModel.move(existingIndex, i, 1);
                }
                let item = groupedHistoryModel.get(i);
                if (item) {
                    if (item.displayName !== modelEntry.displayName) item.displayName = modelEntry.displayName;
                    if (item.icon !== modelEntry.icon) item.icon = modelEntry.icon;
                    if (item.count !== modelEntry.count) item.count = modelEntry.count;
                    if (item.unreadCount !== modelEntry.unreadCount) item.unreadCount = modelEntry.unreadCount;
                    if (item.latestSummary !== modelEntry.latestSummary) item.latestSummary = modelEntry.latestSummary;
                    if (item.latestBody !== modelEntry.latestBody) item.latestBody = modelEntry.latestBody;
                    if (item.latestTimestamp !== modelEntry.latestTimestamp) item.latestTimestamp = modelEntry.latestTimestamp;
                    if (item.itemsJson !== modelEntry.itemsJson) item.itemsJson = modelEntry.itemsJson;
                }
            }
        }
    }

    Connections {
        target: historyModel
        function onCountChanged() {
            if (!root._isBatchUpdating) {
                root.rebuildGroups();
            }
        }
    }

    function clearNotifications(): void {
        root._isBatchUpdating = true;
        for (let key in root.liveNotifs) {
            let n = root.liveNotifs[key];
            if (n) {
                if (typeof n.dismiss === "function") {
                    n.dismiss();
                } else if (typeof n.close === "function") {
                    n.close();
                }
            }
        }
        root.liveNotifs = {};
        historyModel.clear();
        archiveModel.clear();
        popupsModel.clear();
        groupedHistoryModel.clear();
        root._isBatchUpdating = false;
    }

    function dismissNotification(uid) {
        for (let i = 0; i < archiveModel.count; i++) {   // notification-centre: restored entries
            if (archiveModel.get(i).uid === uid) { archiveModel.remove(i, 1); return; }
        }
        if (!historyModel || historyModel.count === 0) return;
        let n = root.liveNotifs[uid];
        delete root.liveNotifs[uid];

        if (n) {
            if (typeof n.dismiss === "function") n.dismiss();
            else if (typeof n.close === "function") n.close();
        }

        for (let i = 0; i < historyModel.count; i++) {
            let nData = historyModel.get(i);
            if (nData && nData.uid === uid) {
                historyModel.remove(i, 1);
                break;
            }
        }
    }

    function dismissGroup(groupKey) {
        root._isBatchUpdating = true;
        for (let i = archiveModel.count - 1; i >= 0; i--) {   // notification-centre: restored entries
            let a = archiveModel.get(i);
            if (a && root.resolveApp(a).groupKey === groupKey) archiveModel.remove(i, 1);
        }
        root._isBatchUpdating = false;
        if (!historyModel || historyModel.count === 0) { rebuildGroups(); return; }
        root._isBatchUpdating = true;
        for (let i = historyModel.count - 1; i >= 0; i--) {
            let nData = historyModel.get(i);
            if (!nData) continue;
            let n = root.liveNotifs[nData.uid] || nData.notif;
            let resolved = resolveApp(n || nData);
            let gKey = resolved.groupKey;
            
            if (nData.urgency === 2) {
                gKey += "_crit_" + nData.uid;
            }

            if (gKey === groupKey) {
                delete root.liveNotifs[nData.uid];
                if (n) {
                    if (typeof n.dismiss === "function") n.dismiss();
                    else if (typeof n.close === "function") n.close();
                }
                if (i < historyModel.count) {
                    historyModel.remove(i, 1);
                }
            }
        }
        root._isBatchUpdating = false;
        rebuildGroups();
    }

    function removePopup(uid) {
        if (!popupsModel || popupsModel.count === 0) return;
        for (let i = popupsModel.count - 1; i >= 0; i--) {
            let p = popupsModel.get(i);
            if (!p) continue;
            let matches = (p.uid === uid || p.latestUid === uid);
            if (!matches && p.uidsJson) {
                try {
                    let uList = JSON.parse(p.uidsJson);
                    if (Array.isArray(uList) && uList.indexOf(uid) !== -1) {
                        matches = true;
                    }
                } catch (e) {}
            }
            if (matches) {
                if (i < popupsModel.count) {
                    popupsModel.remove(i, 1);
                }
                break;
            }
        }
    }

    NotificationServer {
        id: globalNotificationServer
        bodySupported: true
        actionsSupported: true
        imageSupported: true

        onNotification: (n) => {
            let now = Date.now();
            if (n.urgency !== 2 && now - root.lastNotifTime < 100) {
                return;
            }
            root.lastNotifTime = now;

            n.tracked = true;

            let extractedActions = [];
            if (n.actions) {
                for (let i = 0; i < n.actions.length; i++) {
                    extractedActions.push({
                        "id": n.actions[i].identifier || "",
                        "text": n.actions[i].text || n.actions[i].name || "Action"
                    });
                }
            }

            root.popupCounter++;
            let currentUid = root.popupCounter;
            root.liveNotifs[currentUid] = n;

            if (n.closed) {
                n.closed.connect(() => {
                    if (root.liveNotifs[currentUid]) {
                        delete root.liveNotifs[currentUid];
                        for (let i = 0; i < historyModel.count; i++) {
                            let item = historyModel.get(i);
                            if (item && item.uid === currentUid) {
                                historyModel.remove(i, 1);
                                break;
                            }
                        }
                    }
                });
            }

            let hasAct = extractedActions.length > 0;
            let resolved = resolveApp(n);

            let summaryText = n.summary !== "" ? n.summary : "No Title";
            let bodyText = n.body !== "" ? n.body : "";
            let imageVal = (n.image ? n.image.toString() : "") || (n.imagePath ? n.imagePath.toString() : "") || (n.appIcon ? n.appIcon.toString() : "");

            let notifData = {
                "appName":     n.appName !== "" ? n.appName : "System",
                "summary":     summaryText,
                "body":        bodyText,
                "iconPath":    n.appIcon !== "" ? n.appIcon : "",
                "image":       imageVal,
                "imagePath":   imageVal,
                "actionsJson": JSON.stringify(extractedActions),
                "hasActions":  hasAct,
                "uid":         currentUid,
                "notif":       n,
                "timestamp":   now,
                "urgency":     n.urgency,
                "read":        false
            };

            historyModel.insert(0, notifData);

            if (!root.isStartup && !root.sysPanelOpen) {
                let newPopup = {
                    "uid":           currentUid,
                    "latestUid":     currentUid,
                    "uidsJson":      JSON.stringify([currentUid]),
                    "groupKey":      resolved.groupKey,
                    "appName":       resolved.displayName,
                    "displayName":   resolved.displayName,
                    "icon":          resolved.icon || notifData.iconPath,
                    "image":         imageVal,
                    "imagePath":     imageVal,
                    "summary":       summaryText,
                    "body":          bodyText,
                    "combinedBody":  bodyText,
                    "messagesJson":  JSON.stringify(bodyText !== "" ? [bodyText] : []),
                    "messagesCount": 1,
                    "iconPath":      notifData.iconPath,
                    "actionsJson":   JSON.stringify(extractedActions),
                    "hasActions":    hasAct,
                    "notif":         n,
                    "urgency":       n.urgency,
                    "timestamp":     now
                };
                popupsModel.insert(0, newPopup);
                root.popupAdded(currentUid, n);
            }
        }
    }
}
