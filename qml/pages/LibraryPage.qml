import QtQuick 2.0
import Sailfish.Silica 1.0
import "../components"

Page {
    id: page

    property var shownLaunchers: []
    property string searchText: ""

    function refilter() {
        var q = searchText.toLowerCase()
        var out = []
        var all = backend.launchers
        for (var i = 0; i < all.length; i++) {
            var l = all[i]
            if (q === "" || (l.name + " " + l.script).toLowerCase().indexOf(q) >= 0) {
                out.push(l)
            }
        }
        shownLaunchers = out
    }

    function openRun(launcher) {
        pageStack.push(Qt.resolvedUrl("RunPage.qml"), { launcher: launcher, initialShareValue: "" })
    }

    function openEdit(launcher) {
        pageStack.push(Qt.resolvedUrl("BuilderPage.qml"), { launcher: launcher })
    }

    Connections {
        target: backend
        onLaunchersChanged: refilter()
    }

    Component.onCompleted: refilter()

    RemorsePopup {
        id: remorsePopup
    }

    SilicaListView {
        id: list
        anchors.fill: parent
        model: shownLaunchers

        PullDownMenu {
            //: Pulley action to create a launcher
            //% "New launcher"
            MenuItem {
                text: qsTrId("shortqts-new-launcher")
                onClicked: pageStack.push(Qt.resolvedUrl("BuilderPage.qml"), { launcher: null })
            }

            //: Pulley action to scan ~/.local/bin
            //% "Scan ~/.local/bin"
            MenuItem {
                text: qsTrId("shortqts-scan-bin")
                onClicked: pageStack.push(Qt.resolvedUrl("ScanPage.qml"))
            }
        }

        header: Column {
            width: parent.width

            PageHeader {
                //: Main page title
                //% "ShortQTs"
                title: qsTrId("shortqts-title")
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                //: Subtitle with script dir and launcher count
                //% "~/.local/bin · %1 launcher(s)"
                text: qsTrId("shortqts-subtitle").arg(backend.launchers.length)
                color: Theme.secondaryHighlightColor
                font.pixelSize: Theme.fontSizeSmall
                font.italic: true
            }

            SearchField {
                width: parent.width
                //: Search placeholder
                //% "Filter scripts or MIME types"
                placeholderText: qsTrId("shortqts-search-placeholder")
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

            Rectangle {
                id: rowIcon
                x: Theme.horizontalPageMargin
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.iconSizeMedium
                height: Theme.iconSizeMedium
                color: item.icon.indexOf("/icons/glyphs/") >= 0 ? (item.iconColor || "#006973") : "transparent"
                radius: item.icon.indexOf("/icons/glyphs/") >= 0 ? width / 3 : 0

                Image {
                    anchors.fill: parent
                    source: item.icon.indexOf("/") >= 0 ? "file://" + item.icon : "image://theme/" + item.icon
                }
            }

            Column {
                anchors {
                    left: rowIcon.right
                    leftMargin: Theme.paddingLarge
                    right: rowShare.left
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
                    //: Launcher summary: script · feedback · arg count
                    //% "%1 · %2 · %3 arg(s)"
                    text: qsTrId("shortqts-launcher-summary")
                              .arg(item.script).arg(item.feedback).arg(item.params.length)
                    color: row.highlighted ? Theme.secondaryHighlightColor : Theme.secondaryColor
                    font.pixelSize: Theme.fontSizeExtraSmall
                    truncationMode: TruncationMode.Fade
                }
            }

            Image {
                id: rowShare
                visible: item.share
                anchors {
                    right: parent.right
                    rightMargin: Theme.horizontalPageMargin
                    verticalCenter: parent.verticalCenter
                }
                source: "image://theme/icon-m-share"
                width: Theme.iconSizeSmall
                height: Theme.iconSizeSmall
            }

            onClicked: openRun(item)

            menu: ContextMenu {
                //: Context action to run a launcher
                //% "Run"
                MenuItem {
                    text: qsTrId("shortqts-run")
                    onClicked: openRun(item)
                }
                //: Context action to edit a launcher
                //% "Edit"
                MenuItem {
                    text: qsTrId("shortqts-edit")
                    onClicked: openEdit(item)
                }
                //: Context action to delete a launcher
                //% "Delete"
                MenuItem {
                    text: qsTrId("shortqts-delete")
                    onClicked: remorsePopup.execute(
                                   //% "Deleting"
                                   qsTrId("shortqts-deleting"),
                                   function() { backend.deleteLauncher(item.id) })
                }
            }
        }

        VerticalScrollDecorator { }

        ViewPlaceholder {
            enabled: shownLaunchers.length === 0
            //: Empty state title
            //% "No launchers yet"
            text: qsTrId("shortqts-empty")
            //: Empty state hint
            //% "Pull down to create a launcher or scan ~/.local/bin for scripts"
            hintText: qsTrId("shortqts-empty-hint")
        }
    }
}
