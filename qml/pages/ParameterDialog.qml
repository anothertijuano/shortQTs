import QtQuick 2.0
import Sailfish.Silica 1.0

// Edits a single input parameter. `param` is a reference into the parent's
// param list; accepting copies the working draft back into it. Removing emits
// `removed(paramId)` and the parent drops the param.
Dialog {
    id: dialog

    property var param
    property var draftParam: ({
        label: "",
        flag: "",
        mode: "flag",
        control: "text",
        choices: "",
        default: "",
        hint: "",
        required: false,
        quote: true,
        bindShare: false
    })

    signal removed(string paramId)

    onOpened: {
        draftParam = JSON.parse(JSON.stringify(param))
        kindCombo.currentIndex = [ "flag", "switch", "positional" ].indexOf(draftParam.mode)
        controlCombo.currentIndex = [ "combobox", "text", "file", "folder", "switch" ].indexOf(draftParam.control)
        updatePreview()
    }

    onAccepted: {
        for (var k in draftParam)
            param[k] = draftParam[k]
    }

    DialogHeader {
        id: header
        //: Accept
        //% "Accept"
        acceptText: qsTrId("shortqts-accept")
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

            //: Section header
            //% "CLI argument"
            SectionHeader { text: qsTrId("shortqts-param-section-cli") }

            TextField {
                width: parent.width
                //: Parameter label field
                //% "Label in launcher UI"
                label: qsTrId("shortqts-param-label")
                //: Parameter label placeholder
                //% "Page profile"
                placeholderText: qsTrId("shortqts-param-label-placeholder")
                text: draftParam.label
                onTextChanged: draftParam.label = text
            }

            TextField {
                width: parent.width
                //: Parameter flag field
                //% "Flag or positional index"
                label: qsTrId("shortqts-param-flag")
                //: Parameter flag placeholder
                //% "-profile"
                placeholderText: qsTrId("shortqts-param-flag-placeholder")
                text: draftParam.flag
                onTextChanged: {
                    draftParam.flag = text
                    updatePreview()
                }
            }

            ComboBox {
                id: kindCombo
                width: parent.width
                //: Argument kind label
                //% "Argument kind"
                label: qsTrId("shortqts-param-kind")
                //: Argument kind hint
                //% "How the argument maps to the command line"
                description: qsTrId("shortqts-param-kind-hint")
                menu: ContextMenu {
                    //% "Named flag"
                    MenuItem { text: qsTrId("shortqts-kind-flag"); onClicked: kindCombo.currentIndex = 0 }
                    //% "Boolean switch"
                    MenuItem { text: qsTrId("shortqts-kind-switch"); onClicked: kindCombo.currentIndex = 1 }
                    //% "Positional ($1)"
                    MenuItem { text: qsTrId("shortqts-kind-positional"); onClicked: kindCombo.currentIndex = 2 }
                }
                onCurrentIndexChanged: {
                    var vals = [ "flag", "switch", "positional" ]
                    if (currentIndex < 0 || currentIndex >= vals.length)
                        return
                    draftParam.mode = vals[currentIndex]
                    if (draftParam.mode === "switch" && draftParam.control !== "switch") {
                        draftParam.control = "switch"
                        controlCombo.currentIndex = 4
                    }
                    updatePreview()
                }
            }

            //: Section header
            //% "Input control"
            SectionHeader { text: qsTrId("shortqts-param-section-control") }

            ComboBox {
                id: controlCombo
                width: parent.width
                //: Control type label
                //% "Control type"
                label: qsTrId("shortqts-param-control")
                //: Control type hint
                //% "The input widget used to collect the value"
                description: qsTrId("shortqts-param-control-hint")
                menu: ContextMenu {
                    //% "ComboBox"
                    MenuItem { text: qsTrId("shortqts-control-combobox"); onClicked: controlCombo.currentIndex = 0 }
                    //% "Text field"
                    MenuItem { text: qsTrId("shortqts-control-text"); onClicked: controlCombo.currentIndex = 1 }
                    //% "File picker"
                    MenuItem { text: qsTrId("shortqts-control-file"); onClicked: controlCombo.currentIndex = 2 }
                    //% "Folder picker"
                    MenuItem { text: qsTrId("shortqts-control-folder"); onClicked: controlCombo.currentIndex = 3 }
                    //% "Switch"
                    MenuItem { text: qsTrId("shortqts-control-switch"); onClicked: controlCombo.currentIndex = 4 }
                }
                onCurrentIndexChanged: {
                    var vals = [ "combobox", "text", "file", "folder", "switch" ]
                    if (currentIndex < 0 || currentIndex >= vals.length)
                        return
                    draftParam.control = vals[currentIndex]
                    if (draftParam.control === "switch")
                        draftParam.mode = "switch"
                    updatePreview()
                }
            }

            TextField {
                visible: draftParam.control === "combobox"
                width: parent.width
                //: Choices field label
                //% "Choices (comma-separated)"
                label: qsTrId("shortqts-param-choices")
                //: Choices placeholder
                //% "a4, kobo, kindle"
                placeholderText: qsTrId("shortqts-param-choices-placeholder")
                text: draftParam.choices
                onTextChanged: draftParam.choices = text
            }

            TextField {
                width: parent.width
                //: Default value label
                //% "Default value"
                label: qsTrId("shortqts-param-default")
                //: Default value placeholder
                //% "a4"
                placeholderText: qsTrId("shortqts-param-default-placeholder")
                text: draftParam.default
                onTextChanged: {
                    draftParam.default = text
                    updatePreview()
                }
            }

            TextField {
                width: parent.width
                //: Helper hint label
                //% "Helper hint"
                label: qsTrId("shortqts-param-hint")
                //: Helper hint placeholder
                //% "Target e-reader page size"
                placeholderText: qsTrId("shortqts-param-hint-placeholder")
                text: draftParam.hint
                onTextChanged: draftParam.hint = text
            }

            //: Section header
            //% "Validation & quoting"
            SectionHeader { text: qsTrId("shortqts-param-section-validation") }

            TextSwitch {
                width: parent.width
                //: Required switch
                //% "Required before running"
                text: qsTrId("shortqts-param-required")
                //: Required switch description
                //% "Optional when left blank"
                description: qsTrId("shortqts-param-required-description")
                checked: draftParam.required
                onCheckedChanged: draftParam.required = checked
            }

            TextSwitch {
                width: parent.width
                //: Quote switch
                //% "Quote value in shell"
                text: qsTrId("shortqts-param-quote")
                //: Quote switch description
                //% "Wraps spaces and URLs safely"
                description: qsTrId("shortqts-param-quote-description")
                checked: draftParam.quote
                onCheckedChanged: {
                    draftParam.quote = checked
                    updatePreview()
                }
            }

            TextSwitch {
                width: parent.width
                //: Bind to share switch
                //% "Bind to Sailfish Share input"
                text: qsTrId("shortqts-param-bindshare")
                //: Bind to share description
                //% "Pre-fill this field when shared from another app"
                description: qsTrId("shortqts-param-bindshare-description")
                checked: draftParam.bindShare
                onCheckedChanged: draftParam.bindShare = checked
            }

            //: Shell preview header
            //% "Shell expansion preview"
            SectionHeader { text: qsTrId("shortqts-param-preview") }

            Label {
                id: previewLabel
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.Wrap
                font.family: "monospace"
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryColor
            }

            RemorseItem {
                width: parent.width
                //: Remove parameter action
                //% "Remove parameter"
                text: qsTrId("shortqts-param-remove")
                onTriggered: {
                    removed(param.id)
                    dialog.reject()
                }
            }
        }

        VerticalScrollDecorator { }
    }

    function updatePreview() {
        var flag = (draftParam.flag || "").trim()
        var def = (draftParam.default || "").trim()
        var quote = draftParam.quote
        var val = quote ? '"' + def + '"' : def
        if (draftParam.mode === "switch")
            previewLabel.text = flag
        else if (draftParam.mode === "positional")
            previewLabel.text = val
        else
            previewLabel.text = (flag + " " + val).trim()
    }
}
