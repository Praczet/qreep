import QtQuick

import "./features/borg" as BorgFeature
import "./features/clock" as ClockFeature
import "./features/launcher" as LauncherFeature
import "./features/language" as LanguageFeature
import "./features/monitorprofile" as MonitorProfileFeature
import "./features/mpris" as MprisFeature
import "./features/network" as NetworkFeature
import "./features/power" as PowerFeature
import "./features/potatofast" as PotatoFastFeature
import "./features/tray" as TrayFeature
import "./features/upchecker" as UpcheckerFeature
import "./features/vitals" as VitalsFeature
import "./features/volume" as VolumeFeature
import "./features/thememode" as ThemeModeFeature
import "./features/wayvibes" as WayvibesFeature
import "./features/workspaces" as WorkspacesFeature
import "./features/battery/" as BatteryFeature

QtObject {
    id: rootBarTheme

    required property QtObject qreep

    readonly property int height: 48
    readonly property int collapsedHeight: 15
    readonly property int horizontalPadding: 8
    readonly property int topPadding: 15
    readonly property int backgroundRadius: 0
    readonly property int sideMargin: 4
    readonly property int itemSpacing: 4
    // Wait before rebuilding a bar whose output vanished. Long enough for
    // monitors.lua to finish its lid/profile change first.
    readonly property int surfaceRebuildDelay: 250
    // Which screen edge the bar sits on. Everything that hangs off a pill asks
    // popupY() instead of assuming "below", so it opens towards the screen.
    readonly property string position: qreep.config.choice("bar.position", "top", ["top", "bottom"])
    readonly property bool atBottom: position === "bottom"

    function popupY(anchorHeight, popupHeight, gap) {
        return atBottom ? -popupHeight - gap : anchorHeight + gap;
    }

    readonly property color backgroundColor: "transparent"
    readonly property color moduleBackgroundColor: qreep.background
    readonly property color moduleHoverBackgroundColor: qreep.surfaceContainerHigh
    readonly property color primaryTextColor: qreep.primary
    readonly property color secondaryTextColor: qreep.on_surface_variant
    readonly property color accentColor: qreep.primary

    readonly property QtObject pill: BarPillTheme {
        qreep: rootBarTheme.qreep
    }
    readonly property QtObject tooltip: TooltipTheme {
        qreep: rootBarTheme.qreep
    }

    readonly property QtObject borg: BorgFeature.BorgTheme {
        qreep: rootBarTheme.qreep
    }
    readonly property QtObject calendar: ClockFeature.CalendarTheme {
        qreep: rootBarTheme.qreep
    }
    readonly property QtObject clock: ClockFeature.ClockTheme {
        qreep: rootBarTheme.qreep
    }
    readonly property QtObject launcher: LauncherFeature.LauncherTheme {}
    readonly property QtObject language: LanguageFeature.LanguageTheme {
        qreep: rootBarTheme.qreep
    }
    readonly property QtObject monitorProfile: MonitorProfileFeature.MonitorProfileTheme {
        qreep: rootBarTheme.qreep
    }
    readonly property QtObject mpris: MprisFeature.MprisTheme {}
    readonly property QtObject network: NetworkFeature.NetworkTheme {
        qreep: rootBarTheme.qreep
    }
    readonly property QtObject power: PowerFeature.PowerTheme {
        qreep: rootBarTheme.qreep
    }
    readonly property QtObject potatoFast: PotatoFastFeature.PotatoFastTheme {
        qreep: rootBarTheme.qreep
    }
    readonly property QtObject tray: TrayFeature.TrayTheme {}
    readonly property QtObject upchecker: UpcheckerFeature.UpcheckerTheme {
        qreep: rootBarTheme.qreep
    }
    readonly property QtObject vitals: VitalsFeature.VitalsTheme {
        qreep: rootBarTheme.qreep
    }
    readonly property QtObject thememode: ThemeModeFeature.ThemeModeTheme {
        qreep: rootBarTheme.qreep
    }
    readonly property QtObject volume: VolumeFeature.VolumeTheme {
        qreep: rootBarTheme.qreep
    }
    readonly property QtObject wayvibes: WayvibesFeature.WayvibesTheme {
        qreep: rootBarTheme.qreep
    }
    readonly property QtObject workspaces: WorkspacesFeature.WorkspacesTheme {
        qreep: rootBarTheme.qreep
    }
    readonly property QtObject battery: BatteryFeature.BatteryTheme {
        qreep: rootBarTheme.qreep
    }
}
