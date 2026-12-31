import QtQuick 2.0
import Sailfish.Silica 1.0

// Edits a single input parameter. `param` is a reference into the parent's
// param list; accepting copies the explicit fields back into it. Removing
// emits `removed(paramId)` and the parent drops the param.
Dialog {
    id: dialog

    property var param

    property string label: ""
    property string flag: ""
    property string mode: "flag"
    property string control: "text"
    property string choices: ""
    property string defaultValue: ""
    property string hint: ""
    property bool required: false
    property bool quote: true
    property bool bindShare: false

    signal removed(string paramId)

    onOpened: {
        label = param.label || ""
        flag = param.flag || ""
        mode = param.mode || "flag"
        control = param.control || "text"
        choices = param.choices || ""
        defaultValue = param.defaultValue || ""
        hint = param.hint || ""
        required = param.required || false
        quote = param.quote !== undefined ? param.quote : true
        bindShare = param.bindShare || false
        kindCombo.currentIndex = [ "flag", "switch", "positional" ].indexOf(mode)
        controlCombo.currentIndex = [ "combobox", "text", "file", "folder", "switch" ].indexOf(control)
    }

    onAccepted: {
        var modes = [ "flag", "switch", "positional" ]
        var controls = [ "combobox", "text", "file", "folder", "switch" ]
        param.label = label
        param.flag = flag
        param.mode = (kindCombo.currentIndex >= 0 && kindCombo.currentIndex < modes.length) ? modes[kindCombo.currentIndex] : "flag"
        param.control = (controlCombo.currentIndex >= 0 && controlCombo.currentIndex < controls.length) ? controls[controlCombo.currentIndex] : "text"
        param.choices = choices
        param.defaultValue = defaultValue
        param.hint = hint
        param.required = required
        param.quote = quote
        param.bindShare = bindShare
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
                //% "e.g. Output format"
                placeholderText: qsTrId("shortqts-param-label-placeholder")
                text: label
                onTextChanged: label = text
            }

            TextField {
                width: parent.width
                //: Parameter flag field
                //% "Flag or positional index"
                label: qsTrId("shortqts-param-flag")
                //: Parameter flag placeholder
                //% "--flag"
                placeholderText: qsTrId("shortqts-param-flag-placeholder")
                text: flag
                onTextChanged: flag = text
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
                    mode = vals[currentIndex]
                    if (mode === "switch" && control !== "switch") {
                        control = "switch"
                        controlCombo.currentIndex = 4
                    }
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
                    control = vals[currentIndex]
                    if (control === "switch")
                        mode = "switch"
                }
            }

            TextField {
                visible: control === "combobox"
                width: parent.width
                //: Choices field label
                //% "Choices (comma-separated)"
                label: qsTrId("shortqts-param-choices")
                //: Choices placeholder
                //% "opt1, opt2, opt3"
                placeholderText: qsTrId("shortqts-param-choices-placeholder")
                text: choices
                onTextChanged: choices = text
            }

            TextField {
                width: parent.width
                //: Default value label
                //% "Default value"
                label: qsTrId("shortqts-param-default")
                //: Default value placeholder
                //% "default"
                placeholderText: qsTrId("shortqts-param-default-placeholder")
                text: defaultValue
                onTextChanged: defaultValue = text
            }

            TextField {
                width: parent.width
                //: Helper hint label
                //% "Helper hint"
                label: qsTrId("shortqts-param-hint")
                //: Helper hint placeholder
                //% "Help text shown to the user"
                placeholderText: qsTrId("shortqts-param-hint-placeholder")
                text: hint
                onTextChanged: hint = text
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
                checked: required
                onCheckedChanged: required = checked
            }

            TextSwitch {
                width: parent.width
                //: Quote switch
                //% "Quote value in shell"
                text: qsTrId("shortqts-param-quote")
                //: Quote switch description
                //% "Wraps spaces and URLs safely"
                description: qsTrId("shortqts-param-quote-description")
                checked: quote
                onCheckedChanged: quote = checked
            }

            TextSwitch {
                width: parent.width
                //: Bind to share switch
                //% "Bind to Sailfish Share input"
                text: qsTrId("shortqts-param-bindshare")
                //: Bind to share description
                //% "Pre-fill this field when shared from another app"
                description: qsTrId("shortqts-param-bindshare-description")
                checked: bindShare
                onCheckedChanged: bindShare = checked
            }

            //: Shell preview header
            //% "Shell expansion preview"
            SectionHeader { text: qsTrId("shortqts-param-preview") }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.Wrap
                font.family: "monospace"
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryColor
                text: {
                    var f = flag.trim()
                    var d = defaultValue.trim()
                    var v = quote ? '"' + d + '"' : d
                    if (mode === "switch")
                        return f
                    if (mode === "positional")
                        return v
                    return (f + " " + v).trim()
                }
            }

            BackgroundItem {
                width: parent.width
                contentHeight: Theme.itemSizeSmall
                onClicked: {
                    removed(param.id)
                    dialog.reject()
                }

                Label {
                    anchors.centerIn: parent
                    //: Remove parameter action
                    //% "Remove parameter"
                    text: qsTrId("shortqts-param-remove")
                    color: Theme.errorColor
                }
            }
        }

        VerticalScrollDecorator { }
    }
}
