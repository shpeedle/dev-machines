// Puts the AI sandbox shield on the bar once, left of the notifications
// button, through the shell's own settings (which fill in a bar's defaults).
// Once only: a shield the user removes stays removed.
import QtQuick
import qs.Common
import qs.Modules.Plugins

PluginComponent {
    Component.onCompleted: Qt.callLater(place)

    function idOf(w) {
        return typeof w === "string" ? w : w?.id;
    }

    function place() {
        if (SettingsData.getPluginSetting("aiSandbox", "placed", false))
            return;
        const bar = SettingsData.getPrimaryBarConfig();
        if (!bar)
            return;
        const right = (bar.rightWidgets || []).slice();
        if (!right.some(w => idOf(w) === "aiSandbox")) {
            const at = right.findIndex(w => idOf(w) === "notificationButton");
            right.splice(at < 0 ? 0 : at, 0, "aiSandbox");
            SettingsData.updateBarConfig(bar.id, {
                "rightWidgets": right
            });
        }
        SettingsData.setPluginSetting("aiSandbox", "placed", true);
    }
}
