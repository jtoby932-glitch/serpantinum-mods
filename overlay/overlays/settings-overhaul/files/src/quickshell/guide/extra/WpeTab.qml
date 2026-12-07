import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../../"
import "../../reusables"
import "../../reusables/guide"
import "../"

// Wallpaper Engine: Settings > Theme > Wallpaper Engine. Search the Workshop with your Steam Web API key,
// download with steamcmd (you log in once in a terminal; no password is kept here), and save to the wallpaper
// library as still images (scenes are captured off-screen, videos give one frame). Backend: ~/.local/bin/serp-wpe.
GuideTab {
    id: tab
    SerpBackend { id: be }

    readonly property string tool: Quickshell.env("HOME") + "/.local/bin/serp-wpe"
    property var st: ({ has_key: false, user: "", logged_in: false, library: "", downloads: "", imported: 0 })
    property var results: []
    property var localItems: []
    property string nextCursor: ""
    property bool searching: false
    property string searchError: ""
    property string query: ""
    property string sort: "trend"
    property string kind: "all"
    property var jobs: ({})
    property var queue: []
    property string setupMsg: ""
    property bool setupBad: false
    property string pendingKey: ""
    property bool checking: false

    function refresh() { statusProc.running = false; statusProc.running = true; localProc.running = false; localProc.running = true; }
    function search(more) {
        if (!tab.st.has_key) return;
        searchProc.running = false;
        let c = [tab.tool, "search", "--sort", tab.sort, "--type", tab.kind];
        if (tab.query.trim() !== "") c.push("--q", tab.query.trim());
        if (more && tab.nextCursor !== "") c.push("--cursor", tab.nextCursor);
        searchProc.more = !!more;
        searchProc.command = c;
        tab.searching = true; tab.searchError = "";
        searchProc.running = true;
    }
    function setJob(id, r) {
        let j = Object.assign({}, tab.jobs);
        j[id] = Object.assign({}, j[id] || {}, r);
        tab.jobs = j;
    }
    function enqueue(id, download) {
        let s = (tab.jobs[id] || {}).stage || "";
        if (s !== "" && s !== "error" && s !== "done") return;
        tab.setJob(id, { stage: "queued", message: "" });
        tab.queue = tab.queue.concat([{ id: id, download: download }]);
        tab.pump();
    }
    function pump() {
        if (getProc.running || tab.queue.length === 0) return;
        let j = tab.queue[0];
        tab.queue = tab.queue.slice(1);
        getProc.cur = j.id;
        getProc.command = [tab.tool, j.download ? "get" : "import", j.id];
        getProc.running = true;
    }
    function stageText(id, imported) {
        let j = tab.jobs[id] || {};
        switch (j.stage) {
        case "queued": return "Waiting…";
        case "download": return "Downloading…";
        case "capture": return "Taking the picture…";
        case "done": return "In library  󰄬";
        case "error": return "Try again";
        }
        return imported ? "In library  󰄬" : "";
    }
    function busy(id) { let s = (tab.jobs[id] || {}).stage || ""; return s !== "" && s !== "done" && s !== "error"; }
    function isDone(id, imported) { let s = (tab.jobs[id] || {}).stage || ""; return s === "done" || (imported && s === ""); }
    function fmtSize(b) { return b <= 0 ? "" : b >= 1073741824 ? (b / 1073741824).toFixed(1) + " GB" : Math.max(1, Math.round(b / 1048576)) + " MB"; }

    Process {
        id: statusProc
        command: [tab.tool, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { tab.st = JSON.parse(this.text); } catch (e) { return; }
                if (tab.st.has_key && tab.results.length === 0 && !tab.searching && tab.searchError === "") tab.search(false);
            }
        }
    }
    Process {
        id: localProc
        command: [tab.tool, "local"]
        stdout: StdioCollector { onStreamFinished: { try { tab.localItems = JSON.parse(this.text).items || []; } catch (e) {} } }
    }
    Process {
        id: searchProc
        property bool more: false
        stdout: StdioCollector {
            onStreamFinished: {
                tab.searching = false;
                let r = null;
                try { r = JSON.parse(this.text.trim().split("\n").pop()); } catch (e) {}
                if (!r) { tab.searchError = "Something went wrong"; return; }
                if (!r.ok) { tab.searchError = r.message; return; }
                tab.results = searchProc.more ? tab.results.concat(r.items) : r.items;
                tab.nextCursor = r.next || "";
            }
        }
    }
    Process {
        id: getProc
        property string cur: ""
        stdout: SplitParser {
            onRead: data => {
                let r = null;
                try { r = JSON.parse(data); } catch (e) { return; }
                tab.setJob(getProc.cur, r);
            }
        }
        onExited: {
            let s = (tab.jobs[getProc.cur] || {}).stage || "";
            if (s !== "done" && s !== "error") tab.setJob(getProc.cur, { stage: "error", message: "Stopped before it finished" });
            localProc.running = false; localProc.running = true;
            statusProc.running = false; statusProc.running = true;
            Qt.callLater(tab.pump);
        }
    }
    Process {
        id: setupProc
        property bool isKey: false
        stdinEnabled: true
        onStarted: if (setupProc.isKey) { setupProc.write(tab.pendingKey + "\n"); tab.pendingKey = ""; }
        stdout: StdioCollector {
            onStreamFinished: {
                let r = null;
                try { r = JSON.parse(this.text.trim().split("\n").pop()); } catch (e) {}
                tab.setupMsg = r ? r.message : "Something went wrong";
                tab.setupBad = !r || !r.ok;
                tab.refresh();
            }
        }
    }
    Process {
        id: loginProc
        command: [tab.tool, "check-login"]
        stdout: StdioCollector {
            onStreamFinished: {
                tab.checking = false;
                let r = null;
                try { r = JSON.parse(this.text.trim().split("\n").pop()); } catch (e) {}
                tab.setupMsg = r ? r.message : "Couldn't check the login";
                tab.setupBad = !r || !r.ok;
                tab.refresh();
            }
        }
    }
    function checkLogin() { if (loginProc.running) return; tab.checking = true; tab.setupMsg = ""; loginProc.running = true; }
    function runSetup(args, key) {
        setupProc.running = false;
        setupProc.isKey = key !== undefined;
        if (key !== undefined) tab.pendingKey = key;
        setupProc.command = [tab.tool].concat(args);
        setupProc.running = true;
    }
    Component.onCompleted: tab.refresh()
    readonly property string ratingSig: be.ready ? String(be.hv("look.wpe_rating", "everyone")) : ""
    onRatingSigChanged: if (tab.st.has_key && tab.results.length > 0) ratingDebounce.restart()
    Timer { id: ratingDebounce; interval: 400; onTriggered: tab.search(false) }

    component ActionButton: Rectangle {
        id: ab
        property string label: ""
        property bool primary: true
        property bool busy: false
        signal clicked()
        implicitWidth: abTxt.implicitWidth + tab.rootObj.s(28)
        implicitHeight: tab.rootObj.s(32)
        radius: Math.min(ThemeBackend.borderRadius, tab.rootObj.s(10))
        opacity: ab.enabled ? 1 : 0.5
        color: ab.primary ? (abMouse.containsMouse ? Qt.lighter(ThemeBackend.mauve, 1.1) : ThemeBackend.mauve)
             : (abMouse.containsMouse ? Qt.alpha(ThemeBackend.mauve, 0.2) : Qt.alpha(ThemeBackend.text, 0.08))
        Text {
            id: abTxt
            anchors.centerIn: parent
            text: ab.label
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(12); font.weight: Font.Bold
            color: ab.primary ? ThemeBackend.crust : ThemeBackend.text
        }
        MouseArea { id: abMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: ab.enabled && !ab.busy; onClicked: ab.clicked() }
    }

    component Field: Rectangle {
        id: fld
        property alias text: fi.text
        property alias echoMode: fi.echoMode
        property alias maximumLength: fi.maximumLength
        property alias validator: fi.validator
        readonly property bool focused: fi.activeFocus
        property string placeholder: ""
        signal accepted()
        implicitWidth: tab.rootObj.s(240); implicitHeight: tab.rootObj.s(32)
        radius: implicitHeight / 2
        color: Qt.alpha(ThemeBackend.surface1, 0.55)
        border.width: fi.activeFocus ? 1 : 0; border.color: ThemeBackend.mauve
        TextInput {
            id: fi
            anchors.fill: parent
            anchors.leftMargin: tab.rootObj.s(14); anchors.rightMargin: tab.rootObj.s(14)
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(12)
            color: ThemeBackend.text
            selectionColor: Qt.alpha(ThemeBackend.mauve, 0.4)
            onAccepted: fld.accepted()
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.leftMargin: tab.rootObj.s(14)
            visible: fi.text === "" && !fi.activeFocus
            text: fld.placeholder
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(12); color: Qt.alpha(ThemeBackend.subtext0, 0.7)
        }
    }

    // one wallpaper: preview, title, details, action
    component Card: Rectangle {
        id: card
        property string itemId: ""
        property string title: ""
        property string preview: ""
        property string detail: ""
        property bool imported: false
        property bool download: true
        readonly property var job: tab.jobs[card.itemId] || ({})
        Layout.fillWidth: true
        implicitHeight: cardCol.implicitHeight + tab.rootObj.s(16)
        radius: Math.min(ThemeBackend.borderRadius + tab.rootObj.s(2), tab.rootObj.s(14))
        color: cardMouse.containsMouse ? Qt.alpha(ThemeBackend.mauve, 0.1) : Qt.alpha(ThemeBackend.surface0, 0.55)
        border.width: 1; border.color: tab.isDone(card.itemId, card.imported) ? Qt.alpha(ThemeBackend.mauve, 0.5) : Qt.alpha(ThemeBackend.text, 0.06)
        Behavior on color { ColorAnimation { duration: 120 } }
        MouseArea { id: cardMouse; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
        ColumnLayout {
            id: cardCol
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: tab.rootObj.s(8)
            spacing: tab.rootObj.s(6)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(width * 9 / 16)
                radius: Math.min(ThemeBackend.borderRadius, tab.rootObj.s(10))
                color: Qt.alpha(ThemeBackend.crust, 0.8)
                clip: true
                Image {
                    id: pimg
                    anchors.fill: parent
                    source: card.preview === "" ? "" : (card.preview.startsWith("/") ? "file://" + card.preview : card.preview)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 480
                    opacity: status === Image.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                }
                Text {
                    anchors.centerIn: parent
                    visible: pimg.status !== Image.Ready
                    text: "󰸉"; font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(26); color: Qt.alpha(ThemeBackend.subtext0, 0.5)
                }
            }
            Text {
                Layout.fillWidth: true
                text: card.title
                elide: Text.ElideRight
                font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13); font.weight: Font.DemiBold; color: ThemeBackend.text
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: card.job.stage === "error" ? card.job.message : card.detail
                wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(11)
                color: card.job.stage === "error" ? ThemeBackend.red : ThemeBackend.subtext0
            }
            ActionButton {
                Layout.fillWidth: true
                readonly property string st: tab.stageText(card.itemId, card.imported)
                label: st !== "" ? st : (card.download ? "Download" : "Add to library")
                primary: !tab.isDone(card.itemId, card.imported) && !tab.busy(card.itemId)
                enabled: !tab.busy(card.itemId) && (!card.download || (tab.st.user !== "" && tab.st.logged_in))
                onClicked: {
                    if (tab.isDone(card.itemId, card.imported)) { Quickshell.execDetached(["xdg-open", tab.st.library]); return; }
                    tab.enqueue(card.itemId, card.download);
                }
            }
        }
    }

    GuideScrollView {
        rootObj: tab.rootObj

        XPageHeader {
            rootObj: tab.rootObj
            icon: "󰓓"
            title: "Wallpaper Engine"
            subtitle: "Find wallpapers on the Steam Workshop and save them to your wallpaper library and Downloads as still images, at your screen's full resolution"
        }

        // ---- setup ----
        XSection { rootObj: tab.rootObj; text: "Steam" }
        SettingsBlob {
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_wpe_key"
                icon: "󰌆"
                title: tab.st.has_key ? "Steam Web API key  󰄬" : "Steam Web API key"
                description: tab.st.has_key ? "Saved, readable only by you. Used to search the Workshop" : "Lets this page search the Workshop. Get one free at steamcommunity.com/dev/apikey (any domain name works, e.g. localhost)"
                searchKeywords: "steam api key workshop wallpaper engine"
                RowLayout {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    spacing: tab.rootObj.s(8)
                    ActionButton { visible: !tab.st.has_key; primary: false; label: "Get a key"; onClicked: Quickshell.execDetached(["xdg-open", "https://steamcommunity.com/dev/apikey"]) }
                    Field {
                        id: keyField
                        visible: !tab.st.has_key
                        implicitWidth: tab.rootObj.s(220)
                        placeholder: "Paste key"
                        echoMode: TextInput.Password
                        maximumLength: 64
                        onAccepted: if (text.trim() !== "") { tab.runSetup(["set-key"], text.trim()); text = ""; }
                    }
                    ActionButton {
                        visible: !tab.st.has_key
                        label: "Save"
                        enabled: keyField.text.trim() !== ""
                        onClicked: { tab.runSetup(["set-key"], keyField.text.trim()); keyField.text = ""; }
                    }
                    ActionButton { visible: tab.st.has_key; primary: false; label: "Remove"; onClicked: { tab.results = []; tab.runSetup(["forget-key"]); } }
                }
            }
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_wpe_user"
                icon: "󰀄"
                title: "Steam account name"
                description: "The name you log in to Steam with (not your profile name). Downloading needs an account that owns Wallpaper Engine"
                searchKeywords: "steam account user name login"
                RowLayout {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    spacing: tab.rootObj.s(8)
                    Field {
                        id: userField
                        implicitWidth: tab.rootObj.s(200)
                        placeholder: "account name"
                        maximumLength: 64
                        validator: RegularExpressionValidator { regularExpression: /[A-Za-z0-9_]{0,64}/ }
                        property string saved: tab.st.user || ""
                        onSavedChanged: if (!focused) text = saved
                        onAccepted: if (text !== saved) tab.runSetup(["set-user", text])
                    }
                    ActionButton {
                        label: "Save"
                        visible: userField.text !== userField.saved && userField.text.length >= 2
                        onClicked: tab.runSetup(["set-user", userField.text])
                    }
                }
            }
            SettingsRow {
                rootObj: tab.rootObj
                settingId: "x_wpe_login"
                icon: "󰍂"
                title: tab.st.logged_in ? "Logged in to Steam  󰄬" : "Log in to Steam"
                description: tab.st.logged_in ? "steamcmd remembers your login. If downloads start asking for it again, log in again here"
                           : "Opens a terminal where you type your Steam password and Steam Guard code once. Steam keeps the login; this page never sees your password"
                searchKeywords: "steam login steamcmd guard"
                RowLayout {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    spacing: tab.rootObj.s(8)
                    ActionButton { primary: false; label: tab.checking ? "Checking…" : "Check again"; enabled: !tab.checking && tab.st.user !== ""; onClicked: tab.checkLogin() }
                    ActionButton {
                        label: tab.st.logged_in ? "Log in again" : "Log in"
                        primary: !tab.st.logged_in
                        enabled: tab.st.user !== ""
                        onClicked: Quickshell.execDetached(["kitty", "--title", "Steam login", "sh", "-c",
                            "steamcmd +login \"$1\" +quit; echo; printf 'Finished. Press Enter to close, then click Check again. '; read x", "sh", tab.st.user])
                    }
                }
            }
        }
        Text {
            visible: tab.setupMsg !== ""
            Layout.fillWidth: true; Layout.leftMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            text: (tab.setupBad ? "󰀦  " : "󰄬  ") + tab.setupMsg
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13)
            color: tab.setupBad ? ThemeBackend.red : ThemeBackend.mauve
        }

        // ---- workshop ----
        XSection { rootObj: tab.rootObj; text: "Workshop" }
        Text {
            visible: !tab.st.has_key
            Layout.fillWidth: true; Layout.leftMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            text: "Add your Steam Web API key above to search the Workshop."
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13); color: ThemeBackend.subtext0
        }
        RowLayout {
            visible: tab.st.has_key
            Layout.fillWidth: true
            spacing: tab.rootObj.s(8)
            Field {
                id: qField
                Layout.fillWidth: true
                placeholder: "Search wallpapers…"
                maximumLength: 100
                onAccepted: { tab.query = text; tab.search(false); }
            }
            ActionButton { label: "Search"; onClicked: { tab.query = qField.text; tab.search(false); } }
        }
        SettingsBlob {
            visible: tab.st.has_key
            XDropdownRow {
                rootObj: tab.rootObj
                settingId: "x_wpe_sort"
                icon: "󰒺"; title: "Sort by"; description: "Ignored while searching for words, which sorts by best match"
                searchKeywords: "wallpaper engine sort trending top new"
                labels: ["Trending this week", "Most popular", "Newest", "Most subscribed"]
                values: ["trend", "top", "new", "subs"]
                current: tab.sort
                controlWidth: tab.rootObj.s(220)
                onPicked: v => { tab.sort = v; tab.search(false); }
            }
            XDropdownRow {
                rootObj: tab.rootObj
                settingId: "x_wpe_kind"
                icon: "󰕧"; title: "Kind"; description: "Both are saved as a still picture. Scenes take about 10 seconds each"
                searchKeywords: "wallpaper engine scene video type"
                labels: ["Scenes and videos", "Scenes", "Videos"]
                values: ["all", "scene", "video"]
                current: tab.kind
                controlWidth: tab.rootObj.s(220)
                onPicked: v => { tab.kind = v; tab.search(false); }
            }
        }
        Text {
            visible: tab.st.has_key && (tab.searchError !== "" || tab.searching || (tab.results.length === 0))
            Layout.fillWidth: true; Layout.leftMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            text: tab.searching ? "Searching…" : tab.searchError !== "" ? "󰀦  " + tab.searchError : "Nothing found"
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(13)
            color: tab.searchError !== "" ? ThemeBackend.red : ThemeBackend.subtext0
        }
        Text {
            visible: tab.st.has_key && tab.results.length > 0 && !(tab.st.user !== "" && tab.st.logged_in)
            Layout.fillWidth: true; Layout.leftMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            text: "Add your account name and log in to Steam above to download."
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(12); color: ThemeBackend.subtext0
        }
        GridLayout {
            id: resGrid
            visible: tab.st.has_key && tab.results.length > 0
            Layout.fillWidth: true
            columns: Math.max(2, Math.floor(width / tab.rootObj.s(230)))
            columnSpacing: tab.rootObj.s(10); rowSpacing: tab.rootObj.s(10)
            Repeater {
                model: tab.results
                delegate: Card {
                    required property var modelData
                    Layout.preferredWidth: (resGrid.width - resGrid.columnSpacing * (resGrid.columns - 1)) / resGrid.columns
                    itemId: modelData.id
                    title: modelData.title
                    preview: modelData.preview
                    imported: modelData.imported
                    download: true
                    detail: [modelData.type === "scene" ? "Scene" : modelData.type === "video" ? "Video" : modelData.type,
                             modelData.resolution, tab.fmtSize(modelData.size)].filter(x => x).join("  ·  ")
                }
            }
        }
        ActionButton {
            visible: tab.st.has_key && tab.nextCursor !== "" && tab.results.length > 0
            Layout.alignment: Qt.AlignHCenter
            primary: false
            label: tab.searching ? "Loading…" : "Show more"
            enabled: !tab.searching
            onClicked: tab.search(true)
        }

        // ---- already here ----
        XSection { rootObj: tab.rootObj; text: "Already on this PC"; visible: tab.localItems.length > 0 }
        Text {
            visible: tab.localItems.length > 0
            Layout.fillWidth: true; Layout.leftMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap
            text: "Wallpapers you subscribed to in Wallpaper Engine or downloaded here. Add any of them to the library without downloading again."
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(12); color: ThemeBackend.subtext0
        }
        GridLayout {
            id: locGrid
            visible: tab.localItems.length > 0
            Layout.fillWidth: true
            columns: Math.max(2, Math.floor(width / tab.rootObj.s(230)))
            columnSpacing: tab.rootObj.s(10); rowSpacing: tab.rootObj.s(10)
            Repeater {
                model: tab.localItems
                delegate: Card {
                    required property var modelData
                    Layout.preferredWidth: (locGrid.width - locGrid.columnSpacing * (locGrid.columns - 1)) / locGrid.columns
                    itemId: modelData.id
                    title: modelData.title
                    preview: modelData.preview
                    imported: modelData.imported
                    download: false
                    detail: modelData.type === "scene" ? "Scene" : modelData.type === "video" ? "Video" : modelData.type === "web" ? "Web (may not play on Linux)" : modelData.type
                }
            }
        }

        // ---- options ----
        XSection { rootObj: tab.rootObj; text: "Saving" }
        SettingsBlob {
            XChoiceRow { rootObj: tab.rootObj; be: be; key: "look.wpe_rating"; fallback: "everyone"; labels: ["Everyone", "+ Questionable", "Everything"]; values: ["everyone", "questionable", "all"]; controlWidth: tab.rootObj.s(360); icon: "󰒃"; title: "Content rating"; description: "Which Workshop age ratings show in search"; searchKeywords: "wallpaper engine mature rating filter" }
            XToggleRow { rootObj: tab.rootObj; be: be; key: "look.wpe_downloads"; fallback: true; icon: "󰇚"; title: "Also put in Downloads"; description: "Keep a copy in Downloads/Wallpaper Engine as well as the wallpaper library. It shares the same file on disk, so it takes no extra space"; searchKeywords: "wallpaper engine downloads folder copy" }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: tab.rootObj.s(8)
            ActionButton { primary: false; label: "Open wallpaper library"; onClicked: Quickshell.execDetached(["xdg-open", tab.st.library]) }
            ActionButton { primary: false; label: "Open Downloads folder"; visible: be.hv("look.wpe_downloads", true) !== false; onClicked: Quickshell.execDetached(["sh", "-c", "mkdir -p \"$1\" && xdg-open \"$1\"", "sh", tab.st.downloads]) }
            Item { Layout.fillWidth: true }
        }
        Text {
            Layout.fillWidth: true; Layout.leftMargin: tab.rootObj.s(6); Layout.rightMargin: tab.rootObj.s(6)
            wrapMode: Text.WordWrap; lineHeight: 1.3
            text: "While a scene is being captured, an invisible extra screen exists for a few seconds; nothing appears on yours. Adding a wallpaper again replaces its earlier file (including old videos). Web and application wallpapers mostly don't run on Linux. If you're playing a Steam game, downloading may briefly sign Steam out of the game, so download when you're not playing."
            font.family: ThemeBackend.fontFamily; font.pixelSize: tab.rootObj.s(12); color: ThemeBackend.subtext0
        }
    }
}
