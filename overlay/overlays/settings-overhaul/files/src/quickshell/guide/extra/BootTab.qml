import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// boot menu: Settings > Boot menu. The Limine menu you see when the PC starts (CachyOS / Windows).
// Options are look.boot_* in ~/.config/serp-settings/hypr.ini. ~/.local/bin/serp-bootmenu turns them and the
// current theme into a preview and a staged config; "Save to boot menu" hands that to the root helper through
// pkexec (your password every time). Nothing reaches the boot partition before that button.
GuideTab {
    id: tab
    SerpBackend { id: be }

    readonly property string tool: Quickshell.env("HOME") + "/.local/bin/serp-bootmenu"
    readonly property string installCmd: "sudo sh ~/Projects/desktop/serp-settings/bootmenu/install-bootmenu-helper.sh"
    property var st: ({ installed: false, applied: null, entries: [], preview: "" })
    property int previewRev: 0
    property bool building: false
    property bool saving: false
    property string message: ""
    property bool messageBad: false
    // saved once, and what is staged now (settings + background) differs from what was saved
    readonly property bool dirty: !!tab.st.applied && !tab.st.saved
    property bool armRestore: false
    readonly property bool graphical: String(be.hv("look.boot_style", "graphical")) !== "text"

    readonly property bool hasWindows: {
        let e = tab.st.entries || [];
        for (let i = 0; i < e.length; i++) if (!e[i].dir && /windows/i.test(e[i].name)) return true;
        return false;
    }
    readonly property string appliedText: {
        if (!tab.st.applied) return "Not saved to the boot menu yet: it still has the CachyOS look";
        let d = new Date(tab.st.applied.time * 1000);
        return "Last saved " + Qt.formatDateTime(d, "d MMM yyyy, HH:mm");
    }

    function refreshStatus() { statusProc.running = false; statusProc.running = true; }
    function rebuild() { if (buildProc.running) { buildAgain.restart(); return; } tab.building = true; buildProc.running = true; }

    Process {
        id: statusProc
        command: [tab.tool, "status"]
        stdout: StdioCollector {
            onStreamFinished: { try { tab.st = JSON.parse(this.text); } catch (e) {} }
        }
    }
    Process {
        id: buildProc
        command: [tab.tool, "build"]
        stderr: StdioCollector { onStreamFinished: if (this.text.trim() !== "") console.warn("serp-bootmenu build: " + this.text.trim()) }
        onExited: { tab.building = false; tab.previewRev++; tab.refreshStatus(); }
    }
    Timer { id: buildAgain; interval: 300; onTriggered: tab.rebuild() }
    Timer { id: debounce; interval: 350; onTriggered: tab.rebuild() }
    Process {
        id: saveProc
        property string verb: "apply"
        command: [tab.tool, saveProc.verb]
        stdout: StdioCollector {
            onStreamFinished: {
                let r = null;
                try { r = JSON.parse(this.text.trim().split("\n").pop()); } catch (e) {}
                tab.saving = false;
                if (!r) { tab.message = "Something went wrong"; tab.messageBad = true; return; }
                tab.message = r.message; tab.messageBad = !r.ok;
                tab.refreshStatus();
            }
        }
    }
    Timer { id: disarm; interval: 4000; onTriggered: tab.armRestore = false }

    // rebuild the preview whenever a boot setting changes
    property string sig: {
        if (!be.ready) return "";
        let k = ["timeout", "default", "mouse", "bg", "colours", "card", "title", "help", "text", "res", "style", "mouse_speed", "theme"];
        return k.map(x => String(be.hv("look.boot_" + x, ""))).join("|") + "|" + String(be.hv("look.lock_style", ""));
    }
    onSigChanged: {
        if (tab.sig === "") return;
        tab.message = "";
        debounce.restart();
    }
    Component.onCompleted: tab.refreshStatus()

    component ActionButton: Rectangle {
        id: ab
        property string label: ""
        property bool primary: true
        property bool danger: false
        property bool busy: false
        signal clicked()
        implicitWidth: abTxt.implicitWidth + tab.rootObj.s(28)
        implicitHeight: tab.rootObj.s(34)
        radius: Math.min(ThemeBackend.borderRadius, tab.rootObj.s(10))
        opacity: ab.enabled ? 1 : 0.5
        color: ab.danger ? Qt.alpha(ThemeBackend.red, abMouse.containsMouse ? 0.35 : 0.2)
             : ab.primary ? (abMouse.containsMouse ? Qt.lighter(ThemeBackend.mauve, 1.1) : ThemeBackend.mauve)
             : (abMouse.containsMouse ? Qt.alpha(ThemeBackend.mauve, 0.2) : Qt.alpha(ThemeBackend.text, 0.08))
        Text {
            id: abTxt
            anchors.centerIn: parent
            text: ab.busy ? "Working…" : ab.label
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13); font.weight: Font.Bold
            color: ab.danger ? ThemeBackend.red : ab.primary ? ThemeBackend.crust : ThemeBackend.text
        }
        MouseArea { id: abMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: ab.enabled && !ab.busy; onClicked: ab.clicked() }
    }

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰒓"
            title: "Boot menu"
            subtitle: "The menu when your PC starts, where you pick CachyOS or Windows. Graphical uses rEFInd in front, with your current menu kept behind the Recovery icon for snapshots"
        }

        // ---- not installed yet ----
        Rectangle {
            visible: !tab.st.installed
            Layout.fillWidth: true
            implicitHeight: instCol.implicitHeight + tab.rootObj.s(28)
            radius: Math.min(ThemeBackend.borderRadius + tab.rootObj.s(4), tab.rootObj.s(18))
            color: Qt.alpha(ThemeBackend.mauve, 0.1)
            border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.4)
            ColumnLayout {
                id: instCol
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.margins: tab.rootObj.s(14)
                spacing: tab.rootObj.s(10)
                Text {
                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                    text: "One-time setup"
                    font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(15); font.weight: Font.Bold; color: ThemeBackend.mauve
                }
                Text {
                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                    text: "The boot menu lives on the boot partition, which only the system can change. Run this once in a terminal so this page can save to it. Every save still asks for your password."
                    font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13); color: ThemeBackend.subtext0
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: tab.rootObj.s(8)
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: tab.rootObj.s(34)
                        radius: Math.min(ThemeBackend.borderRadius, tab.rootObj.s(8))
                        color: Qt.alpha(ThemeBackend.crust, 0.7)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.right: parent.right
                            anchors.leftMargin: tab.rootObj.s(10); anchors.rightMargin: tab.rootObj.s(10)
                            elide: Text.ElideRight
                            text: tab.installCmd
                            font.family: "monospace"; font.pixelSize: tab.rootObj.s(12); color: ThemeBackend.text
                        }
                    }
                    ActionButton { label: copied.running ? "Copied" : "Copy"; primary: false; onClicked: { Quickshell.execDetached(["wl-copy", tab.installCmd]); copied.restart(); } }
                    ActionButton { label: "Check again"; onClicked: tab.refreshStatus() }
                    Timer { id: copied; interval: 1500 }
                }
            }
        }

        // ---- preview ----
        XSection { rootObj: tab.rootObj; text: "Preview" }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(width * 9 / 16)
            radius: Math.min(ThemeBackend.borderRadius + tab.rootObj.s(4), tab.rootObj.s(16))
            color: Qt.alpha(ThemeBackend.crust, 0.8)
            clip: true
            border.width: 1; border.color: Qt.alpha(ThemeBackend.mauve, 0.25)
            Image {
                id: pv
                anchors.fill: parent
                anchors.margins: 1
                fillMode: Image.PreserveAspectFit
                cache: false
                asynchronous: true
                source: tab.previewRev > 0 ? "file://" + Quickshell.env("HOME") + "/.cache/serp-bootmenu/preview.png?r=" + tab.previewRev : ""
                opacity: status === Image.Ready ? (tab.building ? 0.6 : 1) : 0
                Behavior on opacity { NumberAnimation { duration: 200 } }
            }
            Text {
                anchors.centerIn: parent
                visible: pv.status !== Image.Ready
                text: "Drawing the preview…"
                font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13); color: ThemeBackend.subtext0
            }
        }
        Text {
            Layout.fillWidth: true
            Layout.leftMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            text: "A close match to what you'll see. The boot menu draws with its own built-in font, and the colours follow your current wallpaper's accent at the moment you save."
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(12); color: ThemeBackend.subtext0
        }

        // ---- save ----
        SettingsBlob {
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_boot_save"
                icon: "󰆓"
                title: tab.dirty ? "Changes not saved yet" : "Save to boot menu"
                description: tab.dirty ? "The preview shows changes (or a new wallpaper accent) that the boot menu doesn't have yet" : tab.appliedText
                searchKeywords: "boot menu save apply limine"
                RowLayout {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    spacing: tab.rootObj.s(8)
                    ActionButton {
                        visible: !!tab.st.applied
                        label: tab.armRestore ? "Click again to confirm" : "Put CachyOS look back"
                        primary: false; danger: tab.armRestore
                        enabled: tab.st.installed && !tab.saving
                        onClicked: {
                            if (!tab.armRestore) { tab.armRestore = true; disarm.restart(); return; }
                            tab.armRestore = false; tab.saving = true; tab.message = "";
                            saveProc.verb = "restore"; saveProc.running = true;
                        }
                    }
                    ActionButton {
                        label: "Save to boot menu"
                        busy: tab.saving
                        enabled: tab.st.installed && !tab.building
                        onClicked: { tab.saving = true; tab.message = ""; saveProc.verb = "apply"; saveProc.running = true; }
                    }
                }
            }
        }
        Text {
            visible: tab.message !== ""
            Layout.fillWidth: true
            Layout.leftMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            text: (tab.messageBad ? "󰀦  " : "󰄬  ") + tab.message
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13)
            color: tab.messageBad ? ThemeBackend.red : ThemeBackend.mauve
        }

        // ---- choosing ----
        XSection { rootObj: tab.rootObj; text: "Starting up" }
        SettingsBlob {
            XDropdownRow {
                rootObj: tab.rootObj
                settingId: "x_boot_timeout"
                icon: "󰔛"; title: "Wait before starting"; description: "How long the menu waits before starting the default. Touching a key or the mouse stops the countdown"
                searchKeywords: "boot timeout wait countdown"
                labels: ["1 second", "3 seconds", "5 seconds", "10 seconds", "30 seconds", "Wait for me"]
                values: ["1", "3", "5", "10", "30", "no"]
                current: String(be.hv("look.boot_timeout", "5"))
                controlWidth: tab.rootObj.s(200)
                onPicked: v => be.set("look.boot_timeout", v)
            }
            XDropdownRow {
                rootObj: tab.rootObj
                settingId: "x_boot_default"
                icon: "󰁔"; title: "Starts by default"; description: tab.hasWindows || tab.st.entries.length === 0 ? "What boots when nobody picks" : "What boots when nobody picks. No Windows entry was found, so \"Windows\" would act like \"CachyOS\""
                searchKeywords: "boot default windows cachyos last remember"
                labels: ["CachyOS (as now)", "Windows", "Whatever I used last"]
                values: ["keep", "windows", "last"]
                current: String(be.hv("look.boot_default", "keep"))
                controlWidth: tab.rootObj.s(240)
                onPicked: v => be.set("look.boot_default", v)
            }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.boot_mouse"; fallback: true; icon: "󰍽"; title: "Mouse"; description: tab.graphical ? "Click an entry to start it. Needs a motherboard that supports the mouse before Windows/Linux start. While on, nothing is highlighted until you press a key or move the mouse" : "Point at an entry to select it, click to boot it, scroll to move. Turn off if your mouse behaves oddly there"; searchKeywords: "boot mouse click" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.boot_mouse_speed"; fallback: "fast"; visible: tab.graphical && be.hv("look.boot_mouse", true) !== false; labels: ["Normal", "Fast", "Faster", "Fastest"]; values: ["normal", "fast", "faster", "fastest"]; controlWidth: tab.rootObj.s(360); icon: "󰇀"; title: "Mouse speed"; description: "How far the pointer moves in the boot menu. Firmware mice are slow, so Fast is three times the usual speed and Fastest is the most the boot menu allows"; searchKeywords: "boot mouse speed sensitivity dpi pointer" }
        }

        // ---- look ----
        XSection { rootObj: tab.rootObj; text: "Look" }
        SettingsBlob {
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.boot_style"; fallback: "graphical"; labels: ["Graphical", "Text"]; values: ["graphical", "text"]; controlWidth: tab.rootObj.s(260); icon: "󰕮"; title: "Style"; description: tab.graphical ? "Big icons for CachyOS, Windows and Recovery in your accent (rEFInd). Recovery opens the text menu with your snapshots" : "The text menu only (Limine), restyled in your accent"; searchKeywords: "boot style graphical text refind limine" }
            XDropdownRow {
                visible: tab.graphical
                rootObj: tab.rootObj
                settingId: "x_boot_theme"
                icon: "󰏘"; title: "Look"
                description: "The scene behind the icons. Match lock screen uses the one made for your lock style (Orbit and Classic use Eclipse), so the boot menu and lock screen feel like one thing"
                searchKeywords: "boot theme look style vault shatter tide expressive signal nebula eclipse lock match"
                labels: ["Match lock screen", "Eclipse", "Vault", "Shatter", "Tide", "Expressive", "Signal", "Nebula"]
                values: ["lock", "eclipse", "vault", "shatter", "tide", "expressive", "signal", "nebula"]
                current: String(be.hv("look.boot_theme", "lock"))
                controlWidth: tab.rootObj.s(240)
                onPicked: v => be.set("look.boot_theme", v)
            }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.boot_bg"; fallback: "blur"; labels: ["Blurred", "Wallpaper", "Glow", "Plain"]; values: ["blur", "sharp", "gradient", "none"]; controlWidth: tab.rootObj.s(360); icon: "󰸉"; title: "Background"; description: "Your wallpaper blurred or as it is, a soft glow in your accent colour, or a plain dark screen"; searchKeywords: "boot background wallpaper blur" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.boot_colours"; fallback: "accent"; labels: ["My accent", "CachyOS"]; values: ["accent", "cachyos"]; controlWidth: tab.rootObj.s(240); icon: "󰏘"; title: "Colours"; description: "Text and highlight in your wallpaper's accent, or CachyOS's own colours"; searchKeywords: "boot colours accent theme" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.boot_card"; fallback: "comfortable"; labels: tab.graphical ? ["Large", "Medium", "Small"] : ["Full", "Roomy", "Compact"]; values: ["full", "comfortable", "compact"]; controlWidth: tab.rootObj.s(300); icon: "󰹑"; title: tab.graphical ? "Icon size" : "Menu size"; description: tab.graphical ? "Size of the icons" : "How much of the screen the menu panel covers"; searchKeywords: "boot card size margin" }
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.boot_text"; fallback: "auto"; labels: ["Automatic", "Large", "Larger"]; values: ["auto", "large", "larger"]; controlWidth: tab.rootObj.s(300); icon: "󰛖"; title: "Text size"; description: tab.graphical ? "Size of the text in the kernel list (F2)" : "Automatic picks by screen size. Larger suits big or 4K screens"; searchKeywords: "boot font text size" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.boot_help"; fallback: true; icon: "󰋖"; title: "Key hints"; description: tab.graphical ? "The key hints along the bottom" : "The \"ARROWS Select · ENTER Boot · E Edit\" line at the top"; searchKeywords: "boot help hints keys" }
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_boot_title"
                icon: "󰗴"
                title: "Title"
                description: "Shown at the top. Letters, numbers, spaces and . , : - only. Leave empty for none"
                searchKeywords: "boot title branding name"
                Rectangle {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    implicitWidth: tab.rootObj.s(220); implicitHeight: tab.rootObj.s(32)
                    radius: implicitHeight / 2
                    color: Qt.alpha(ThemeBackend.surface1, 0.55)
                    border.width: titleIn.activeFocus ? 1 : 0; border.color: ThemeBackend.mauve
                    TextInput {
                        id: titleIn
                        anchors.fill: parent
                        anchors.leftMargin: tab.rootObj.s(14); anchors.rightMargin: tab.rootObj.s(14)
                        verticalAlignment: TextInput.AlignVCenter
                        maximumLength: 40
                        clip: true
                        validator: RegularExpressionValidator { regularExpression: /[A-Za-z0-9_.,:+%\- ]{0,40}/ }
                        font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(12)
                        color: ThemeBackend.text
                        selectionColor: Qt.alpha(ThemeBackend.mauve, 0.4)
                        property string saved: String(be.hv("look.boot_title", "CachyOS"))
                        onSavedChanged: if (!activeFocus) text = saved
                        Component.onCompleted: text = saved
                        function commit() { if (text !== saved) be.set("look.boot_title", text.trim()); }
                        onEditingFinished: commit()
                        onActiveFocusChanged: if (!activeFocus) commit()
                    }
                }
            }
            XChoiceRow { visible: !tab.graphical; rootObj: tab.rootObj; be: be; key: "look.boot_res"; fallback: "auto"; labels: ["Automatic", "This screen"]; values: ["auto", "native"]; controlWidth: tab.rootObj.s(260); icon: "󰍹"; title: "Resolution"; description: "Automatic lets the firmware choose. \"This screen\" asks for your monitor's own resolution, which is sharper; if the screen doesn't support it there, it falls back to automatic"; searchKeywords: "boot resolution sharp" }
        }

        XSection { rootObj: tab.rootObj; text: "Good to know" }
        Text {
            Layout.fillWidth: true
            Layout.leftMargin: tab.rootObj.s(6); Layout.rightMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            textFormat: Text.StyledText
            lineHeight: 1.3
            text: "Your boot entries (kernels, snapshots, Windows) are never changed. The graphical menu is built from them each time, and refreshes itself after kernel updates and new snapshots. If it ever fails to start, your PC falls back to the text menu automatically, and the firmware boot menu (F8/F11/F12 at power on) always lists it as Limine.<br>"
                + "The original is kept: <b>Put CachyOS look back</b> undoes everything. Copies of the boot menu config are in /etc/serp-bootmenu/backups."
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13)
            color: ThemeBackend.subtext0
        }
    }
}
