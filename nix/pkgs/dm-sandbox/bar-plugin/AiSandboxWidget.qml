// The bar's AI sandbox shield (nix/modules/sandbox.nix). While AI agents
// run: a green shield with the count of sandboxed ones, and a red warning
// with the count of unsandboxed ones; each only when its count isn't 0.
// Hidden when none run. `dm-sandbox --status` does the counting.
import QtQuick
import Quickshell.Io
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    property int boxed: 0
    property int open: 0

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

    // An icon and a count, in one color
    component Count: Row {
        property string icon
        property int count
        property color tint
        visible: count > 0
        spacing: Theme.spacingXS
        DIcon {
            name: parent.icon
            size: root.iconSize
            color: parent.tint
            anchors.verticalCenter: parent.verticalCenter
        }
        StyledText {
            text: parent.count
            font.pixelSize: root.textSize
            color: parent.tint
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingS
            Count { icon: "shield_lock"; count: root.boxed; tint: Theme.success }
            Count { icon: "gpp_bad"; count: root.open; tint: Theme.error }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: Theme.spacingXS
            Count { icon: "shield_lock"; count: root.boxed; tint: Theme.success }
            Count { icon: "gpp_bad"; count: root.open; tint: Theme.error }
        }
    }
}
