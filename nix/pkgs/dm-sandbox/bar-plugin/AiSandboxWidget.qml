// The bar's AI sandbox shield (nix/modules/sandbox.nix). While AI agents
// run: a shield and their count when all are sandboxed; a red warning and
// the count of unsandboxed ones when any isn't. Hidden otherwise.
// `dm-sandbox --status` does the counting.
import QtQuick
import Quickshell.Io
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    property int boxed: 0
    property int open: 0
    readonly property bool exposed: open > 0
    readonly property string icon: exposed ? "gpp_bad" : "shield_lock"
    readonly property color tint: exposed ? Theme.error : Theme.primary
    readonly property string label: exposed ? open + " AI not sandboxed" : "AI " + boxed

    Component.onCompleted: setVisibilityOverride(false)

    Process {
        id: status
        command: ["/run/current-system/sw/bin/dm-sandbox", "--status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const n = text.trim().split(" ").map(Number);
                root.boxed = n[0] || 0;
                root.open = n[1] || 0;
                root.setVisibilityOverride(root.boxed + root.open > 0);
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: status.running = true
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS
            DIcon {
                name: root.icon
                size: root.iconSize
                color: root.tint
                anchors.verticalCenter: parent.verticalCenter
            }
            StyledText {
                text: root.label
                font.pixelSize: root.textSize
                color: root.exposed ? root.tint : Theme.surfaceText
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    verticalBarPill: Component {
        DIcon {
            name: root.icon
            size: root.iconSize
            color: root.tint
        }
    }
}
