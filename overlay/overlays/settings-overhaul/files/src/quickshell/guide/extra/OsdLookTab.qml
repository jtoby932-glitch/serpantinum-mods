import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// osd-styles: Settings > On-Screen Display > Look. look.osd_style in ~/.config/serp-settings/hypr.ini, read by
// popouts/Osd.qml, which draws the chosen design from popouts/osdlook/OsdLook.qml ("classic" is the original).
GuideTab {
    id: tab
    SerpBackend { id: be }
    readonly property string key: "look.osd_style"

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰕾"
            title: "On-screen display look"
            subtitle: "How the pop-up for volume, brightness, the microphone and the lock keys is drawn. When and where the classic one shows stays under General."
        }

        XSection { rootObj: tab.rootObj; text: "Style" }
        GridLayout {
            Layout.fillWidth: true
            columns: SerpLook.lookCols   // settings-overhaul: look.settings_cards
            columnSpacing: tab.rootObj.s(8)
            rowSpacing: tab.rootObj.s(8)

            LookCard {
                id: c1
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "classic"; kind: "classic"; title: "Classic"
                description: "The original: a bar with the icon, a slider and the number, attached to the bar or floating where you put it"
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.6; height: parent.height * 0.18; radius: height * 0.3
                    color: Qt.alpha(ThemeBackend.base, 0.95)
                    Rectangle { x: parent.height * 0.3; anchors.verticalCenter: parent.verticalCenter; width: parent.height * 0.4; height: width; radius: 3; color: ThemeBackend.sapphire }
                    Rectangle {
                        x: parent.height; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - parent.height * 2; height: parent.height * 0.25; radius: height / 2; color: ThemeBackend.surface1
                        Rectangle { width: parent.width * (c1.hovered ? 0.5 + 0.4 * Math.sin(c1.t) : 0.7); height: parent.height; radius: height / 2; color: ThemeBackend.sapphire }
                    }
                }
            }
            LookCard {
                id: c2
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "classic"; kind: "ring"; title: "Ring"
                description: "A square card low in the middle of the screen, the level as an arc round the icon. Click it to mute, scroll on it to change"
                Rectangle {
                    id: r2
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.36
                    width: parent.height * 0.5; height: width * 1.06; radius: width * 0.18
                    color: Qt.alpha(ThemeBackend.base, 0.95); border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.3)
                    readonly property real lvl: c2.hovered ? 0.5 + 0.45 * Math.sin(c2.t) : 0.7
                    Canvas {
                        id: cv
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: parent.height * 0.08
                        width: parent.width * 0.68; height: width
                        property real lvl: r2.lvl
                        onLvlChanged: requestPaint()
                        onPaint: {
                            const g = getContext("2d"); g.reset();
                            g.lineWidth = width * 0.08; g.lineCap = "round";
                            const r = (width - g.lineWidth) / 2, c = width / 2, a0 = Math.PI * 0.75;
                            g.strokeStyle = Qt.rgba(1, 1, 1, 0.1); g.beginPath(); g.arc(c, c, r, a0, a0 + Math.PI * 1.5); g.stroke();
                            g.strokeStyle = ThemeBackend.mauve; g.beginPath(); g.arc(c, c, r, a0, a0 + Math.PI * 1.5 * lvl); g.stroke();
                        }
                    }
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.82; width: parent.width * 0.4; height: 2; radius: 1; color: Qt.alpha(ThemeBackend.text, 0.35) }
                }
            }
            LookCard {
                id: c3
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "classic"; kind: "capsule"; title: "Capsule"
                description: "A tall capsule slides in at the right edge and fills from the bottom. Drag it or scroll on it to set the level"
                Rectangle {
                    x: parent.width * 0.86; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width * 0.065; height: parent.height * 0.62; radius: width / 2
                    color: Qt.alpha(ThemeBackend.base, 0.95); border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.3)
                    Rectangle {
                        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 2
                        height: (parent.height - 4) * (c3.hovered ? 0.5 + 0.45 * Math.sin(c3.t) : 0.6); radius: width / 2
                        color: ThemeBackend.mauve
                    }
                }
            }
            LookCard {
                id: c4
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                rootObj: tab.rootObj; be: be; key: tab.key; fallback: "classic"; kind: "line"; title: "Line"
                description: "Barely there: a hairline across the top of the screen filled to the level, with a small chip under its tip"
                Item {
                    anchors.fill: parent
                    readonly property real lvl: c4.hovered ? 0.5 + 0.45 * Math.sin(c4.t) : 0.65
                    Rectangle { width: parent.width; height: 2; color: Qt.alpha(ThemeBackend.crust, 0.7) }
                    Rectangle { width: parent.width * parent.lvl; height: 2; color: ThemeBackend.mauve }
                    Rectangle {
                        x: Math.max(4, parent.width * parent.lvl - width / 2); y: 6
                        width: parent.width * 0.16; height: parent.height * 0.1; radius: height / 2
                        color: Qt.alpha(ThemeBackend.base, 0.95); border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.35)
                    }
                }
            }
        }

        SettingsBlob {
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_osd_try"
                icon: "󰈈"
                title: "Try it"
                description: "Shows the display for the volume or brightness as it is now, without changing anything"
                searchKeywords: "osd on screen display try preview volume brightness"
                RowLayout {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    spacing: tab.rootObj.s(8)
                    XActionButton { rootObj: tab.rootObj; label: "Volume"; onClicked: OsdController.show("volume") }
                    XActionButton { rootObj: tab.rootObj; label: "Brightness"; onClicked: OsdController.show("brightness") }
                }
            }
        }
    }
}
