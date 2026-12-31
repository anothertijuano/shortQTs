import QtQuick 2.0
import Sailfish.Silica 1.0

Page {
    id: page

    property var scanResults: []

    function rescan() {
        scanResults = backend.scanBin()
    }

    function createFrom(item) {
        var l = backend.newLauncher()
        l.script = item.path
        l.name = item.name.replace(/\.[^.]*$/, "")
        pageStack.push(Qt.resolvedUrl("BuilderPage.qml"), { launcher: l })
    }

    Component.onCompleted: rescan()

    SilicaListView {
        anchors.fill: parent

        PullDownMenu {
            //: Rescan action
            //% "Rescan"
            MenuItem {
                text: qsTrId("shortqts-rescan")
                onClicked: rescan()
            }
        }

        //: Scan page title
        //% "~/.local/bin"
        PageHeader { title: qsTrId("shortqts-scan-title") }

        model: scanResults

        delegate: ListItem {
            id: row
            contentHeight: Theme.itemSizeSmall
            property var item: modelData

            Label {
                x: Theme.horizontalPageMargin
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 2 * Theme.horizontalPageMargin
                text: item.name
                color: row.highlighted ? Theme.highlightColor : Theme.primaryColor
                truncationMode: TruncationMode.Fade
            }

            onClicked: createFrom(item)
        }

        VerticalScrollDecorator { }

        ViewPlaceholder {
            enabled: scanResults.length === 0
            //: Empty scan result
            //% "No executables found in ~/.local/bin"
            text: qsTrId("shortqts-scan-empty")
        }
    }
}
