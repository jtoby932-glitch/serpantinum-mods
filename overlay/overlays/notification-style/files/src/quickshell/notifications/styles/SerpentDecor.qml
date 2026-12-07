import QtQuick
import "../../"

// Serpent notification style: a dark glass card with a fine accent hairline, a thin accent spine on the
// leading edge that is bright while the notification is unread and settles once read, and a soft glow
// that follows the spine. No ornaments: the colour does the talking.
Item {
    id: decor
    required property var card
    anchors.fill: parent

    readonly property color accent: card.accentColor
    readonly property bool unread: !card.readState || card.isPopup === true   // a popup is news by definition
    readonly property bool hot: card.isHovered
    readonly property real u: card.s(1)

    // glow from the spine, fading across the card
    Rectangle {
        anchors.top: parent.top; anchors.bottom: parent.bottom
        x: I18n.rtl ? parent.width - width : 0
        width: parent.width * 0.55
        radius: card.cardRadius
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: I18n.rtl ? "transparent" : Qt.alpha(decor.accent, decor.unread ? 0.17 : 0.06) }
            GradientStop { position: 1.0; color: I18n.rtl ? Qt.alpha(decor.accent, decor.unread ? 0.17 : 0.06) : "transparent" }
        }
        Behavior on opacity { NumberAnimation { duration: 400 } }
    }

    // hairline border, warming when you point at it
    Rectangle {
        anchors.fill: parent
        radius: card.cardRadius
        color: "transparent"
        border.width: Math.max(1, decor.u)
        border.color: Qt.alpha(decor.accent, decor.hot ? 0.38 : 0.15)
        Behavior on border.color { ColorAnimation { duration: 200; easing.type: Easing.OutCubic } }
    }

    // a light catching the top edge, like glass
    Rectangle {
        x: card.cardRadius; y: Math.max(1, decor.u)
        width: parent.width - card.cardRadius * 2; height: Math.max(1, decor.u)
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, decor.hot ? 0.16 : 0.08) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    // the spine
    Rectangle {
        id: spine
        x: I18n.rtl ? parent.width - width - decor.u * 5 : decor.u * 5
        width: Math.max(2, decor.u * 3)
        y: decor.u * 12
        height: Math.max(0, parent.height - decor.u * 24)
        radius: width / 2
        color: decor.accent
        opacity: decor.unread ? 1 : 0.3
        Behavior on opacity { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
        // grows into place the first time the card appears
        transform: Scale { id: grow; origin.y: spine.height / 2; yScale: 0 }
        NumberAnimation { id: growIn; target: grow; property: "yScale"; from: 0; to: 1; duration: 520; easing.type: Easing.OutCubic }
        Component.onCompleted: growIn.start()
    }
}
