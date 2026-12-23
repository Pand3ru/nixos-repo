import QtQuick
import qs.Services
import qs.Widgets
import qs.Modules.Plugins
import "DeskLogic.js" as Logic

// Bar pill: height at rest and while moving, the countdown to the next auto
// switch during a work day. Hidden while the desk is unreachable.
PluginComponent {
    id: root

    property real now: Date.now()
    readonly property var deskValue: deskState.value
    readonly property var view: Logic.pill(deskValue, now)
    // The countdown is extrapolated from the poll time, so restart the clock with every poll
    onDeskValueChanged: now = Date.now()

    pillIcon: view.icon
    pillText: view.text
    pillClickAction: () => PluginService.setGlobalVar(pluginId, "command", {
            name: "open",
            screen: parentScreen?.name ?? "",
            at: Date.now()
        })

    readonly property bool shown: view.visible
    onShownChanged: setVisibilityOverride(shown)
    Component.onCompleted: setVisibilityOverride(shown)

    PluginGlobalVar {
        id: deskState
        varName: "state"
        defaultValue: null
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.view.ticking && root.surfaceLive
        onTriggered: root.now = Date.now()
    }
}
