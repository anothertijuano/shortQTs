import QtQuick 2.0
import Sailfish.Silica 1.0

Page {
    id: page

    property var launcher: ({ params: [] })
    property string initialShareValue: ""
    property var values: ({})
    property string log: ""
    property string status: ""

    function splitChoices(param) {
        var s = (param.choices || "").trim()
        if (s === "")
            return []
        var out = []
        var parts = s.split(",")
        for (var i = 0; i < parts.length; i++) {
            var t = parts[i].trim()
            if (t !== "")
                out.push(t)
        }
        return out
    }

    // Reassign the whole `values` object so every bound control re-reads its
    // value. In-place JS-object mutation is not reliably tracked by the
    // binding engine, so we never mutate values directly.
    function updateValue(key, val) {
        var v = {}
        for (var k in values)
            v[k] = values[k]
        v[key] = val
        values = v
    }

    function initialFor(param) {
        if (param.bindShare && initialShareValue !== "")
            return initialShareValue
        if (param.control === "switch")
            return (param.defaultValue === "true" || param.defaultValue === true)
        return param.defaultValue || ""
    }

    function doRun() {
        for (var i = 0; i < launcher.params.length; i++) {
            var p = launcher.params[i]
            if (p.required) {
                var v = values[p.id]
                if (v === undefined || v === "" || v === false) {
                    //: Required field missing notice
                    //% "%1 is required"
                    Notices.show(qsTrId("shortqts-required-missing").arg(p.label))
                    return
                }
            }
        }
        log = ""
        //: Running status
        //% "running…"
        status = qsTrId("shortqts-running")
        backend.run(launcher, values)
    }

    function doClear() {
        log = ""
        //: Idle status
        //% "ready"
        status = qsTrId("shortqts-ready")
    }

    Connections {
        target: backend
        onOutputLine: {
            log += (log === "" ? line : "\n" + line)
        }
        onFinished: {
            //: Exit status
            //% "exit %1"
            status = qsTrId("shortqts-exit").arg(exitCode)
            if (launcher.feedback === "toast") {
                //: Toast on completion
                //% "Finished (exit %1)"
                Notices.show(qsTrId("shortqts-finished-toast").arg(exitCode))
            }
        }
        onFailedToStart: {
            log += (log === "" ? "" : "\n") + message
            //: Idle status
            //% "ready"
            status = qsTrId("shortqts-ready")
        }
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height

        PullDownMenu {
            //: Pulley action to run the launcher
            //% "Run %1"
            MenuItem {
                text: qsTrId("shortqts-run-named").arg(launcher.name)
                onClicked: doRun()
            }
            //: Pulley action to edit the launcher
            //% "Edit launcher"
            MenuItem {
                text: qsTrId("shortqts-edit-launcher")
                onClicked: pageStack.push(Qt.resolvedUrl("BuilderPage.qml"), { launcher: launcher })
            }
            //: Pulley action to clear the log
            //% "Clear terminal log"
            MenuItem {
                text: qsTrId("shortqts-clear-log")
                onClicked: doClear()
            }
        }

        Column {
            id: column
            width: parent.width

            PageHeader {
                title: launcher.name || ""
                description: launcher.script || ""
            }

            Repeater {
                model: launcher.params
                delegate: Column {
                    width: parent.width
                    property var param: modelData
                    property bool isSwitch: param.control === "switch"
                    property bool isChoice: param.control === "combobox"

                    TextSwitch {
                        visible: isSwitch
                        width: parent.width
                        text: param.label || ""
                        description: param.flag || ""
                        checked: values[param.id] === true
                        onCheckedChanged: updateValue(param.id, checked)
                        Component.onCompleted: updateValue(param.id, initialFor(param))
                    }

                    TextField {
                        visible: !isSwitch && !isChoice
                        width: parent.width
                        label: param.label + (param.flag ? " (" + param.flag + ")" : "")
                        placeholderText: param.label || ""
                        text: values[param.id] || ""
                        onTextChanged: updateValue(param.id, text)
                        Component.onCompleted: updateValue(param.id, initialFor(param))
                    }

                    ComboBox {
                        id: choiceCombo
                        visible: isChoice
                        width: parent.width
                        label: param.label || ""
                        description: param.flag || ""
                        menu: ContextMenu {
                            Repeater {
                                model: splitChoices(param)
                                MenuItem { text: modelData; onClicked: choiceCombo.currentIndex = index }
                            }
                        }
                        onCurrentIndexChanged: {
                            var c = splitChoices(param)
                            if (currentIndex >= 0 && currentIndex < c.length)
                                updateValue(param.id, c[currentIndex])
                        }
                        Component.onCompleted: {
                            updateValue(param.id, initialFor(param))
                            currentIndex = splitChoices(param).indexOf(values[param.id])
                        }
                    }
                }
            }

            // ---- run action ---------------------------------------------
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                //: Run the launcher
                //% "Run"
                text: qsTrId("shortqts-run")
                onClicked: doRun()
            }

            // ---- live output -------------------------------------------
            //: Live output header
            //% "Live terminal output"
            SectionHeader { text: qsTrId("shortqts-live-output") }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryHighlightColor
                text: status
            }

            Rectangle {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                height: Math.max(Theme.itemSizeLarge, logLabel.implicitHeight + 2 * Theme.paddingMedium)
                color: Theme.rgba(Theme.highlightBackgroundColor, Theme.highlightBackgroundOpacity * 0.5)
                border.color: Theme.secondaryHighlightColor
                border.width: 1

                Label {
                    id: logLabel
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        margins: Theme.paddingMedium
                    }
                    wrapMode: Text.Wrap
                    font.family: "monospace"
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.primaryColor
                    //: Empty log placeholder
                    //% "No output yet"
                    text: log === "" ? qsTrId("shortqts-log-empty") : log
                }
            }
        }

        VerticalScrollDecorator { }
    }
}
