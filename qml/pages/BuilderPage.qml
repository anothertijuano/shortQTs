import QtQuick 2.0
import Sailfish.Silica 1.0
import "../components"

Dialog {
    id: dialog

    property var launcher            // null for new, a map for edit
    property var draft: ({
        name: "",
        script: "",
        icon: "icon-m-document",
        share: false,
        mimeTypes: "text/plain",
        feedback: "terminal",
        params: []
    })
    property string parseStatus: ""

    canAccept: draft.name.trim() !== "" && draft.script.trim() !== ""

    onOpened: {
        draft = launcher && launcher.id ? JSON.parse(JSON.stringify(launcher))
                                        : backend.newLauncher()
        parseStatus = ""
        feedbackCombo.currentIndex = [ "terminal", "toast", "silent" ].indexOf(draft.feedback)
    }

    onAccepted: backend.saveLauncher(draft)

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

            TextField {
                width: parent.width
                //: Executable path field label
                //% "Executable path"
                label: qsTrId("shortqts-field-script")
                //: Executable path placeholder
                //% "~/.local/bin/my-tool"
                placeholderText: qsTrId("shortqts-field-script-placeholder")
                text: draft.script
                onTextChanged: draft.script = text
                EnterKey.onClicked: nameField.focus = true
            }

            Row {
                width: parent.width
                x: Theme.horizontalPageMargin
                spacing: Theme.paddingLarge

                // Icon picker
                BackgroundItem {
                    width: Theme.iconSizeLauncher
                    height: Theme.iconSizeLauncher
                    onClicked: pickIcon()

                    Image {
                        anchors.centerIn: parent
                        source: "image://theme/" + (draft.icon || "icon-m-document")
                        width: Theme.iconSizeLauncher
                        height: Theme.iconSizeLauncher
                    }
                }

                TextField {
                    id: nameField
                    width: parent.width - Theme.iconSizeLauncher - Theme.paddingLarge - 2 * Theme.horizontalPageMargin
                    //: App grid name field label
                    //% "App grid name (.desktop)"
                    label: qsTrId("shortqts-field-name")
                    //: App grid name placeholder
                    //% "x2epub"
                    placeholderText: qsTrId("shortqts-field-name-placeholder")
                    text: draft.name
                    onTextChanged: draft.name = text
                }
            }

            // Parse --help
            BackgroundItem {
                width: parent.width
                contentHeight: Theme.itemSizeSmall
                onClicked: backend.parseHelp(draft.script)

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

            Repeater {
                model: draft.params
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
                checked: draft.share
                onCheckedChanged: draft.share = checked
            }

            TextField {
                visible: draft.share
                width: parent.width
                //: MIME types field label
                //% "MIME types"
                label: qsTrId("shortqts-field-mime")
                //: MIME types placeholder
                //% "text/markdown, text/html, x-scheme-handler/http"
                placeholderText: qsTrId("shortqts-field-mime-placeholder")
                text: draft.mimeTypes || ""
                onTextChanged: draft.mimeTypes = text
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
                        draft.feedback = vals[currentIndex]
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
                text: backend.previewCommand(draft, defaultValues())
            }
        }

        VerticalScrollDecorator { }
    }

    // ---- helpers --------------------------------------------------------

    function defaultValues() {
        var v = {}
        for (var i = 0; i < draft.params.length; i++) {
            var p = draft.params[i]
            v[p.id] = (p.control === "switch")
                        ? (p.default === "true" || p.default === true)
                        : (p.default || "")
        }
        return v
    }

    function refreshPreview() {
        previewLabel.text = backend.previewCommand(draft, defaultValues())
    }

    function addParam() {
        var arr = draft.params.slice()
        arr.push(backend.newParam())
        draft.params = arr
        refreshPreview()
    }

    Component {
        id: paramDialogComponent
        ParameterDialog { }
    }

    function editParam(param) {
        var d = paramDialogComponent.createObject(dialog)
        d.param = param
        d.removed.connect(function(id) {
            var arr = []
            for (var i = 0; i < draft.params.length; i++)
                if (draft.params[i].id !== id)
                    arr.push(draft.params[i])
            draft.params = arr
            refreshPreview()
        })
        d.accepted.connect(refreshPreview)
        d.open()
    }

    Component {
        id: iconPickerComponent
        IconPickerDialog { }
    }

    function pickIcon() {
        var d = iconPickerComponent.createObject(dialog)
        d.accepted.connect(function() {
            draft.icon = d.result
        })
        d.open()
    }

    Connections {
        target: backend
        onHelpParsed: {
            if (script === draft.script) {
                draft.params = params
                //: Parse result message
                //% "Parsed %1 arg(s) from --help"
                parseStatus = qsTrId("shortqts-parse-result").arg(params.length)
                refreshPreview()
            }
        }
    }
}
