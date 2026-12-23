import QtQuick

// The pages, and the settings each one shows, in display order. Hand-picked on
// purpose. A row names the settings.json key and the theme property that reads it:
// defaults live in the theme, so they are not written down twice.
// type: bool | int | slider | choice. int takes minimum/maximum, an optional step, and
// minimumFrom to use another property of the same theme as its minimum. slider is
// an int on a track, for wide ranges, with an optional unit. choice takes options.
// A page with `kind` instead of rows has its own file (the Schedule page edits
// schedule.json, not settings.json).
QtObject {
    id: rootQyuiCatalog

    required property QtObject theme
    readonly property QtObject workspaces: theme.modules.bar.workspaces
    readonly property QtObject calendar: theme.modules.bar.calendar
    readonly property QtObject clock: theme.modules.bar.clock
    readonly property QtObject wayvibes: theme.modules.bar.wayvibes
    readonly property QtObject kip: theme.modules.kip

    readonly property var pages: [
        { id: "bar", label: "Bar", icon: "󱔓" },
        {
            id: "workspaces",
            label: "Workspaces",
            icon: "󰕰",
            rows: [
                { key: "bar.workspaces.showEmpty", target: workspaces, prop: "showEmptyWorkspaces", type: "bool", label: "Show empty workspaces", about: "Otherwise only the active workspace and ones with windows." },
                { key: "bar.workspaces.showNamed", target: workspaces, prop: "showNamedWorkspaces", type: "bool", label: "Show named workspaces", about: "Such as vite or dev, after the numbers, when they are active or have windows." },
                { key: "bar.workspaces.showSpecial", target: workspaces, prop: "showSpecialWorkspaces", type: "bool", label: "Show special workspaces", about: "When they are active or have windows." },
                { key: "bar.workspaces.first", target: workspaces, prop: "normalWorkspaceStart", type: "int", minimum: 1, maximum: 99, label: "First workspace", about: "Start of the numbered range the pill shows." },
                { key: "bar.workspaces.last", target: workspaces, prop: "normalWorkspaceEnd", type: "int", minimumFrom: "normalWorkspaceStart", maximum: 99, label: "Last workspace", about: "End of the numbered range. Never below the first." },
                { key: "bar.workspaces.indicators", target: workspaces, prop: "indicatorMode", type: "choice", options: ["apps", "none"], label: "Window indicators", about: "App icons next to each workspace number, or just the number." },
                { key: "bar.workspaces.popupWindows", target: workspaces, prop: "tooltipMaxWindows", type: "int", minimum: 1, maximum: 30, label: "Windows in the summary", about: "How many windows a workspace summary lists before it stops." }
            ]
        },
        {
            id: "calendar",
            label: "Calendar",
            icon: "󰃭",
            rows: [
                { key: "bar.clock.maxEventDots", target: clock, prop: "maxEventIndicators", type: "int", minimum: 0, maximum: 12, label: "Event dots under the clock", about: "At most this many for today. 0 turns them off." },
                { key: "bar.calendar.showUpcomingPersonal", target: calendar, prop: "showUpcomingPersonalEvents", type: "bool", label: "Show next personal events", about: "In the clock tooltip and today's agenda. Personal means the title starts with AD." },
                { key: "bar.calendar.upcomingPersonalLimit", target: calendar, prop: "upcomingPersonalEventLimit", type: "int", minimum: 1, maximum: 30, label: "How many personal events", about: "The most it lists at once." },
                { key: "bar.calendar.defaultReminders", target: calendar, prop: "useDefaultReminders", type: "bool", label: "Remind me by default", about: "For events with no reminder of their own. Their own always win." },
                { key: "bar.calendar.defaultReminderMinutes", target: calendar, prop: "defaultReminderMinutes", type: "int", minimum: 0, maximum: 240, step: 5, label: "Minutes before", about: "When the default reminder fires." }
            ]
        },
        {
            id: "wayvibes",
            label: "Wayvibes",
            icon: "󰌌",
            rows: [
                { key: "bar.wayvibes.keyboardVolume", target: wayvibes, prop: "keyboardVolume", type: "slider", minimum: 0, maximum: 100, step: 5, unit: "%", label: "Keyboard volume", about: "Of the keyboard's click stream. Applies at once if it is running, otherwise next start." },
                { key: "bar.wayvibes.mouseVolume", target: wayvibes, prop: "mouseVolume", type: "slider", minimum: 0, maximum: 100, step: 5, unit: "%", label: "Mouse volume", about: "Same, for the mouse. The script's -v stays the base level." }
            ]
        },
        {
            id: "kip",
            label: "KIP",
            icon: "󰚩",
            rows: [
                { key: "kip.openEffect", target: kip, prop: "openEffect", type: "choice", options: kip.openEffects, label: "Opening", about: "Honey hanging from the top edge, a drop off it, unfolding from the input box, a fade, or nothing." },
                { key: "kip.closeEffect", target: kip, prop: "closeEffect", type: "choice", options: kip.closeEffects, label: "Closing", about: "Pulled back over the top edge, melting into oil, folding into the input box, a fade, or nothing." },
                { key: "kip.movingWater", target: kip, prop: "movingWater", type: "bool", label: "Moving water", about: "Waves and ripples under the picture. Off, the water stands still and costs no CPU." }
            ]
        },
        { id: "schedule", label: "Schedule", icon: "󰃰", kind: "schedule" }
    ]
}
