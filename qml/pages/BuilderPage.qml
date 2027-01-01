import QtQuick 2.0
import Sailfish.Silica 1.0
import Sailfish.Pickers 1.0
import "../components"

Dialog {
    id: dialog

    property var launcher            // null for new, a map for edit

    // Explicit fields. QML tracks these bindings correctly, unlike mutations
    // of a nested JS object (which is what made Save/Parse/Share appear broken).
    property string launcherId: ""
    property string name: ""
    property string script: ""
    property string icon: "icon-m-document"
    property string iconColor: "#006973"
    property bool share: false
    property string mimeTypes: "text/plain"
    property string feedback: "terminal"
    property var params: []
    property string parseStatus: ""

    canAccept: name.trim() !== "" && script.trim() !== ""

    onOpened: {
        if (launcher && launcher.id) {
            launcherId = launcher.id
            name = launcher.name || ""
            script = launcher.script || ""
            icon = launcher.icon || "icon-m-document"
            iconColor = launcher.iconColor || "#006973"
            share = launcher.share || false
            mimeTypes = launcher.mimeTypes || "text/plain"
            feedback = launcher.feedback || "terminal"
            params = launcher.params || []
        } else {
            var fresh = backend.newLauncher()
            launcherId = fresh.id
            name = ""
            script = ""
            icon = fresh.icon
            iconColor = fresh.iconColor || "#006973"
            share = false
            mimeTypes = "text/plain"
            feedback = "terminal"
            params = []
        }
        parseStatus = ""
        feedbackCombo.currentIndex = [ "terminal", "toast", "silent" ].indexOf(feedback)
        refreshPreview()
    }

    onAccepted: {
        backend.saveLauncher({
            id: launcherId,
            name: name,
            script: script,
            icon: icon,
            iconColor: iconColor,
            share: share,
            mimeTypes: mimeTypes,
            feedback: feedback,
            params: params
        })
    }

    DialogHeader {
        id: header
        //: Save
        //% "Save"
        acceptText: qsTrId("shortqts-save")
        //: Cancel
        //% "Cancel"
        cancelText: qsTrId("shortqts-cancel")
    }

    SilicaFlickable {
        anchors {
            top: header.bottom
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        contentHeight: column.height

        Column {
            id: column
            width: parent.width

            // ---- Section 1: identity -----------------------------------
            //: Section header
            //% "Script & .desktop entry"
            SectionHeader { text: qsTrId("shortqts-section-identity") }

            // Executable path + browse
            Row {
                width: parent.width
                x: Theme.horizontalPageMargin
                spacing: Theme.paddingMedium

                TextField {
                    id: scriptField
                    width: parent.width - 2 * Theme.horizontalPageMargin - Theme.iconSizeMedium - Theme.paddingMedium
                    //: Executable path field label
                    //% "Executable path"
                    label: qsTrId("shortqts-field-script")
                    //: Executable path placeholder
                    //% "~/.local/bin/my-tool"
                    placeholderText: qsTrId("shortqts-field-script-placeholder")
                    text: script
                    onTextChanged: {
                        script = text
                        refreshPreview()
                    }
                    EnterKey.onClicked: nameField.focus = true
                }

                IconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    icon.source: "image://theme/icon-m-file-folder"
                    onClicked: pageStack.push(filePickerComponent)
                }
            }

            // Icon + app name
            Row {
                width: parent.width
                x: Theme.horizontalPageMargin
                spacing: Theme.paddingLarge

                BackgroundItem {
                    width: Theme.iconSizeLauncher
                    height: Theme.iconSizeLauncher
                    onClicked: pickIcon()

                    Rectangle {
                        anchors.centerIn: parent
                        width: Theme.iconSizeLauncher
                        height: Theme.iconSizeLauncher
                        color: isGlyph() ? iconColor : "transparent"
                        radius: isGlyph() ? width / 3 : 0

                        Image {
                            anchors.centerIn: parent
                            source: iconSource()
                            width: Theme.iconSizeLauncher
                            height: Theme.iconSizeLauncher
                        }
                    }
                }

                Column {
                    width: parent.width - Theme.iconSizeLauncher - Theme.paddingLarge - 2 * Theme.horizontalPageMargin
                    spacing: Theme.paddingSmall

                    TextField {
                        id: nameField
                        width: parent.width
                        //: App grid name field label
                        //% "App grid name (.desktop)"
                        label: qsTrId("shortqts-field-name")
                        //: App grid name placeholder
                        //% "my-tool"
                        placeholderText: qsTrId("shortqts-field-name-placeholder")
                        text: name
                        onTextChanged: name = text
                    }

                    BackgroundItem {
                        width: parent.width
                        contentHeight: Theme.itemSizeSmall
                        onClicked: pageStack.push(iconImagePickerComponent)

                        Label {
                            anchors {
                                left: parent.left
                                verticalCenter: parent.verticalCenter
                            }
                            //: Browse for a custom icon image
                            //% "Use custom icon image…"
                            text: qsTrId("shortqts-custom-icon")
                            font.pixelSize: Theme.fontSizeExtraSmall
                            color: parent.highlighted ? Theme.highlightColor : Theme.secondaryColor
                        }
                    }
                }
            }

            // Parse --help
            BackgroundItem {
                width: parent.width
                contentHeight: Theme.itemSizeSmall
                onClicked: backend.parseHelp(script)

                Row {
                    anchors {
                        left: parent.left
                        leftMargin: Theme.horizontalPageMargin
                        verticalCenter: parent.verticalCenter
                    }
                    spacing: Theme.paddingMedium
                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        source: "image://theme/icon-m-browser-javascript"
                        width: Theme.iconSizeSmall
                        height: Theme.iconSizeSmall
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        //: Action to parse --help
                        //% "Parse --help"
                        text: qsTrId("shortqts-parse-help")
                        color: parent.parent.highlighted ? Theme.highlightColor : Theme.primaryColor
                    }
                }
            }

            Label {
                visible: parseStatus !== ""
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeExtraSmall
                font.italic: true
                color: Theme.secondaryHighlightColor
                text: parseStatus
            }

            // ---- Section 2: input fields --------------------------------
            //: Section header
            //% "Input UI fields"
            SectionHeader { text: qsTrId("shortqts-section-inputs") }

            Label {
                visible: params.length === 0
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.Wrap
                color: Theme.secondaryHighlightColor
                font.pixelSize: Theme.fontSizeExtraSmall
                //: Empty state for the fields list
                //% "No flags or arguments mapped yet"
                text: qsTrId("shortqts-fields-empty")
            }

            Label {
                visible: params.length === 0
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.Wrap
                color: Theme.secondaryHighlightColor
                font.pixelSize: Theme.fontSizeExtraSmall
                //: Hint to parse --help or add a field manually
                //% "Select a script above to auto-parse --help, or add fields manually below."
                text: qsTrId("shortqts-fields-empty-hint")
            }

            Repeater {
                model: params
                delegate: ListItem {
                    id: paramRow
                    contentHeight: Theme.itemSizeMedium
                    property var param: modelData

                    Column {
                        anchors {
                            left: parent.left
                            leftMargin: Theme.horizontalPageMargin
                            right: parent.right
                            rightMargin: Theme.horizontalPageMargin
                            verticalCenter: parent.verticalCenter
                        }
                        Label {
                            width: parent.width
                            //: Untitled parameter fallback
                            //% "Untitled"
                            text: (param.label || "").length ? param.label : qsTrId("shortqts-untitled-param")
                            color: paramRow.highlighted ? Theme.highlightColor : Theme.primaryColor
                            truncationMode: TruncationMode.Fade
                        }
                        Label {
                            width: parent.width
                            //: Param summary: flag · control
                            //% "%1 · %2"
                            text: qsTrId("shortqts-param-summary").arg(param.flag).arg(param.control)
                            color: paramRow.highlighted ? Theme.secondaryHighlightColor : Theme.secondaryColor
                            font.pixelSize: Theme.fontSizeExtraSmall
                            truncationMode: TruncationMode.Fade
                        }
                    }

                    onClicked: editParam(param)

                    menu: ContextMenu {
                        MenuItem {
                            //: Edit parameter
                            //% "Edit"
                            text: qsTrId("shortqts-edit")
                            onClicked: editParam(param)
                        }
                        MenuItem {
                            //: Move parameter up
                            //% "Move up"
                            text: qsTrId("shortqts-move-up")
                            onClicked: moveParam(param, -1)
                        }
                        MenuItem {
                            //: Move parameter down
                            //% "Move down"
                            text: qsTrId("shortqts-move-down")
                            onClicked: moveParam(param, 1)
                        }
                        MenuItem {
                            //: Remove parameter
                            //% "Remove"
                            text: qsTrId("shortqts-remove")
                            onClicked: removeParam(param)
                        }
                    }
                }
            }

            BackgroundItem {
                width: parent.width
                contentHeight: Theme.itemSizeSmall
                onClicked: addParam()

                Row {
                    anchors {
                        left: parent.left
                        leftMargin: Theme.horizontalPageMargin
                        verticalCenter: parent.verticalCenter
                    }
                    spacing: Theme.paddingMedium
                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        source: "image://theme/icon-m-add"
                        width: Theme.iconSizeSmall
                        height: Theme.iconSizeSmall
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        //: Action to add a flag/argument
                        //% "Add flag or argument"
                        text: qsTrId("shortqts-add-param")
                        color: parent.parent.highlighted ? Theme.highlightColor : Theme.primaryColor
                    }
                }
            }

            // ---- Section 3: Sailfish integration ------------------------
            //: Section header
            //% "Sailfish integration"
            SectionHeader { text: qsTrId("shortqts-section-integration") }

            TextSwitch {
                width: parent.width
                //: Share target switch
                //% "Appear in Share menu"
                text: qsTrId("shortqts-share")
                //: Share target description
                //% "Register this launcher as a share/open-with target"
                description: qsTrId("shortqts-share-description")
                checked: share
                onCheckedChanged: share = checked
            }

            ValueButton {
                visible: share
                width: parent.width
                //: MIME types label
                //% "MIME types"
                label: qsTrId("shortqts-field-mime")
                //: No MIME types selected
                //% "None"
                value: mimeTypes === "" ? qsTrId("shortqts-none") : mimeTypes
                onClicked: pickMimes()
            }

            ComboBox {
                id: feedbackCombo
                width: parent.width
                //: Run feedback label
                //% "Run feedback"
                label: qsTrId("shortqts-feedback")
                //: Run feedback hint
                //% "Choose how the script reports completion"
                description: qsTrId("shortqts-feedback-hint")
                menu: ContextMenu {
                    //% "Live terminal output"
                    MenuItem { text: qsTrId("shortqts-feedback-terminal"); onClicked: feedbackCombo.currentIndex = 0 }
                    //% "Toast notification"
                    MenuItem { text: qsTrId("shortqts-feedback-toast"); onClicked: feedbackCombo.currentIndex = 1 }
                    //% "Silent"
                    MenuItem { text: qsTrId("shortqts-feedback-silent"); onClicked: feedbackCombo.currentIndex = 2 }
                }
                onCurrentIndexChanged: {
                    var vals = [ "terminal", "toast", "silent" ]
                    if (currentIndex >= 0 && currentIndex < vals.length)
                        feedback = vals[currentIndex]
                }
            }

            // ---- Command preview ----------------------------------------
            //: Command preview label
            //% "Generated command"
            SectionHeader { text: qsTrId("shortqts-preview") }

            Label {
                id: previewLabel
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.Wrap
                font.family: "monospace"
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryColor
                //: Command preview empty state
                //% "Select an executable path to preview the command"
                text: script.trim() === "" ? qsTrId("shortqts-preview-empty") : backend.previewCommand(buildDraft(), defaultValues())
            }
        }

        VerticalScrollDecorator { }
    }

    // ---- helpers --------------------------------------------------------

    function iconSource() {
        if (icon.indexOf("/") >= 0 || icon.indexOf(".") >= 0)
            return "file://" + icon
        return "image://theme/" + icon
    }

    function isGlyph() {
        return icon.indexOf("/icons/glyphs/") >= 0
    }

    function buildDraft() {
        return {
            id: launcherId,
            name: name,
            script: script,
            icon: icon,
            iconColor: iconColor,
            share: share,
            mimeTypes: mimeTypes,
            feedback: feedback,
            params: params
        }
    }

    function defaultValues() {
        var v = {}
        for (var i = 0; i < params.length; i++) {
            var p = params[i]
            v[p.id] = (p.control === "switch")
                        ? (p.defaultValue === "true" || p.defaultValue === true)
                        : (p.defaultValue || "")
        }
        return v
    }

    function refreshPreview() {
        previewLabel.text = script.trim() === "" ? qsTrId("shortqts-preview-empty")
                                                : backend.previewCommand(buildDraft(), defaultValues())
    }

    function addParam() {
        var arr = params.slice()
        arr.push(backend.newParam())
        params = arr
        refreshPreview()
    }

    function removeParam(param) {
        var arr = []
        for (var i = 0; i < params.length; i++) {
            if (params[i].id !== param.id)
                arr.push(params[i])
        }
        params = arr
        refreshPreview()
    }

    Component {
        id: paramDialogComponent
        ParameterDialog { }
    }

    function editParam(param) {
        var d = paramDialogComponent.createObject(dialog)
        d.param = param
        d.accepted.connect(function() {
            var arr = []
            for (var i = 0; i < params.length; i++) {
                arr.push(params[i].id === param.id ? d.result : params[i])
            }
            params = arr
            refreshPreview()
            d.destroy()
        })
        d.rejected.connect(function() { d.destroy() })
        d.open()
    }

    function moveParam(param, delta) {
        var idx = -1
        for (var i = 0; i < params.length; i++) {
            if (params[i].id === param.id) {
                idx = i
                break
            }
        }
        if (idx < 0)
            return
        var newIdx = idx + delta
        if (newIdx < 0 || newIdx >= params.length)
            return
        var arr = params.slice()
        var tmp = arr[idx]
        arr[idx] = arr[newIdx]
        arr[newIdx] = tmp
        params = arr
        refreshPreview()
    }

    Component {
        id: iconPickerComponent
        IconPickerDialog { }
    }

    function pickIcon() {
        var d = iconPickerComponent.createObject(dialog)
        d.initial = icon
        d.initialColor = iconColor
        d.accepted.connect(function() {
            icon = d.result
            iconColor = d.color
        })
        d.open()
    }

    Component {
        id: mimePickerComponent
        MimePickerDialog { }
    }

    function pickMimes() {
        var d = mimePickerComponent.createObject(dialog)
        d.initial = mimeTypes
        d.accepted.connect(function() {
            mimeTypes = d.result
        })
        d.open()
    }

    Component {
        id: filePickerComponent
        FilePickerPage {
            nameFilters: [ '*' ]
            onSelectedContentPropertiesChanged: {
                var p = selectedContentProperties
                if (p && p.filePath) {
                    script = p.filePath
                    refreshPreview()
                }
            }
        }
    }

    Component {
        id: iconImagePickerComponent
        FilePickerPage {
            nameFilters: [ '*.png', '*.svg', '*.jpg', '*.jpeg', '*' ]
            onSelectedContentPropertiesChanged: {
                var p = selectedContentProperties
                if (p && p.filePath) {
                    icon = p.filePath
                }
            }
        }
    }

    Connections {
        target: backend
        onHelpParsed: {
            // NB: `script` and `params` here are the signal arguments, which
            // shadow the same-named page properties.
            if (script === dialog.script) {
                dialog.params = params
                //: Parse result message
                //% "Parsed %1 arg(s) from --help"
                parseStatus = qsTrId("shortqts-parse-result").arg(params.length)
                refreshPreview()
            }
        }
    }
}
