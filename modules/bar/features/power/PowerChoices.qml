import QtQuick

// Cancel or go ahead, while an action asks. Cancel is chosen first.
Row {
    id: rootPowerChoices

    required property var panel

    spacing: 8

    PowerChoice {
        pt: rootPowerChoices.panel.pt
        label: "Cancel"
        chosen: rootPowerChoices.panel.selectedConfirmIndex === 0
        onHovered: rootPowerChoices.panel.selectedConfirmIndex = 0
        onPicked: rootPowerChoices.panel.cancelPendingAction()
    }

    PowerChoice {
        pt: rootPowerChoices.panel.pt
        label: rootPowerChoices.panel.pendingAction ? rootPowerChoices.panel.pendingAction.label : ""
        tone: rootPowerChoices.panel.pt.askColor
        chosen: rootPowerChoices.panel.selectedConfirmIndex === 1
        onHovered: rootPowerChoices.panel.selectedConfirmIndex = 1
        onPicked: rootPowerChoices.panel.confirmPendingAction()
    }
}
