import QtQuick 2.0
import Sailfish.Silica 1.0

// Multi-select dialog over the device's MIME types (and common URL schemes).
// `initial` is a comma/space-separated string of already-selected types;
// accepting sets `result` to the comma-separated selection.
Dialog {
    id: dialog

    property string initial: ""
    property string result: ""
    property var selected: ({})
    property var shownMimes: []

    function parse(s) {
        var m = {}
        var parts = (s || "").split(/[,;\s]+/)
        for (var i = 0; i < parts.length; i++) {
            var t = parts[i].trim()
            if (t !== "")
                m[t] = true
        }
        return m
    }

    function refilter() {
        var q = searchField.text.toLowerCase()
        var out = []
        var all = backend.mimeChoices()
        for (var i = 0; i < all.length; i++) {
            if (q === "" || all[i].toLowerCase().indexOf(q) >= 0)
                out.push(all[i])
        }
        shownMimes = out
    }

    function toggle(type) {
        var s = {}
        for (var k in selected)
            s[k] = selected[k]
        s[type] = !selected[type]
        selected = s
    }

    function clearAll() {
        selected = {}
    }

    onOpened: {
        selected = parse(initial)
        refilter()
    }

    onAccepted: {
        var arr = []
        for (var k in selected)
            if (selected[k])
                arr.push(k)
        result = arr.join(", ")
    }

    //: Accept
    //% "Accept"
    DialogHeader {
        id: header
        acceptText: qsTrId("shortqts-accept")
        //: Cancel
        //% "Cancel"
        cancelText: qsTrId("shortqts-cancel")
    }

    Column {
        anchors {
            top: header.bottom
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }

        SearchField {
            id: searchField
            width: parent.width
            //: Filter MIME types
            //% "Filter MIME types"
            placeholderText: qsTrId("shortqts-filter-mime")
            onTextChanged: refilter()
        }

        SilicaListView {
            id: list
            width: parent.width
            height: parent.height - searchField.height
            model: shownMimes
            clip: true

            PullDownMenu {
                //: Clear the MIME selection
                //% "Clear selection"
                MenuItem {
                    text: qsTrId("shortqts-clear-mime")
                    onClicked: clearAll()
                }
            }

            delegate: ListItem {
                id: row
                contentHeight: Theme.itemSizeSmall
                property string mime: modelData
                property bool checked: selected[mime] === true

                Label {
                    anchors {
                        left: parent.left
                        leftMargin: Theme.horizontalPageMargin
                        right: checkIcon.left
                        rightMargin: Theme.paddingMedium
                        verticalCenter: parent.verticalCenter
                    }
                    text: mime
                    color: row.highlighted ? Theme.highlightColor : Theme.primaryColor
                    truncationMode: TruncationMode.Fade
                }

                Image {
                    id: checkIcon
                    visible: checked
                    anchors {
                        right: parent.right
                        rightMargin: Theme.horizontalPageMargin
                        verticalCenter: parent.verticalCenter
                    }
                    source: "image://theme/icon-m-accept"
                    width: Theme.iconSizeSmall
                    height: Theme.iconSizeSmall
                }

                onClicked: toggle(mime)
            }

            VerticalScrollDecorator { }

            ViewPlaceholder {
                enabled: shownMimes.length === 0
                //: No matching MIME types
                //% "No matching types"
                text: qsTrId("shortqts-no-mime")
            }
        }
    }
}
