import QtQuick
import "KipFilm.js" as Film

// /qreep curation. The live list still comes from `quickshell ipc show`;
// this only decides how a function is presented: label, group, icon, and
// whether a person typing in a launcher should see it at all.
//
// Precedence: actions > debug > hidden. Anything the shell registers that is
// not mentioned here lands in "Uncatalogued", visible, so new IPC nags until
// someone decides what it is instead of vanishing quietly.
//
// Exact "target function args" still calls hidden functions. The catalog
// tidies the list; it is not a permission system.
QtObject {
    id: rootKipQreepCatalog

    readonly property var groups: [
        { id: "surfaces", title: "Surfaces", icon: "󰕮" },
        { id: "system", title: "System", icon: "󰒓" },
        { id: "timer", title: "Timer", icon: "󰔛" },
        { id: "record", title: "Record", icon: "󰑋" },
        { id: "bar", title: "Bar", icon: "󱔓" },
        { id: "new", title: "Uncatalogued", icon: "󰘥" },
        { id: "debug", title: "Debug", icon: "󰨰" },
        { id: "hidden", title: "Hidden", icon: "󰅩" }
    ]

    // Fallback icon per target, for debug/hidden/uncatalogued rows.
    readonly property var targetIcons: ({
            "qreep-aegis": "󰞀",
            "qreep-awake": "󰅶",
            "qreep-bar": "󱔓",
            "qreep-bar-pill": "󰔡",
            "qreep-bar-attention": "󱔓",
            "qreep-bloom": "󰉁",
            "qreep-wallpaper": "󰸉",
            "qreep-prism": "󰏘",
            "qreep-borg": "󰀼",
            "qreep-calendar": "󰃭",
            "qreep-city": "󰅆",
            "qreep-clipboard": "󱉫",
            "qreep-dashboard": "󰕮",
            "qreep-doctor": "󰓙",
            "qreep-questlog": "󰓾",
            "qreep-expose": "󰕰",
            "qreep-fast-password": "󰌋",
            "qreep-focus": "󰂛",
            "qreep-kip": "󰚩",
            "qreep-language": "󰗊",
            "qreep-monitor-profile": "󰍹",
            "qreep-bymyheart": "󰋑",
            "qreep-bymymind": "󰧑",
            "qreep-bymysoul": "󱁉",
            "qreep-qookbook": "󰩰",
            "qreep-displays": "󰍹",
            "qreep-network": "󰛳",
            "qreep-nightlight": "󰖔",
            "qreep-mpris": "󰝚",
            "qreep-notification": "󰂚",
            "qreep-places": "󰉋",
            "qreep-polkit": "󰯄",
            "qreep-potato-fast": "󰉁",
            "qreep-power": "󰐥",
            "qreep-record": "󰑋",
            "qreep-resume": "󰋚",
            "qreep-schedule": "󰃰",
            "qreep-screenshot": "󰹑",
            "qreep-sound": "󰓃",
            "qreep-timer": "󰔛",
            "qreep-wayvibes": "󰝚",
            "qreep-qyui": "󰒓",
            "qreep-triage": "󰏖",
            "qreep-upchecker": "󰏕",
            "qreep-vitals": "󰓅",
            "osd": "󰍪"
        })

    // Toggle lists: `toggles.stateFrom` names an IPC function that returns one
    // line per item, either "on  id" / "off id" or "id key=true key2=false"
    // (then `stateKey` picks the key). KIP lists the items with switches and
    // calls the action with the item id to flip one. The item ids come from
    // the shell, so nothing here has to be kept in sync by hand.

    // `choices` are a closed list: Enter takes one of them (or a unique
    // prefix) and refuses anything else. `suggest: true` makes them hints
    // only, for free-form arguments like a duration: Tab still cycles them,
    // but Enter passes whatever was typed.

    // The curated list, in display order inside each group.
    readonly property var actions: [
        // Surfaces
        { key: "qreep-qyui.toggle", group: "surfaces", label: "QyUI: settings", icon: "󰒓" },
        { key: "qreep-dashboard.toggle", group: "surfaces", label: "Dashboard", icon: "󰕮" },
        { key: "qreep-aegis.toggle", group: "surfaces", label: "Aegis", icon: "󰞀" },
        { key: "qreep-aegis.setMode", group: "surfaces", label: "Aegis mode", icon: "󰞀", choices: ["minimal", "summary", "full"] },
        { key: "qreep-expose.toggle", group: "surfaces", label: "Expose", icon: "󰕰" },
        { key: "qreep-questlog.toggle", group: "surfaces", label: "Quest journal", icon: "󰓾" },
        { key: "qreep-doctor.showMe", group: "surfaces", label: "Doctor: what is wrong", icon: "󰓙" },
        { key: "qreep-resume.showMe", group: "surfaces", label: "Where was I?", icon: "󰋚" },
        { key: "qreep-bymyheart.toggle", group: "surfaces", label: "By my heart: learn a text", icon: "󰋑" },
        { key: "qreep-bymymind.toggle", group: "surfaces", label: "By my mind: a file as a map", icon: "󰧑" },
        { key: "qreep-bymysoul.toggle", group: "surfaces", label: "By my soul: a file's diagrams", icon: "󱁉" },
        { key: "qreep-qookbook.toggle", group: "surfaces", label: "Qookbook: your recipes", icon: "󰩰" },
        { key: "qreep-places.toggle", group: "surfaces", label: "Places: projects", icon: "󰉋" },
        { key: "qreep-city.toggle", group: "surfaces", label: "City status: the wallpaper's news", icon: "󰅆" },
        { key: "qreep-city.toggleLook", group: "surfaces", label: "City status: cards or old screens", icon: "󰅆" },
        { key: "qreep-wallpaper.toggle", group: "surfaces", label: "Wallpaper picker", icon: "󰸉" },
        { key: "qreep-bloom.toggle", group: "surfaces", label: "Unclaimed Bloom progress", icon: "󰉁" },
        { key: "qreep-prism.toggle", group: "surfaces", label: "Prism: colours and palettes", icon: "󰏘" },
        { key: "qreep-prism.pick", group: "surfaces", label: "Pick a colour", icon: "󰈊" },
        { key: "qreep-clipboard.toggle", group: "surfaces", label: "Clipboard history", icon: "󱉫" },
        { key: "qreep-screenshot.toggle", group: "surfaces", label: "Screenshot", icon: "󰹑" },
        { key: "qreep-fast-password.toggle", group: "surfaces", label: "Fast Password", icon: "󰌋" },
        { key: "qreep-notification.toggleCenter", group: "surfaces", label: "Notification center", icon: "󰂚" },
        { key: "qreep-notification.dismissAll", group: "surfaces", label: "Dismiss all notifications", icon: "󰎟" },
        { key: "qreep-sound.toggle", group: "surfaces", label: "Sound devices", icon: "󰓃" },
        { key: "qreep-network.toggle", group: "surfaces", label: "Network: cable, Wi-Fi, Bluetooth", icon: "󰛳" },
        { key: "qreep-displays.toggle", group: "surfaces", label: "Displays", icon: "󰍹" },
        { key: "qreep-displays.next", group: "surfaces", label: "Next display profile", icon: "󰍹" },
        { key: "qreep-kip.setOpenEffect", group: "surfaces", label: "KIP: open effect", icon: "󰚩", choices: Film.OPEN },
        { key: "qreep-kip.setCloseEffect", group: "surfaces", label: "KIP: close effect", icon: "󰚩", choices: Film.CLOSE },

        // System
        { key: "qreep-power.toggle", group: "system", label: "Power menu", icon: "󰐥" },
        { key: "qreep-power.toggleFullscreen", group: "system", label: "Power menu, full screen", icon: "󰊓" },
        { key: "qreep-upchecker.toggle", group: "system", label: "Updates panel", icon: "󰏕" },
        { key: "qreep-upchecker.refresh", group: "system", label: "Check for updates", icon: "󰑐" },
        { key: "qreep-upchecker.update", group: "system", label: "Run system update", icon: "󰚰" },
        { key: "qreep-triage.toggle", group: "system", label: "Package triage", icon: "󰏖" },
        { key: "qreep-triage.showUpdates", group: "system", label: "Triage pending updates", icon: "󰏔" },
        { key: "qreep-triage.showPackage", group: "system", label: "Explain a package", icon: "󱁴" },
        { key: "qreep-borg.togglePanel", group: "system", label: "Backup: status and progress", icon: "󰀼" },
        { key: "qreep-borg.backup", group: "system", label: "Back up now (Borg)", icon: "󰁯" },
        { key: "qreep-borg.refresh", group: "system", label: "Check backup status", icon: "󰁯" },
        { key: "qreep-language.next", group: "system", label: "Next keyboard layout", icon: "󰗊" },
        { key: "qreep-wayvibes.toggle", group: "system", label: "Keyboard click sounds", icon: "󰝚" },
        { key: "qreep-awake.toggle", group: "system", label: "Stay awake", icon: "󰅶" },
        { key: "qreep-awake.startFor", group: "system", label: "Stay awake for", icon: "󰔟", choices: ["30m", "1h", "2h"], suggest: true },
        { key: "qreep-notification.toggleDnd", group: "system", label: "Do not disturb", icon: "󰂛" },
        { key: "qreep-nightlight.preset", group: "system", label: "Night light", icon: "󰖔", choices: ["soft", "warm", "night", "off"] },
        { key: "qreep-nightlight.set", group: "system", label: "Night light temperature", icon: "󰔄", choices: ["3000", "4000", "5000"], suggest: true },

        // Timer (starting one is /timer's job)
        { key: "qreep-timer.toggle", group: "timer", label: "Timer panel", icon: "󰔛" },
        { key: "qreep-timer.toggleRunning", group: "timer", label: "Pause / resume timer", icon: "󱫞" },
        { key: "qreep-timer.stop", group: "timer", label: "Stop timer", icon: "󱫪" },
        { key: "qreep-focus.stop", group: "timer", label: "End focus", icon: "󰂚" },
        { key: "qreep-timer.setNotificationMode", group: "timer", label: "Timer alert style", icon: "󱨩", choices: ["osd", "notify"] },

        // Record
        { key: "qreep-record.toggle", group: "record", label: "Screen recorder", icon: "󰑋" },
        { key: "qreep-record.start", group: "record", label: "Start recording", icon: "󰻃", choices: ["region", "output"] },
        { key: "qreep-record.stop", group: "record", label: "Stop and save recording", icon: "󰓛" },
        { key: "qreep-record.discard", group: "record", label: "Discard recording", icon: "󰩹" },
        { key: "qreep-record.setAudio", group: "record", label: "Record audio", icon: "󰍬", choices: ["off", "desktop", "mic"] },

        // Bar
        { key: "qreep-bar.setReserved", group: "bar", label: "Bar: reserved", icon: "󱔓" },
        { key: "qreep-bar.setOverlay", group: "bar", label: "Bar: overlay", icon: "󰧾" },
        { key: "qreep-bar.setCollapsed", group: "bar", label: "Bar: collapsed", icon: "󰞕" },
        { key: "qreep-bar-pill.togglePill", group: "bar", label: "Show / hide a pill", icon: "󰔡", toggles: { stateFrom: "qreep-bar-pill.listPills", stateKey: "visible" } },
        { key: "qreep-bar-pill.togglePinned", group: "bar", label: "Pin / unpin a pill", icon: "󰤱", toggles: { stateFrom: "qreep-bar-pill.listPills", stateKey: "pinned" } },
        { key: "qreep-vitals.toggleIndicator", group: "bar", label: "Vitals: show / hide an indicator", icon: "󰓅", toggles: { stateFrom: "qreep-vitals.listIndicators" } }
    ]

    // Useful when poking at the shell, noise when launching things.
    readonly property var debug: [
        "qreep-polkit.showLog", "qreep-polkit.demo", "qreep-polkit.registrationState", "qreep-polkit.logPath", "qreep-polkit.toggle",
        "qreep-aegis.copyText", "qreep-aegis.copyJson",
        "qreep-bar.getMode", "qreep-bar-pill.listPills", "qreep-bar-pill.state",
        "qreep-vitals.listIndicators", "qreep-vitals.state", "qreep-places.state", "qreep-doctor.state", "qreep-doctor.check", "qreep-doctor.later", "qreep-resume.state", "qreep-resume.greet", "qreep-resume.unlocked",
        "qreep-bar-attention.state",
        "qreep-mpris.state", "qreep-language.state", "qreep-screenshot.state", "qreep-record.state", "qreep-awake.state", "qreep-focus.state", "qreep-notification.dndState", "qreep-sound.state", "qreep-nightlight.state", "qreep-wayvibes.state",
        "qreep-schedule.list", "qreep-schedule.state", "qreep-schedule.run", "qreep-schedule.allow"
    ]

    // "target.*" hides a whole target, "*.name" a function everywhere.
    // Hooks other programs call, duplicates of a curated action, and KIP itself.
    readonly property var hidden: [
        "qreep-kip.*", "osd.*", "qreep-prism.showSection", "qreep-prism.addCombo", "qreep-bloom.*", "qreep-calendar.*", "qreep-monitor-profile.*",
        "qreep-fast-password.copy", "qreep-places.showWith", "qreep-places.showProject", "qreep-bymyheart.learn", "qreep-bymyheart.read", "qreep-bymymind.read", "qreep-bymysoul.read", "qreep-qookbook.add", "qreep-qookbook.search",
        "*.showMe", "*.hideMe", "*.refresh",
        "qreep-notification.toggle", "qreep-notification.showCenter", "qreep-notification.hideCenter",
        "qreep-notification.togglePopup", "qreep-notification.showPopup", "qreep-notification.hidePopup",
        "qreep-focus.start", "qreep-timer.pause", "qreep-timer.resume", "qreep-timer.startTimer", "qreep-timer.startCountdown", "qreep-timer.startCountdownUntil",
        "qreep-bar.toggleOverlay", "qreep-bar.toggleCollapsed", "qreep-bar.setMode",
        "qreep-bar-pill.enablePill", "qreep-bar-pill.disablePill", "qreep-bar-pill.expandPill", "qreep-bar-pill.collapsePill",
        "qreep-vitals.enableIndicator", "qreep-vitals.disableIndicator", "qreep-vitals.setIndicators",
        "qreep-borg.showProgress", "qreep-borg.hideProgress", "qreep-borg.toggleProgress",
        "qreep-triage.update", "qreep-city.toggleMode",
        "qreep-awake.start", "qreep-awake.stop", "qreep-notification.setDnd",
        "qreep-nightlight.toggle", "qreep-nightlight.warmer", "qreep-nightlight.cooler", "qreep-nightlight.orbitPresets",
        "qreep-sound.setOutput", "qreep-sound.setInput", "qreep-sound.orbitOutputs", "qreep-sound.orbitInputs"
    ]

    readonly property var actionIndex: {
        const index = {};

        for (let rank = 0; rank < actions.length; rank++)
            index[actions[rank].key] = Object.assign({ rank: rank }, actions[rank]);
        return index;
    }

    function groupRank(id) {
        const rank = groups.findIndex(group => group.id === id);

        return rank >= 0 ? rank : groups.length;
    }

    function group(id) {
        return groups.find(candidate => candidate.id === id) || groups[groups.length - 1];
    }

    function isHidden(target, name) {
        return hidden.some(pattern => pattern === target + "." + name || pattern === target + ".*" || pattern === "*." + name);
    }

    // { group, label, icon, choices, suggest, toggles, rank, visible }
    function describe(target, name) {
        const key = target + "." + name;
        const action = actionIndex[key];
        const icon = targetIcons[target] || "󰅩";

        if (action) {
            return {
                group: action.group,
                label: action.label,
                icon: action.icon || icon,
                choices: action.choices || [],
                suggest: action.suggest === true,
                toggles: action.toggles || null,
                rank: action.rank,
                visible: true
            };
        }

        const groupId = debug.indexOf(key) >= 0 ? "debug" : isHidden(target, name) ? "hidden" : "new";

        return {
            group: groupId,
            label: "",
            icon: icon,
            choices: [],
            suggest: false,
            toggles: null,
            rank: actions.length,
            visible: groupId === "new"
        };
    }
}
