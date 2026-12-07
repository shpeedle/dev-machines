// The bar's AI sandbox shield (nix/modules/sandbox.nix). While AI agents
// run: a green shield with the count of sandboxed ones, and a red warning
// with the count of unsandboxed ones; each only when its count isn't 0.
// Hidden when none run. A click lists each agent: sandboxed or not, which
// one, how long it has run, its folder and PID. `dm-sandbox --list` finds
// them.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    // [{ boxed, agent, pid, start, cwd }], sandboxed ones first
    property var agents: []
    readonly property int boxed: agents.filter(a => a.boxed).length
    readonly property int open: agents.length - boxed
    property real now: Date.now() / 1000

    Component.onCompleted: setVisibilityOverride(false)

    Process {
        id: list
        command: ["/run/current-system/sw/bin/dm-sandbox", "--list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.agents = text.split("\n").filter(l => l.length > 0).map(l => {
                    const f = l.split("\t");
                    return {
                        "boxed": f[0] === "sandboxed",
                        "agent": f[1],
                        "pid": f[2],
                        "start": Number(f[3]),
                        "cwd": f[4] || ""
                    };
                }).sort((a, b) => (b.boxed - a.boxed) || (a.start - b.start));
                root.now = Date.now() / 1000;
                root.setVisibilityOverride(root.agents.length > 0);
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: list.running = true
    }

    function since(start) {
        const s = Math.max(0, Math.floor(now - start));
        if (s < 60)
            return s + " s";
        if (s < 3600)
            return Math.floor(s / 60) + " min";
        return Math.floor(s / 3600) + " h " + Math.floor(s % 3600 / 60) + " min";
    }

    function home(path) {
        const h = Quickshell.env("HOME");
        return h && path.startsWith(h) ? "~" + path.substring(h.length) : path;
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

    popoutWidth: 420
    popoutContent: Component {
        PopoutComponent {
            headerText: "AI agents"
            detailsText: root.open > 0 ? "Red ones run without the sandbox (DM_NO_SANDBOX=1): they can read your secrets and change anything in your home folder." : "All of them run in the sandbox: only their project folder is kept."

            Column {
                width: parent.width
                spacing: Theme.spacingXS

                Repeater {
                    model: root.agents

                    Rectangle {
                        required property var modelData
                        width: parent.width
                        height: row.implicitHeight + Theme.spacingS * 2
                        radius: Theme.cornerRadius
                        color: Theme.surfaceContainerHigh

                        Row {
                            id: row
                            x: Theme.spacingS
                            y: Theme.spacingS
                            width: parent.width - Theme.spacingS * 2
                            spacing: Theme.spacingS

                            DIcon {
                                name: modelData.boxed ? "shield_lock" : "gpp_bad"
                                size: Theme.iconSize
                                color: modelData.boxed ? Theme.success : Theme.error
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Column {
                                width: parent.width - Theme.iconSize - Theme.spacingS
                                spacing: 2

                                StyledText {
                                    width: parent.width
                                    text: modelData.agent + (modelData.boxed ? "" : " · not sandboxed") + " · " + root.since(modelData.start)
                                    font.pixelSize: Theme.fontSizeMedium
                                    color: modelData.boxed ? Theme.surfaceText : Theme.error
                                    elide: Text.ElideRight
                                }
                                StyledText {
                                    width: parent.width
                                    text: (modelData.cwd ? root.home(modelData.cwd) : "?") + " · PID " + modelData.pid
                                    font.pixelSize: Theme.fontSizeSmall
                                    color: Theme.surfaceVariantText
                                    elide: Text.ElideMiddle
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
