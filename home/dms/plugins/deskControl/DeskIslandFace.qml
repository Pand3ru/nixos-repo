import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Widgets
import "DeskLogic.js" as Logic

// Expanded island face. The island's LiveActivityFace hosts it in a Loader
// that carries `expanded`, `live`, `foreground` and `contentInset`.
Item {
    id: root

    property var daemon: null
    readonly property var host: parent
    readonly property var s: daemon?.status ?? null
    readonly property bool shown: !!host && host.live === true && host.expanded === true
    readonly property color fg: host?.foreground ?? Theme.surfaceText
    readonly property real inset: host?.contentInset ?? Theme.spacingL
    readonly property bool locked: !!s?.locked
    readonly property real buttonWidth: (implicitWidth - inset * 2 - Theme.spacingS) / 2

    implicitWidth: 340
    implicitHeight: content.implicitHeight + inset * 2

    function atProfile(id) {
        const p = s ? Logic.profile(s, id) : null;
        return !!p && !Logic.isMoving(s) && Math.abs(s.mm - p.mm) <= 2;
    }

    onShownChanged: daemon?.faceShown(shown ? 1 : -1)
    Component.onCompleted: {
        if (shown)
            daemon?.faceShown(1);
    }
    Component.onDestruction: {
        if (shown)
            daemon?.faceShown(-1);
    }

    Column {
        id: content
        x: root.inset
        y: root.inset
        width: root.implicitWidth - root.inset * 2
        spacing: Theme.spacingM

        Row {
            width: parent.width
            spacing: Theme.spacingM

            DIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "desk"
                size: Theme.iconSizeMedium
                color: root.fg
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - Theme.iconSizeMedium - heightText.implicitWidth - parent.spacing * 2
                spacing: Theme.spacingXXS

                StyledText {
                    width: parent.width
                    text: root.daemon?.deskHost ?? ""
                    color: root.fg
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Theme.fontWeightMedium
                    elide: Text.ElideRight
                }

                StyledText {
                    width: parent.width
                    text: root.s ? Logic.statusLine(root.s) : ""
                    color: root.fg
                    opacity: 0.75
                    font.pixelSize: Theme.fontSizeSmall
                    elide: Text.ElideRight
                }
            }

            StyledText {
                id: heightText
                anchors.verticalCenter: parent.verticalCenter
                text: root.s ? `${Logic.round(root.s.mm)} mm` : ""
                color: root.fg
                font.pixelSize: Theme.fontSizeXLarge
                font.weight: Theme.fontWeightMedium
            }
        }

        Grid {
            columns: 2
            spacing: Theme.spacingS

            DButton {
                width: root.buttonWidth
                text: root.s?.working ? "End day" : "Start day"
                iconName: root.s?.working ? "work_off" : "work"
                variant: "tonal"
                busy: root.daemon?.busyAction === "day"
                enabled: !!root.s && !root.daemon?.busyAction
                onClicked: root.daemon.act("day")
            }

            DButton {
                width: root.buttonWidth
                text: root.locked ? "Unlock" : "Lock"
                iconName: root.locked ? "lock" : "lock_open"
                variant: root.locked ? "filled" : "tonal"
                busy: root.daemon?.busyAction === "lock"
                enabled: !!root.s && !root.daemon?.busyAction
                onClicked: root.daemon.act("lock")
            }

            DButton {
                width: root.buttonWidth
                text: "Sit"
                iconName: "chair"
                variant: root.atProfile(Logic.SITTING) ? "filled" : "tonal"
                busy: root.daemon?.busyAction === "sit"
                enabled: !!root.s && !root.locked && !!Logic.profile(root.s, Logic.SITTING) && !root.daemon?.busyAction
                onClicked: root.daemon.act("sit")
            }

            DButton {
                width: root.buttonWidth
                text: "Stand"
                iconName: "accessibility_new"
                variant: root.atProfile(Logic.STANDING) ? "filled" : "tonal"
                busy: root.daemon?.busyAction === "stand"
                enabled: !!root.s && !root.locked && !!Logic.profile(root.s, Logic.STANDING) && !root.daemon?.busyAction
                onClicked: root.daemon.act("stand")
            }
        }
    }
}
