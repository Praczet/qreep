import QtQuick
import "../../../../components" as Components

// Login for WPA-Enterprise networks such as eduroam. Username and password are
// usually all it takes; the rest hides under Advanced. Holds the password only
// until it is submitted or cancelled.
Column {
    id: rootWifiEnterpriseForm

    required property QtObject theme
    property string networkName: ""
    property bool busy: false
    property string eap: "PEAP"
    property string phase2: "MSCHAPv2"
    property bool advanced: false
    property bool showPassword: false
    readonly property QtObject nt: theme.modules.bar.network
    readonly property QtObject tokens: theme.modules.qyuiLook
    readonly property bool serverChecked: domainField.value.trim().length > 0 || caField.value.trim().length > 0
    readonly property bool canSubmit: !busy && userField.value.trim().length > 0 && passwordField.value.length > 0

    signal submitted(var form)
    signal cancelled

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
    spacing: 10

    Text {
        text: "Sign in to “" + rootWifiEnterpriseForm.networkName + "”"
        color: rootWifiEnterpriseForm.nt.primaryTextColor
        font.pixelSize: rootWifiEnterpriseForm.nt.bodyPixelSize
        font.weight: Font.DemiBold
    }

    NetworkField {
        id: userField

        theme: rootWifiEnterpriseForm.theme
        label: "Username"
        placeholder: "you@university.edu"
        onAccepted: rootWifiEnterpriseForm.submit()
    }

    NetworkField {
        id: passwordField

        theme: rootWifiEnterpriseForm.theme
        label: "Password"
        secret: !rootWifiEnterpriseForm.showPassword
        onAccepted: rootWifiEnterpriseForm.submit()
    }

    Row {
        width: parent.width
        spacing: 8
        layoutDirection: Qt.RightToLeft

        Components.QyButton {
            tokens: rootWifiEnterpriseForm.tokens
            text: rootWifiEnterpriseForm.showPassword ? "Hide password" : "Show password"
            onClicked: rootWifiEnterpriseForm.showPassword = !rootWifiEnterpriseForm.showPassword
        }

        Components.QyButton {
            tokens: rootWifiEnterpriseForm.tokens
            text: rootWifiEnterpriseForm.advanced ? "Hide advanced" : "Advanced"
            onClicked: rootWifiEnterpriseForm.advanced = !rootWifiEnterpriseForm.advanced
        }
    }

    Column {
        width: parent.width
        spacing: 8
        visible: rootWifiEnterpriseForm.advanced

        Row {
            spacing: 8

            Text {
                width: rootWifiEnterpriseForm.nt.fieldLabelWidth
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

        NetworkField {
            id: domainField

            theme: rootWifiEnterpriseForm.theme
            label: "Server domain"
            placeholder: "e.g. radius.university.edu"
            onAccepted: rootWifiEnterpriseForm.submit()
        }

        NetworkField {
            id: caField

            theme: rootWifiEnterpriseForm.theme
            label: "CA certificate"
            placeholder: "Path to a .pem file (optional)"
            onAccepted: rootWifiEnterpriseForm.submit()
        }

        NetworkField {
            id: anonymousField

            theme: rootWifiEnterpriseForm.theme
            label: "Anonymous ID"
            placeholder: "Optional, e.g. anonymous@university.edu"
            onAccepted: rootWifiEnterpriseForm.submit()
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

        Components.QyButton {
            tokens: rootWifiEnterpriseForm.tokens
            text: "Connect"
            checked: true
            enabled: rootWifiEnterpriseForm.canSubmit
            onClicked: rootWifiEnterpriseForm.submit()
        }

        Components.QyButton {
            tokens: rootWifiEnterpriseForm.tokens
            text: "Cancel"
            onClicked: rootWifiEnterpriseForm.cancelled()
        }
    }
}
