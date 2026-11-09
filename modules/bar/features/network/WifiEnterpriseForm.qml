import QtQuick
import "../../../../components" as Components

// Login for WPA-Enterprise networks such as eduroam. Username and password are
// usually all it takes; the rest hides under Advanced. Holds the password only
// until it is submitted or cancelled.
Rectangle {
    id: rootWifiEnterpriseForm

    required property QtObject theme
    property string networkName: ""
    property bool busy: false
    property string eap: "PEAP"
    property string phase2: "MSCHAPv2"
    property bool advanced: false
    property bool showPassword: false
    readonly property QtObject nt: theme.modules.bar.network
    readonly property QtObject tokens: theme.modules.qyui
    readonly property bool serverChecked: domainField.value.trim().length > 0 || caField.value.trim().length > 0
    readonly property bool canSubmit: !busy && userField.value.trim().length > 0 && passwordField.value.length > 0

    signal submitted(var form)
    signal cancelled

    component LabeledField: Row {
        id: labeledField

        property string label: ""
        property string placeholder: ""
        property bool secret: false
        property alias value: input.text

        function focusField() {
            input.forceActiveFocus();
        }

        width: parent ? parent.width : 0
        height: rootWifiEnterpriseForm.nt.inputHeight
        spacing: 8

        Text {
            width: rootWifiEnterpriseForm.nt.inputLabelWidth
            anchors.verticalCenter: parent.verticalCenter
            text: labeledField.label
            color: rootWifiEnterpriseForm.nt.secondaryTextColor
            font.pixelSize: rootWifiEnterpriseForm.nt.bodyPixelSize
        }

        Rectangle {
            width: parent.width - rootWifiEnterpriseForm.nt.inputLabelWidth - parent.spacing
            height: parent.height
            radius: rootWifiEnterpriseForm.nt.actionRadius
            color: rootWifiEnterpriseForm.nt.panelBackgroundColor
            border.width: 1
            border.color: input.activeFocus ? rootWifiEnterpriseForm.nt.activeColor : rootWifiEnterpriseForm.nt.borderColor

            TextInput {
                id: input

                anchors {
                    fill: parent
                    leftMargin: 10
                    rightMargin: 10
                }
                verticalAlignment: TextInput.AlignVCenter
                echoMode: labeledField.secret && !rootWifiEnterpriseForm.showPassword ? TextInput.Password : TextInput.Normal
                color: rootWifiEnterpriseForm.nt.primaryTextColor
                selectionColor: rootWifiEnterpriseForm.nt.activeColor
                font.pixelSize: rootWifiEnterpriseForm.nt.bodyPixelSize
                clip: true
                onAccepted: rootWifiEnterpriseForm.submit()
            }

            Text {
                anchors {
                    left: parent.left
                    leftMargin: 10
                    verticalCenter: parent.verticalCenter
                }
                visible: input.text.length === 0 && !input.activeFocus
                text: labeledField.placeholder
                color: rootWifiEnterpriseForm.nt.secondaryTextColor
                font.pixelSize: rootWifiEnterpriseForm.nt.bodyPixelSize
            }
        }
    }

    function begin() {
        reset();
        userField.focusField();
    }

    function reset() {
        userField.value = "";
        passwordField.value = "";
        anonymousField.value = "";
        domainField.value = "";
        caField.value = "";
        eap = "PEAP";
        phase2 = "MSCHAPv2";
        advanced = false;
        showPassword = false;
    }

    function submit() {
        if (!canSubmit)
            return;

        const form = {
            eap: eap.toLowerCase(),
            // PEAP here always means MSCHAPv2; PAP only makes sense inside TTLS.
            phase2: eap === "TTLS" ? phase2.toLowerCase() : "mschapv2",
            identity: userField.value.trim(),
            password: passwordField.value,
            anonymous: anonymousField.value.trim(),
            domain: domainField.value.trim(),
            caFile: caField.value.trim()
        };

        reset();
        submitted(form);
    }

    width: parent ? parent.width : 0
    height: visible ? content.implicitHeight + nt.sectionPadding * 2 : 0
    radius: nt.sectionRadius
    color: nt.sectionBackgroundColor

    Column {
        id: content

        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: rootWifiEnterpriseForm.nt.sectionPadding
        }
        spacing: 8

        Text {
            text: "Sign in to “" + rootWifiEnterpriseForm.networkName + "”"
            color: rootWifiEnterpriseForm.nt.primaryTextColor
            font.pixelSize: rootWifiEnterpriseForm.nt.titlePixelSize
            font.weight: Font.DemiBold
        }

        LabeledField {
            id: userField

            label: "Username"
            placeholder: "you@university.edu"
        }

        LabeledField {
            id: passwordField

            label: "Password"
            secret: true
        }

        Row {
            width: parent.width
            spacing: 8
            layoutDirection: Qt.RightToLeft

            NetworkAction {
                theme: rootWifiEnterpriseForm.theme
                label: rootWifiEnterpriseForm.showPassword ? "Hide password" : "Show password"
                onTriggered: rootWifiEnterpriseForm.showPassword = !rootWifiEnterpriseForm.showPassword
            }

            NetworkAction {
                theme: rootWifiEnterpriseForm.theme
                label: rootWifiEnterpriseForm.advanced ? "Hide advanced" : "Advanced"
                onTriggered: rootWifiEnterpriseForm.advanced = !rootWifiEnterpriseForm.advanced
            }
        }

        Column {
            width: parent.width
            spacing: 8
            visible: rootWifiEnterpriseForm.advanced

            Row {
                spacing: 8

                Text {
                    width: rootWifiEnterpriseForm.nt.inputLabelWidth
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Method"
                    color: rootWifiEnterpriseForm.nt.secondaryTextColor
                    font.pixelSize: rootWifiEnterpriseForm.nt.bodyPixelSize
                }

                Components.QySegmented {
                    tokens: rootWifiEnterpriseForm.tokens
                    options: ["PEAP", "TTLS"]
                    current: rootWifiEnterpriseForm.eap
                    onPicked: option => rootWifiEnterpriseForm.eap = option
                }

                Components.QySegmented {
                    visible: rootWifiEnterpriseForm.eap === "TTLS"
                    tokens: rootWifiEnterpriseForm.tokens
                    options: ["MSCHAPv2", "PAP"]
                    current: rootWifiEnterpriseForm.phase2
                    onPicked: option => rootWifiEnterpriseForm.phase2 = option
                }
            }

            LabeledField {
                id: domainField

                label: "Server domain"
                placeholder: "e.g. radius.university.edu"
            }

            LabeledField {
                id: caField

                label: "CA certificate"
                placeholder: "Path to a .pem file (optional)"
            }

            LabeledField {
                id: anonymousField

                label: "Anonymous ID"
                placeholder: "Optional, e.g. anonymous@university.edu"
            }
        }

        Text {
            width: parent.width
            visible: !rootWifiEnterpriseForm.serverChecked
            text: "The server's identity will not be checked, so a fake “" + rootWifiEnterpriseForm.networkName + "” could collect this password. Your university's Wi-Fi guide lists the server domain and certificate for Advanced."
            color: rootWifiEnterpriseForm.nt.errorTextColor
            font.pixelSize: rootWifiEnterpriseForm.nt.bodyPixelSize
            wrapMode: Text.Wrap
        }

        Row {
            width: parent.width
            spacing: 8
            layoutDirection: Qt.RightToLeft

            NetworkAction {
                theme: rootWifiEnterpriseForm.theme
                label: "Connect"
                enabled: rootWifiEnterpriseForm.canSubmit
                onTriggered: rootWifiEnterpriseForm.submit()
            }

            NetworkAction {
                theme: rootWifiEnterpriseForm.theme
                label: "Cancel"
                onTriggered: rootWifiEnterpriseForm.cancelled()
            }
        }
    }
}
