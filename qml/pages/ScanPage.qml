import QtQuick 2.0
import Sailfish.Silica 1.0
import Sailfish.Pickers 1.0

Page {
    id: page

    property string currentDir: "~/.local/bin"
    property var scanResults: []
    property var shownResults: []
    property string searchText: ""

    function rescan() {
        scanResults = backend.scanBin(currentDir)
        refilter()
    }

    function refilter() {
        var q = searchText.toLowerCase()
        var out = []
        for (var i = 0; i < scanResults.length; i++) {
            var item = scanResults[i]
            if (q === "" || item.name.toLowerCase().indexOf(q) >= 0)
                out.push(item)
        }
        shownResults = out
    }

    function unbridgedCount() {
        var n = 0
        for (var i = 0; i < scanResults.length; i++)
            if (!scanResults[i].bridged)
                n++
        return n
    }

    function typeIcon(type) {
        if (type === "ELF binary")
            return "icon-m-document"
        if (type === "python3")
            return "icon-m-browser-javascript"
        return "icon-m-file-note"
    }

    function bridgedStatus(item) {
        if (item.bridged) {
            //: Already bridged (a launcher exists)
            //% "bridged"
            return qsTrId("shortqts-bridged")
        }
        //: Not yet bridged
        //% "tap to bridge"
        return qsTrId("shortqts-tap-to-bridge")
    }

    function bridge(item) {
        var l = backend.newLauncher()
        l.script = item.path
        l.name = item.name.replace(/\.[^.]*$/, "")
        pageStack.push(Qt.resolvedUrl("BuilderPage.qml"), { launcher: l })
    }

    function editBridged(item) {
        var l = backend.launcherByScript(item.path)
        if (l && l.id)
            pageStack.push(Qt.resolvedUrl("BuilderPage.qml"), { launcher: l })
    }

    Component.onCompleted: rescan()

    Component {
        id: folderPickerComponent
        FolderPickerPage {
            onSelectedPathChanged: {
                if (selectedPath !== "") {
                    currentDir = selectedPath
                    rescan()
                }
            }
        }
    }

    SilicaListView {
        id: list
        anchors.fill: parent
        model: shownResults

        PullDownMenu {
            //: Add a custom folder to scan
            //% "Add custom folder"
            MenuItem {
                text: qsTrId("shortqts-add-folder")
                onClicked: pageStack.push(folderPickerComponent)
            }
            //: Rescan
            //% "Rescan"
            MenuItem {
                text: qsTrId("shortqts-rescan")
                onClicked: rescan()
            }
        }

        header: Column {
            width: parent.width

            PageHeader {
                //: Default scan directory
                //% "~/.local/bin"
                title: currentDir === "~/.local/bin" ? qsTrId("shortqts-scan-title") : currentDir
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                //: Scan subtitle: executable and unbridged counts
                //% "%1 executable(s) · %2 unbridged"
                text: qsTrId("shortqts-scan-subtitle").arg(scanResults.length).arg(unbridgedCount())
                color: Theme.secondaryHighlightColor
                font.pixelSize: Theme.fontSizeSmall
                font.italic: true
            }

            SearchField {
                width: parent.width
                //: Filter executables
                //% "Filter executables"
                placeholderText: qsTrId("shortqts-filter-bin")
                onTextChanged: {
                    searchText = text
                    refilter()
                }
            }
        }

        delegate: ListItem {
            id: row
            contentHeight: Theme.itemSizeMedium
            property var item: modelData

            Image {
                id: rowIcon
                x: Theme.horizontalPageMargin
                anchors.verticalCenter: parent.verticalCenter
                source: "image://theme/" + typeIcon(item.type)
                width: Theme.iconSizeMedium
                height: Theme.iconSizeMedium
            }

            Column {
                anchors {
                    left: rowIcon.right
                    leftMargin: Theme.paddingLarge
                    right: statusIcon.left
                    rightMargin: Theme.paddingMedium
                    verticalCenter: parent.verticalCenter
                }
                Label {
                    width: parent.width
                    text: item.name
                    color: row.highlighted ? Theme.highlightColor : Theme.primaryColor
                    truncationMode: TruncationMode.Fade
                }
                Label {
                    width: parent.width
                    //: Scan item summary: type · size · status
                    //% "%1 · %2 · %3"
                    text: qsTrId("shortqts-scan-item")
                              .arg(item.type)
                              .arg(item.size)
                              .arg(bridgedStatus(item))
                    color: row.highlighted ? Theme.secondaryHighlightColor : Theme.secondaryColor
                    font.pixelSize: Theme.fontSizeExtraSmall
                    truncationMode: TruncationMode.Fade
                }
            }

            Image {
                id: statusIcon
                anchors {
                    right: parent.right
                    rightMargin: Theme.horizontalPageMargin
                    verticalCenter: parent.verticalCenter
                }
                source: item.bridged ? "image://theme/icon-m-accept" : "image://theme/icon-m-right"
                width: Theme.iconSizeSmall
                height: Theme.iconSizeSmall
            }

            onClicked: item.bridged ? editBridged(item) : bridge(item)
        }

        VerticalScrollDecorator { }

        ViewPlaceholder {
            enabled: shownResults.length === 0
            //: Empty scan result
            //% "No executables match that filter."
            text: qsTrId("shortqts-scan-empty")
        }
    }
}
