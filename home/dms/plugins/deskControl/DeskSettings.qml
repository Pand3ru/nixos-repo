import QtQuick
import qs.Modules.Plugins
import "DeskLogic.js" as Logic

PluginSettings {
    id: root
    pluginId: "deskControl"

    // Desks the server proxies, from the desks.json next to the web client (system/desk.nix)
    property var desks: [Logic.DEFAULT_DESK]

    function loadDesks() {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || xhr.status !== 200)
                return;
            try {
                const hosts = JSON.parse(xhr.responseText).map(d => typeof d === "string" ? d : d?.host).filter(h => !!h);
                if (hosts.length)
                    root.desks = hosts;
            } catch (e) {}
        };
        xhr.open("GET", `${(baseUrl.value || Logic.DEFAULT_BASE_URL).replace(/\/+$/, "")}/desks.json`);
        xhr.send();
    }

    Component.onCompleted: loadDesks()

    SelectionSetting {
        id: desk
        settingKey: "desk"
        label: "Desk"
        description: "Desk shown in the bar and controlled from the island"
        // Keep the saved desk selectable while desks.json is out of reach
        options: Array.from(new Set(root.desks.concat(desk.value ? [desk.value] : [])))
        defaultValue: Logic.DEFAULT_DESK
    }

    StringSetting {
        id: baseUrl
        settingKey: "baseUrl"
        label: "Server"
        description: "Where the desk proxy runs, the API lives under /api/<desk>/"
        placeholder: Logic.DEFAULT_BASE_URL
        defaultValue: Logic.DEFAULT_BASE_URL
    }
}
