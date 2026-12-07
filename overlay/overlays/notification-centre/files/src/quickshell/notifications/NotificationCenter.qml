import QtQuick
import QtQuick.Window
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../"
import "../reusables"

// notification-centre: the left panel (Super+Shift+N). Header with unread/app counts, Do Not Disturb with
// an end time (NotificationManager.setDnd), and the grouped notification list shared with the system panel.
// History survives restarts (NotificationManager, look.notif_history). Revert: serp-overlay revert notification-centre
HostedPanel {
    id: root

    property real introContent: 0.0
    property bool serpStyled: true

    // ---- state -------------------------------------------------------------------------------------
    readonly property var notifCfg: (Config.rawSettings && Config.rawSettings.notifications) ? Config.rawSettings.notifications : ({})
    readonly property bool dndOn: !!notifCfg.dnd
    readonly property real dndUntil: Number(notifCfg.dndUntil || 0)
    property real nowMs: Date.now()
    Timer { interval: 30000; running: root.visible; repeat: true; onTriggered: root.nowMs = Date.now() }

    readonly property var groups: NotificationManager.groupedHistory
    readonly property int totalCount: {
        let g = root.groups, n = 0;
        if (!g) return 0;
        for (let i = 0; i < g.count; i++) n += g.get(i).count || 0;
        return n;
    }
    readonly property int unreadCount: {
        let g = root.groups, n = 0;
        if (!g) return 0;
        for (let i = 0; i < g.count; i++) n += g.get(i).unreadCount || 0;
        return n;
    }
    readonly property int appCount: groups ? groups.count : 0

    // 08:00 tomorrow
    function tomorrowMorning() {
        let d = new Date();
        d.setDate(d.getDate() + 1);
        d.setHours(8, 0, 0, 0);
        return d.getTime();
    }
    readonly property string dndMode: !dndOn ? "off" : dndUntil <= 0 ? "on" : (Math.abs(dndUntil - tomorrowMorning()) < 120000 ? "morning" : "hour")
    readonly property string dndStatus: {
        if (!root.dndOn) return "Notifications pop up as usual";
        if (root.dndUntil <= 0) return "Silenced until you turn it off";
        let left = Math.max(0, root.dndUntil - root.nowMs);
        let when = new Date(root.dndUntil);
        if (left < 3600000 * 1.05) return "Silenced for " + Math.max(1, Math.round(left / 60000)) + " more min (until " + Qt.formatTime(when, "hh:mm") + ")";
        return "Silenced until " + (when.getDate() !== new Date().getDate() ? "tomorrow " : "") + Qt.formatTime(when, "hh:mm");
    }

    function pickDnd(mode) {
        if (mode === "off") NotificationManager.setDnd(false, 0);
        else if (mode === "hour") NotificationManager.setDnd(true, 60);
        else if (mode === "morning") NotificationManager.setDnd(true, (root.tomorrowMorning() - Date.now()) / 60000);
        else NotificationManager.setDnd(true, 0);
    }

    // ---- open / close (as before) ----------------------------------------------------------------------
    onVisibleChanged: {
        if (visible) {
            root.nowMs = Date.now();
            startupSequence.restart();
            root.scheduleFocus();
        } else {
            root.stopFocusTimer();
            startupSequence.stop();
            closeSequence.stop();
        }
    }

    Component.onCompleted: {
        if (visible) {
            startupSequence.start();
            root.scheduleFocus();
        }
    }

    function startExit(onFinished) {
        startupSequence.stop();
        exitCallback = onFinished;
        closeSequence.restart();
    }

    SequentialAnimation {
        id: startupSequence
        NumberAnimation { target: root; property: "introContent"; to: 1.0; duration: 400; easing.type: Easing.OutQuart }
    }

    SequentialAnimation {
        id: closeSequence
        NumberAnimation { target: root; property: "introContent"; to: 0.0; duration: 250; easing.type: Easing.InQuart }
        ScriptAction { script: root.finishExit() }
    }

    // ---- look ------------------------------------------------------------------------------------------
    Rectangle {
        id: sidebarPanel
        anchors.fill: parent
        color: ThemeBackend.faded(ThemeBackend.base)
        topLeftRadius: 0; bottomLeftRadius: 0
        topRightRadius: ThemeBackend.borderRadius; bottomRightRadius: ThemeBackend.borderRadius
        clip: true
        opacity: root.introContent

        WallpaperBlur {
            z: -1
            anchors.fill: parent
            topLeftRadius: 0; bottomLeftRadius: 0
            topRightRadius: ThemeBackend.borderRadius; bottomRightRadius: ThemeBackend.borderRadius
        }

        ShootingStars { anchors.fill: parent; scaler: root; settingKey: "look.popup_stars" }
        SerpOutline {
            scaler: root
            topLeftRadius: 0; bottomLeftRadius: 0
            topRightRadius: ThemeBackend.borderRadius; bottomRightRadius: ThemeBackend.borderRadius
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: root.s(18)
            spacing: root.s(14)
            opacity: root.introContent
            scale: 0.96 + (0.04 * root.introContent)
            transform: Translate { y: root.s(40) * (1.0 - root.introContent) }

            // header
            RowLayout {
                Layout.fillWidth: true
                spacing: root.s(14)
                Rectangle {
                    Layout.preferredWidth: root.s(46); Layout.preferredHeight: root.s(46)
                    radius: Math.min(ThemeBackend.borderRadius, root.s(14))
                    color: Qt.alpha(ThemeBackend.mauve, 0.18)
                    border.width: root.s(1); border.color: Qt.alpha(ThemeBackend.mauve, 0.45)
                    Text {
                        anchors.centerIn: parent
                        text: root.dndOn ? "󰂛" : "󰂚"
                        font.family: "Symbols Nerd Font"; font.pixelSize: root.s(22)
                        color: ThemeBackend.mauve
                    }
                    Rectangle {
                        visible: root.unreadCount > 0
                        anchors.right: parent.right; anchors.top: parent.top
                        anchors.rightMargin: -root.s(5); anchors.topMargin: -root.s(5)
                        width: Math.max(root.s(18), badge.implicitWidth + root.s(8)); height: root.s(18)
                        radius: height / 2
                        color: ThemeBackend.mauve
                        Text { id: badge; anchors.centerIn: parent; text: root.unreadCount > 99 ? "99+" : root.unreadCount
                            font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(11); font.weight: Font.Bold; color: ThemeBackend.crust }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: root.s(2)
                    Text {
                        text: "Notifications"
                        font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(22); font.weight: Font.Bold
                        color: ThemeBackend.text
                    }
                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: root.totalCount === 0 ? "All caught up"
                            : (root.unreadCount > 0 ? root.unreadCount + " unread · " : "") + root.totalCount + (root.totalCount === 1 ? " notification" : " notifications")
                              + " from " + root.appCount + (root.appCount === 1 ? " app" : " apps")
                        font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(13); font.weight: Font.DemiBold
                        color: ThemeBackend.subtext0
                    }
                }
            }

            // Do Not Disturb
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: dndCol.implicitHeight + root.s(24)
                radius: Math.min(ThemeBackend.borderRadius, root.s(14))
                color: root.dndOn ? Qt.alpha(ThemeBackend.mauve, 0.12) : ThemeBackend.faded(Qt.darker(ThemeBackend.surface0, 1.04))
                border.width: root.s(1)
                border.color: root.dndOn ? Qt.alpha(ThemeBackend.mauve, 0.5) : Qt.alpha(ThemeBackend.text, 0.06)
                Behavior on color { ColorAnimation { duration: 200 } }

                ColumnLayout {
                    id: dndCol
                    anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: root.s(14)
                    spacing: root.s(10)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: root.s(10)
                        Text { text: "󰂛"; font.family: "Symbols Nerd Font"; font.pixelSize: root.s(18); color: root.dndOn ? ThemeBackend.mauve : ThemeBackend.subtext0 }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text { text: "Do not disturb"; font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(15); font.weight: Font.Bold; color: ThemeBackend.text }
                            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: root.dndStatus
                                font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(12); color: ThemeBackend.subtext0 }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: root.s(6)
                        Repeater {
                            model: [
                                { mode: "off", label: "Off" },
                                { mode: "hour", label: "1 hour" },
                                { mode: "morning", label: "Until 08:00" },
                                { mode: "on", label: "Always" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool sel: root.dndMode === modelData.mode
                                Layout.fillWidth: true
                                Layout.preferredHeight: root.s(32)
                                radius: Math.min(ThemeBackend.borderRadius, root.s(10))
                                color: sel ? ThemeBackend.mauve : (chipMouse.containsMouse ? Qt.alpha(ThemeBackend.mauve, 0.16) : Qt.alpha(ThemeBackend.text, 0.05))
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Text {
                                    anchors.centerIn: parent
                                    width: parent.width - root.s(8)
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: modelData.label
                                    font.family: ThemeBackend.fontFamily; font.pixelSize: root.s(12); font.weight: Font.Bold
                                    color: parent.sel ? ThemeBackend.crust : ThemeBackend.text
                                }
                                MouseArea {
                                    id: chipMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.pickDnd(parent.modelData.mode)
                                }
                            }
                        }
                    }
                }
            }

            // the list (grouped by app, actions, expand, clear) shared with the system panel
            NotificationBox {
                Layout.fillWidth: true
                Layout.fillHeight: true
                titleText: "Recent"
                cornerRadius: Math.min(ThemeBackend.borderRadius, root.s(16))
                cardRadius: Math.min(ThemeBackend.borderRadius, root.s(12))
                baseColor: ThemeBackend.faded(Qt.darker(ThemeBackend.surface0, 1.04))
                rootContext: root
            }
        }
    }
}
