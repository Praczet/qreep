import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../core" as Core
import "./features/borg" as BorgFeature
import "./features/clock" as ClockFeature
import "./features/power" as PowerFeature
import "./features/potatofast" as PotatoFastFeature
import "./features/record" as RecordFeature
import "./features/awake" as AwakeFeature
import "./features/dnd" as DndFeature
import "../doctor" as DoctorModule
import "../resume" as ResumeModule
import "../questlog" as QuestLogModule
import "./features/nightlight" as NightLightFeature
import "./features/timer" as TimerFeature
import "./features/tray" as TrayFeature
import "./features/upchecker" as UpcheckerFeature
import "./features/vitals" as VitalsFeature
import "./features/monitorprofile" as MonitorProfileFeature
import "./features/mpris" as MprisFeature
import "./features/network" as NetworkFeature
import "./features/workspaces" as WorkspacesFeature
import "./features/launcher" as LauncherFeature
import "./features/city" as CityFeature
import "./features/language" as LanguageFeature
import "./features/thememode" as ThemeModeFeature
import "./features/wayvibes" as WayvibesFeature
import "./features/battery" as BatteryFeature
import "./features/volume" as VolumeFeature

PanelWindow {
    id: rootBar

    required property QtObject theme
    property var timerController: null
    property var timerService: null
    property var recordService: null
    property var awakeController: null
    property var notificationService: null
    property var soundController: null
    property var nightLightController: null
    // Platen plays its own keys; see WayvibesService.keyboardMuted.
    property bool keyboardSoundMuted: false

    property alias leftSlotItems: leftSlot.data
    property alias centerSlotItems: centerSlot.data
    property alias rightSlotItems: rightSlot.data
    property alias overlayItems: overlayLayer.data
    property alias upcheckerService: upchecker.service
    // What QyUI drives. Same services the IPC uses, so there is one way to change things.
    readonly property alias layoutService: barLayoutService
    readonly property alias pillStateService: barPillStateService
    readonly property alias modeService: barModeService
    readonly property alias vitalsController: vitals
    readonly property var pillItems: ({
            "launcher": launcherButton,
            "city": cityButton,
            "workspaces": workspaces,
            "potato-fast": potatoFast,
            "timer": timerButton,
            "record": recordButton,
            "awake": awakeButton,
            "dnd": dndButton,
            "doctor": doctorButton,
            "questlog": questLogButton,
            "resume": resumeButton,
            "clock": clock,
            "mpris": mprisButton,
            "upchecker": upcheckerButton,
            "monitorprofile": monitorProfileButton,
            "nightlight": nightLightButton,
            "thememode": themeModeButton,
            "borg": borg,
            "vitals": vitalsButton,
            "battery": battery,
            "network": networkButton,
            "language": languageButton,
            "wayvibes": wayvibesButton,
            "volume": volumeButton,
            "tray": tray,
            "power": powerButton
        })
    property var triageController: null
    property var aegisController: null
    property var displaysController: null
    property var doctorController: null
    property var backupController: null
    property var questLogController: null
    property var resumeController: null
    property var cityController: null
    // core/WeatherService, for the calendar page's weather card.
    property var weatherSource: null
    property var sensorsService: null
    property bool shellFullscreenSurfaceOpen: false
    readonly property bool collapsed: barModeService.collapsed
    readonly property bool reservedMode: barModeService.reserved
    readonly property bool clockEventIndicatorsSuppressed: shellFullscreenSurfaceOpen || (power.open && power.service.isFullscreen)
    readonly property int activeBarHeight: rootBar.theme.modules.bar.height
    readonly property int activeTopPadding: collapsed ? 0 : rootBar.theme.modules.bar.topPadding
    readonly property int visibleFootprintHeight: collapsed ? rootBar.theme.modules.bar.collapsedHeight : rootBar.activeTopPadding + rootBar.activeBarHeight
    readonly property var runtimePillIds: ["clock", "city", "workspaces", "mpris", "timer", "record", "awake", "dnd", "doctor", "resume", "questlog", "upchecker", "monitorprofile", "nightlight", "thememode", "borg", "potato-fast", "vitals", "battery", "network", "language", "wayvibes", "volume", "tray"]
    // Launcher and power are not runtime pills, so they never keep a collapsed slot open.
    readonly property bool leftSlotActive: !collapsed || rootBar.anyPillEnabled(barLayoutService.slots.left)
    readonly property bool centerSlotActive: !collapsed || rootBar.anyPillEnabled(barLayoutService.slots.center)
    readonly property bool rightSlotActive: !collapsed || rootBar.anyPillEnabled(barLayoutService.slots.right)

    // What the updates and backup icons show, which workspace has a red dot, and where
    // they sit, for anyone who wants to walk over to them. Values are what the bar already knows: nothing is checked here.
    readonly property IpcHandler attentionIpc: IpcHandler {
        target: "qreep-bar-attention"

        function state(): string {
            return rootBar.attentionState();
        }
    }

    function attentionIcon(item, amountKey, amount) {
        const icon = {
            visible: item.visible && item.width > 0 && item.parent.opacity > 0,
            x: 0,
            width: 0
        };
        if (amountKey.length > 0)
            icon[amountKey] = amount;
        if (icon.visible) {
            icon.x = Math.round(item.mapToItem(null, 0, 0).x);
            icon.width = Math.round(item.width);
        }
        return icon;
    }

    function attentionState() {
        const updatesKnown = upchecker.service.error.length === 0;
        // borg-pulse only writes the age into its text, as "[-3]". No match is not "zero days".
        const age = /\[-(\d+)\]/.exec(String(borgService.text));
        return JSON.stringify({
            schemaVersion: 1,
            screen: rootBar.screen ? rootBar.screen.name : "",
            // Which screen edge the bar is on, for visitors who stand on it.
            edge: rootBar.theme.modules.bar.position,
            updates: attentionIcon(upcheckerButton, "count", updatesKnown ? upchecker.service.updates.length : null),
            backup: attentionIcon(borg, "ageDays", age ? Number(age[1]) : null),
            // { visible, x, width, since, title, message, file } or null.
            problem: problemPosition(),
            // [{ title, message, file }], also when you are on that workspace.
            errors: workspaceService.signals.errors(),
            // Every pill, by id, so a visitor can walk to "nightlight" or any
            // other one wherever it sits today. Same shape as above, minus
            // the amount: { visible, x, width }.
            pills: pillPositions()
        });
    }

    function problemPosition() {
        const item = workspaces.visible && workspaces.expandedPill ? workspaces.problemItem() : null;

        if (!item)
            return null;

        const problem = item.modelData.problem;
        const position = attentionIcon(item, "since", new Date(problem.since).toISOString());

        return Object.assign(position, { title: problem.title, message: problem.message, file: problem.file });
    }

    function pillPositions() {
        const positions = {};

        for (const id in pillItems) {
            const item = pillItems[id];

            if (item)
                positions[id] = attentionIcon(item, "", null);
        }
        return positions;
    }

    signal volumeFeedbackRequested(int percent, bool muted, string icon)
    signal audioMixerRequested

    ClockFeature.EventStore {
        id: eventStore
        log: qreepLog
        theme: rootBar.theme
    }

    ClockFeature.CalendarReminder {
        events: eventStore
        theme: rootBar.theme
    }

    Core.Log {
        id: qreepLog

        notificationBackend: rootBar.theme.logNotificationBackend
        notifyWarnings: rootBar.theme.logNotifyWarnings
        notifyErrors: rootBar.theme.logNotifyErrors
        notificationDuration: rootBar.theme.logNotificationDuration
        warningColor: rootBar.theme.logWarningColor
        errorColor: rootBar.theme.logErrorColor
    }

    BarModeService {
        id: barModeService

        config: rootBar.theme.config
    }

    BarPillStateService {
        id: barPillStateService

        config: rootBar.theme.config
        knownPills: rootBar.runtimePillIds
    }

    BarLayoutService {
        id: barLayoutService

        config: rootBar.theme.config
        onLayoutKeyChanged: rootBar.applyPillLayout()
    }

    PowerFeature.Power {
        id: power

        theme: rootBar.theme
        log: qreepLog
    }

    MonitorProfileFeature.MonitorProfileService {
        id: monitorProfileService
        log: qreepLog
    }

    MprisFeature.MprisService {
        id: mprisService
        anchorItem: mprisButton
    }
    LauncherFeature.LauncherService {
        id: launcherService
        log: qreepLog
    }

    BatteryFeature.BatteryService {
        id: batteryService
        log: qreepLog
    }

    NetworkFeature.Network {
        id: network

        theme: rootBar.theme
    }

    VitalsFeature.Vitals {
        id: vitals

        theme: rootBar.theme
        sensors: rootBar.sensorsService
        batteryService: batteryService
        active: vitalsButton.visible
    }

    LanguageFeature.LanguageService {
        id: languageService
        log: qreepLog
    }

    ThemeModeFeature.ThemeModeService {
        id: themeModeService
        log: qreepLog
        command: rootBar.theme.modules.bar.thememode.command

        onPopupToggleRequested: themeModePopup.visible = !themeModePopup.visible
    }

    WayvibesFeature.WayvibesService {
        id: wayvibesService
        log: qreepLog
        command: rootBar.theme.modules.bar.wayvibes.command
        refreshInterval: rootBar.theme.modules.bar.wayvibes.refreshInterval
        active: barPillStateService.isVisible("wayvibes")
        config: rootBar.theme.config
        keyboardVolume: rootBar.theme.modules.bar.wayvibes.keyboardVolume
        mouseVolume: rootBar.theme.modules.bar.wayvibes.mouseVolume
        keyboardMuted: rootBar.keyboardSoundMuted

        onPopupToggleRequested: wayvibesPopup.visible = !wayvibesPopup.visible
    }

    readonly property Process audioMixerRunner: Process {}
    readonly property Process calendarPullRunner: Process {}

    Core.SoundService {
        id: soundService
        log: qreepLog
    }

    function openAudioMixer() {
        qreepLog.info("Launching pavucontrol.");
        audioMixerRunner.running = false;
        audioMixerRunner.command = ["pavucontrol"];
        audioMixerRunner.startDetached();
    }

    function pillEnabled(id) {
        return barPillStateService.isVisible(id);
    }

    function pillPinned(id) {
        return barPillStateService.isPinned(id);
    }

    function pillCollapsed(id) {
        return rootBar.collapsed && pillEnabled(id) && !pillPinned(id);
    }

    function anyPillEnabled(ids) {
        for (let index = 0; index < ids.length; index++) {
            if (pillEnabled(ids[index]))
                return true;
        }

        return false;
    }

    // Pills are declared once in the slots below, in their default order, and moved
    // from there. A Row lays out its children in the order they arrived, so going
    // through the holder is what sets the order. No Loaders: popups anchor to these ids.
    function applyPillLayout() {
        const rows = {
            left: leftSlot,
            center: centerSlot,
            right: rightSlot
        };

        for (const slot in rows) {
            for (const id of barLayoutService.slots[slot]) {
                rootBar.pillItems[id].parent = pillHolder;
                rootBar.pillItems[id].parent = rows[slot];
            }
        }
    }

    Component.onCompleted: applyPillLayout()

    // Collapsed strips stick to the screen edge, whichever one that is.
    function slotY(slot) {
        if (rootBar.collapsed)
            return rootBar.theme.modules.bar.atBottom ? Math.max(0, slot.parent.height - slot.height) : 0;
        return Math.max(0, (slot.parent.height - slot.height) / 2);
    }

    function closeSurfacesForPill(id) {
        if (id === "clock") {
            calendarPage.open = false;
            calendarPullConfirmPopup.visible = false;
            return;
        }

        if (id === "workspaces") {
            workspaceClients.visible = false;
            return;
        }

        if (id === "mpris") {
            mprisPanel.visible = false;
            mprisTooltip.hideLater();
            return;
        }

        if (id === "timer") {
            if (rootBar.timerController)
                rootBar.timerController.hide();

            return;
        }

        if (id === "nightlight") {
            nightLightPopup.visible = false;
            return;
        }

        if (id === "thememode") {
            themeModePopup.visible = false;
            return;
        }

        if (id === "wayvibes") {
            wayvibesPopup.visible = false;
            return;
        }

        if (id === "monitorprofile") {
            monitorProfilePopup.visible = false;
            return;
        }

        if (id === "awake" || id === "dnd" || id === "doctor" || id === "resume" || id === "questlog" || id === "city") {
            // Nothing bar-owned to close; what these pills show or open belongs to
            // the Awake, Notification, Doctor, Resume, QuestLog and City modules.
            return;
        }

        if (id === "record") {
            // There is nothing bar-owned to close; the pill only shows while
            // wf-recorder runs, and its state is the Record module's business.
            return;
        }

        if (id === "upchecker") {
            upchecker.hide();
            return;
        }

        if (id === "borg") {
            borgService.hideProgress();
            return;
        }

        if (id === "network") {
            networkPanel.visible = false;
        }
    }

    WorkspacesFeature.WorkspaceService {
        id: workspaceService
        log: qreepLog
        showEmptyWorkspaces: rootBar.theme.modules.bar.workspaces.showEmptyWorkspaces
        showNamedWorkspaces: rootBar.theme.modules.bar.workspaces.showNamedWorkspaces
        showSpecialWorkspaces: rootBar.theme.modules.bar.workspaces.showSpecialWorkspaces
        normalWorkspaceStart: rootBar.theme.modules.bar.workspaces.normalWorkspaceStart
        normalWorkspaceEnd: rootBar.theme.modules.bar.workspaces.normalWorkspaceEnd
        useHyprlandEvents: rootBar.theme.modules.bar.workspaces.useHyprlandEvents
        refreshInterval: rootBar.theme.modules.bar.workspaces.refreshInterval
        eventRefreshDelay: rootBar.theme.modules.bar.workspaces.eventRefreshDelay
        titleRefreshDelay: rootBar.theme.modules.bar.workspaces.titleRefreshDelay
        refreshAfterDispatchDelay: rootBar.theme.modules.bar.workspaces.refreshAfterDispatchDelay
        tooltipMaxWindows: rootBar.theme.modules.bar.workspaces.tooltipMaxWindows
    }

    BorgFeature.BorgService {
        id: borgService
        log: qreepLog
        refreshInterval: rootBar.theme.modules.bar.borg.refreshInterval
        backupCommand: [rootBar.theme.modules.bar.borg.backupCommand]
        backupStatusBackend: rootBar.theme.modules.bar.borg.backupStatusBackend
        backupStatePath: rootBar.theme.modules.bar.borg.backupStatePath
        backupFinalPath: rootBar.theme.modules.bar.borg.backupFinalPath
        backupPanelHideDelay: rootBar.theme.modules.bar.borg.backupPanelHideDelay
        backupActiveRefreshInterval: rootBar.theme.modules.bar.borg.backupActiveRefreshInterval
        backupIdleRefreshInterval: rootBar.theme.modules.bar.borg.backupIdleRefreshInterval
    }

    PotatoFastFeature.PotatoFastService {
        id: potatoFastService
        log: qreepLog
        statusCommand: rootBar.theme.modules.bar.potatoFast.statusCommand
        refreshInterval: rootBar.theme.modules.bar.potatoFast.refreshInterval
        active: barPillStateService.isVisible("potato-fast")
    }

    UpcheckerFeature.Upchecker {
        id: upchecker

        theme: rootBar.theme
        log: qreepLog
        triageController: rootBar.triageController
    }

    anchors {
        top: !rootBar.theme.modules.bar.atBottom
        bottom: rootBar.theme.modules.bar.atBottom
        left: true
        right: true
    }

    screen: barModeService.screen
    implicitHeight: rootBar.activeBarHeight + rootBar.activeTopPadding
    color: "transparent"
    mask: Region {
        regions: [
            Region {
                item: leftSlotMask
            },
            Region {
                item: centerSlotMask
            },
            Region {
                item: rightSlotMask
            }
        ]
    }

    WlrLayershell.namespace: "qreep-bar"
    WlrLayershell.exclusiveZone: rootBar.reservedMode ? rootBar.implicitHeight : 0

    // The padding sits between the bar and the screen edge, so the bar hugs
    // the far side of its window.
    Rectangle {
        anchors {
            left: parent.left
            right: parent.right
            top: rootBar.theme.modules.bar.atBottom ? parent.top : undefined
            bottom: rootBar.theme.modules.bar.atBottom ? undefined : parent.bottom
            leftMargin: rootBar.theme.modules.bar.horizontalPadding
            rightMargin: rootBar.theme.modules.bar.horizontalPadding
        }
        height: rootBar.activeBarHeight
        radius: rootBar.theme.modules.bar.backgroundRadius
        color: rootBar.theme.modules.bar.backgroundColor

        Row {
            id: leftSlot
            anchors {
                left: parent.left
                leftMargin: rootBar.theme.modules.bar.sideMargin
            }
            y: rootBar.slotY(leftSlot)
            spacing: rootBar.theme.modules.bar.itemSpacing
            scale: rootBar.leftSlotActive ? 1 : 0.01
            opacity: rootBar.leftSlotActive ? 1 : 0

            LauncherFeature.LauncherButton {
                id: launcherButton

                visible: !rootBar.collapsed
                theme: rootBar.theme

                onClicked: {
                    launcherService.launchLauncher();
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }
            CityFeature.CityButton {
                id: cityButton

                visible: rootBar.cityController !== null && rootBar.pillEnabled("city")
                collapsedPill: rootBar.pillCollapsed("city")
                theme: rootBar.theme

                onClicked: {
                    rootBar.cityController.toggle();
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }
            WorkspacesFeature.Workspaces {
                id: workspaces

                visible: rootBar.pillEnabled("workspaces")
                collapsedPill: rootBar.pillCollapsed("workspaces")
                theme: rootBar.theme
                service: workspaceService

                onTooltipShowRequested: (anchorItem, title, content, style, alerts) => sharedTooltip.showFor(anchorItem, title, content, style, alerts, workspaces.tooltipBody)
                onTooltipHideRequested: sharedTooltip.hideLater()
                onWorkspaceTooltipShowRequested: (anchorItem, workspace) => {
                    sharedTooltip.hideLater();
                    workspaceClients.showFor(anchorItem, workspace);
                }
            }
        }

        Row {
            id: centerSlot

            anchors.horizontalCenter: parent.horizontalCenter
            y: rootBar.slotY(centerSlot)
            spacing: rootBar.theme.modules.bar.itemSpacing
            scale: rootBar.centerSlotActive ? 1 : 0.01
            opacity: rootBar.centerSlotActive ? 1 : 0

            PotatoFastFeature.PotatoFastButton {
                id: potatoFast

                visible: rootBar.pillEnabled("potato-fast")
                collapsedPill: rootBar.pillCollapsed("potato-fast")
                theme: rootBar.theme
                service: potatoFastService

                onClicked: {
                    potatoFastService.refreshWithPulse();
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            TimerFeature.TimerButton {
                id: timerButton

                visible: rootBar.timerService && rootBar.timerService.hasState && rootBar.pillEnabled("timer")
                collapsedPill: rootBar.pillCollapsed("timer")
                theme: rootBar.theme
                service: rootBar.timerService

                onClicked: {
                    timerButton.acknowledgeCompletion();

                    if (rootBar.timerController)
                        rootBar.timerController.show();

                    sharedTooltip.hideLater();
                }
                onMiddleClicked: {
                    timerButton.acknowledgeCompletion();

                    if (rootBar.timerService.done && rootBar.timerService.isCountdown)
                        rootBar.timerService.startCountdown(rootBar.timerService.durationSeconds + "s", rootBar.timerService.label);
                    else
                        rootBar.timerService.toggleRunning();

                    sharedTooltip.hideLater();
                }
                onRightClicked: {
                    timerButton.acknowledgeCompletion();
                    rootBar.timerService.stop();
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style, [], timerButton.tooltipBody)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            RecordFeature.RecordButton {
                id: recordButton

                visible: rootBar.recordService && rootBar.recordService.recording && rootBar.pillEnabled("record")
                collapsedPill: rootBar.pillCollapsed("record")
                theme: rootBar.theme
                service: rootBar.recordService

                onClicked: {
                    rootBar.recordService.stop();
                    sharedTooltip.hideLater();
                }
                onRightClicked: {
                    rootBar.recordService.discard();
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style, [], recordButton.tooltipBody)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            AwakeFeature.AwakeButton {
                id: awakeButton

                visible: rootBar.awakeController && rootBar.awakeController.active && rootBar.pillEnabled("awake")
                collapsedPill: rootBar.pillCollapsed("awake")
                theme: rootBar.theme
                controller: rootBar.awakeController

                onClicked: {
                    rootBar.awakeController.stop();
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style, [], awakeButton.tooltipBody)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            DndFeature.DndButton {
                id: dndButton

                visible: rootBar.notificationService && rootBar.notificationService.doNotDisturb && rootBar.pillEnabled("dnd")
                collapsedPill: rootBar.pillCollapsed("dnd")
                theme: rootBar.theme
                service: rootBar.notificationService

                onClicked: {
                    rootBar.notificationService.setDnd("off");
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style, [], dndButton.tooltipBody)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            DoctorModule.DoctorButton {
                id: doctorButton

                visible: rootBar.doctorController && rootBar.doctorController.problems.length > 0 && rootBar.pillEnabled("doctor")
                collapsedPill: rootBar.pillCollapsed("doctor")
                theme: rootBar.theme
                controller: rootBar.doctorController

                onClicked: {
                    rootBar.doctorController.show();
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style, [], doctorButton.tooltipBody)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            ResumeModule.ResumeButton {
                id: resumeButton

                visible: rootBar.resumeController && rootBar.pillEnabled("resume")
                collapsedPill: rootBar.pillCollapsed("resume")
                theme: rootBar.theme
                controller: rootBar.resumeController

                onClicked: {
                    rootBar.resumeController.show(false);
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style, [], resumeButton.tooltipBody)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            QuestLogModule.QuestLogButton {
                id: questLogButton

                visible: rootBar.questLogController && rootBar.questLogController.latest !== null && rootBar.pillEnabled("questlog")
                collapsedPill: rootBar.pillCollapsed("questlog")
                theme: rootBar.theme
                controller: rootBar.questLogController

                onClicked: {
                    rootBar.questLogController.showLatest();
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style, [], questLogButton.tooltipBody)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            ClockFeature.Clock {
                id: clock

                visible: rootBar.pillEnabled("clock")
                collapsedPill: rootBar.pillCollapsed("clock")
                theme: rootBar.theme
                events: eventStore

                onClicked: {
                    calendarPage.toggle();
                    calendarPullConfirmPopup.visible = false;
                    sharedTooltip.hideLater();
                }
                onRightClicked: {
                    calendarPullConfirmPopup.visible = !calendarPullConfirmPopup.visible;
                    calendarPage.open = false;
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => {
                    if (!calendarPage.open && !calendarPullConfirmPopup.visible)
                        sharedTooltip.showFor(anchorItem, title, content, style, [], clock.tooltipBody);
                }
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            MprisFeature.MprisButton {
                id: mprisButton

                visible: rootBar.pillEnabled("mpris")
                collapsedPill: rootBar.pillCollapsed("mpris")
                theme: rootBar.theme
                service: mprisService

                onClicked: {
                    mprisService.togglePlaying();
                    sharedTooltip.hideLater();
                    mprisTooltip.hideLater();
                }
                onRightClicked: {
                    mprisPanel.visible = !mprisPanel.visible;
                    sharedTooltip.hideLater();
                    mprisTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => {
                    sharedTooltip.hideLater();
                    mprisTooltip.showFor(anchorItem);
                }
                onTooltipHideRequested: mprisTooltip.hideLater()
            }
        }

        Row {
            id: rightSlot

            anchors {
                right: parent.right
                rightMargin: rootBar.theme.modules.bar.sideMargin
            }
            y: rootBar.slotY(rightSlot)
            spacing: rootBar.theme.modules.bar.itemSpacing
            scale: rootBar.rightSlotActive ? 1 : 0.01
            opacity: rootBar.rightSlotActive ? 1 : 0

            UpcheckerFeature.UpcheckerButton {
                id: upcheckerButton

                visible: rootBar.pillEnabled("upchecker")
                collapsedPill: rootBar.pillCollapsed("upchecker")
                theme: rootBar.theme
                service: upchecker.service

                onClicked: {
                    upchecker.toggle();
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style, [], upcheckerButton.tooltipBody)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            MonitorProfileFeature.MonitorProfileButton {
                id: monitorProfileButton

                visible: rootBar.pillEnabled("monitorprofile")
                collapsedPill: rootBar.pillCollapsed("monitorprofile")
                theme: rootBar.theme
                service: monitorProfileService

                onClicked: {
                    sharedTooltip.hideLater();
                    if (rootBar.displaysController)
                        rootBar.displaysController.toggle();
                }
                onRightClicked: {
                    sharedTooltip.hideLater();
                    monitorProfilePopup.visible = !monitorProfilePopup.visible;
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style, [], monitorProfileButton.tooltipBody)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            NightLightFeature.NightLightButton {
                id: nightLightButton

                visible: rootBar.nightLightController && rootBar.nightLightController.available && rootBar.pillEnabled("nightlight")
                collapsedPill: rootBar.pillCollapsed("nightlight")
                theme: rootBar.theme
                controller: rootBar.nightLightController

                onClicked: {
                    nightLightPopup.visible = !nightLightPopup.visible;
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style, [], nightLightButton.tooltipBody)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            ThemeModeFeature.ThemeModeButton {
                id: themeModeButton

                visible: rootBar.pillEnabled("thememode")
                collapsedPill: rootBar.pillCollapsed("thememode")
                theme: rootBar.theme
                service: themeModeService

                onClicked: {
                    sharedTooltip.hideLater();
                    themeModeService.toggle();
                }
                onRightClicked: {
                    sharedTooltip.hideLater();
                    themeModePopup.visible = !themeModePopup.visible;
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style, [], themeModeButton.tooltipBody)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            BorgFeature.Borg {
                id: borg

                visible: rootBar.pillEnabled("borg")
                collapsedPill: rootBar.pillCollapsed("borg")
                theme: rootBar.theme
                service: borgService

                // One gesture: the panel has the status and both actions.
                // Right click does nothing on purpose.
                onClicked: {
                    borgService.togglePanel();
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => {
                    if (!borgService.backupPanelOpen)
                        sharedTooltip.showFor(anchorItem, title, content, style, [], borg.tooltipBody);
                }
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            VitalsFeature.VitalsButton {
                id: vitalsButton

                visible: rootBar.pillEnabled("vitals") && vitals.hasIndicators
                collapsedPill: rootBar.pillCollapsed("vitals")
                theme: rootBar.theme
                controller: vitals

                onClicked: {
                    if (rootBar.aegisController)
                        rootBar.aegisController.toggle();

                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            BatteryFeature.BatteryButton {
                id: battery

                visible: rootBar.pillEnabled("battery")
                collapsedPill: rootBar.pillCollapsed("battery")
                theme: rootBar.theme
                service: batteryService

                onClicked: {
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style, [], battery.tooltipBody)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            NetworkFeature.NetworkButton {
                id: networkButton

                visible: rootBar.pillEnabled("network")
                collapsedPill: rootBar.pillCollapsed("network")
                theme: rootBar.theme
                service: network.service

                onClicked: {
                    networkPanel.visible = !networkPanel.visible;
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style, [], networkButton.tooltipBody)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            LanguageFeature.LanguageButton {
                id: languageButton

                visible: rootBar.pillEnabled("language")
                collapsedPill: rootBar.pillCollapsed("language")
                theme: rootBar.theme
                service: languageService

                onClicked: {
                    languageService.switchToNext();
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style, [], languageButton.tooltipBody)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            WayvibesFeature.WayvibesButton {
                id: wayvibesButton

                visible: rootBar.pillEnabled("wayvibes")
                collapsedPill: rootBar.pillCollapsed("wayvibes")
                theme: rootBar.theme
                service: wayvibesService

                // Tooltip stays up on purpose: it updates in place to show the new state.
                onClicked: wayvibesService.toggle()
                onRightClicked: {
                    sharedTooltip.hideLater();
                    wayvibesPopup.visible = !wayvibesPopup.visible;
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style, [], wayvibesButton.tooltipBody)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            VolumeFeature.VolumeButton {
                id: volumeButton

                visible: rootBar.pillEnabled("volume")
                collapsedPill: rootBar.pillCollapsed("volume")
                theme: rootBar.theme
                service: soundService

                onClicked: {
                    soundService.toggleMute();
                    sharedTooltip.hideLater();
                }
                onRightClicked: {
                    // The device picker; it opens pavucontrol on M. Without
                    // it (no Sound module), straight to the mixer as before.
                    if (rootBar.soundController)
                        rootBar.soundController.toggle();
                    else
                        rootBar.openAudioMixer();
                    rootBar.audioMixerRequested();
                    sharedTooltip.hideLater();
                }
                onVolumeChangedByScroll: sharedTooltip.hideLater()
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style, [], volumeButton.tooltipBody)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            TrayFeature.Tray {
                id: tray

                visible: rootBar.pillEnabled("tray") && itemCount > 0
                collapsedPill: rootBar.pillCollapsed("tray")
                theme: rootBar.theme

                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }

            PowerFeature.PowerButton {
                id: powerButton

                visible: !rootBar.collapsed
                theme: rootBar.theme

                service: power.service

                onClicked: {
                    powerButton.service.isFullscreen = false;
                    power.toggle();
                    sharedTooltip.hideLater();
                }
                onTooltipShowRequested: (anchorItem, title, content, style) => sharedTooltip.showFor(anchorItem, title, content, style)
                onTooltipHideRequested: sharedTooltip.hideLater()
            }
        }

        // Not hidden: a hidden parent would report every pill passing through as invisible.
        Item {
            id: pillHolder
        }

        Item {
            id: leftSlotMask

            x: leftSlot.x
            y: leftSlot.y
            width: rootBar.leftSlotActive ? leftSlot.width : 0
            height: rootBar.leftSlotActive ? leftSlot.height : 0
            visible: width > 0 && height > 0
        }

        Item {
            id: centerSlotMask

            x: centerSlot.x
            y: centerSlot.y
            width: rootBar.centerSlotActive ? centerSlot.width : 0
            height: rootBar.centerSlotActive ? centerSlot.height : 0
            visible: width > 0 && height > 0
        }

        Item {
            id: rightSlotMask

            x: rightSlot.x
            y: rightSlot.y
            width: rootBar.rightSlotActive ? rightSlot.width : 0
            height: rootBar.rightSlotActive ? rightSlot.height : 0
            visible: width > 0 && height > 0
        }

        Item {
            id: overlayLayer

            anchors.fill: parent
            z: 10
        }

        SharedTooltip {
            id: sharedTooltip

            theme: rootBar.theme
        }

        BorgFeature.BorgPanel {
            id: borgPanel

            theme: rootBar.theme
            service: borgService
            anchorItem: borg
            backupController: rootBar.backupController

            onVisibleChanged: {
                if (visible)
                    sharedTooltip.hideLater();
            }
        }

        MprisFeature.MprisTooltip {
            id: mprisTooltip

            theme: rootBar.theme
            service: mprisService
        }

        WorkspacesFeature.WorkspaceClients {
            id: workspaceClients

            theme: rootBar.theme
            service: workspaceService
        }

        ClockFeature.Calendar {
            id: calendarPage

            theme: rootBar.theme
            events: eventStore
            screen: rootBar.screen
            weatherSource: rootBar.weatherSource
        }

        ClockFeature.CalendarPullConfirmPopup {
            id: calendarPullConfirmPopup

            theme: rootBar.theme
            anchorItem: clock

            onConfirmed: {
                calendarPullRunner.command = ["qreep-calendar-pull", "--notify"];
                calendarPullRunner.startDetached();
                qreepLog.info("Calendar pull requested.");
            }
        }

        ClockFeature.ClockEventIndicators {
            theme: rootBar.theme
            anchorItem: clock
            events: eventStore
            eventItems: clock.visibleTodayEvents
            suppressed: rootBar.clockEventIndicatorsSuppressed
            anchorRevision: clock.parent.x + clock.parent.width + clock.x + clock.width + (timerButton.visible ? 1 : 0)
        }

        MonitorProfileFeature.MonitorProfilePopup {
            id: monitorProfilePopup

            theme: rootBar.theme
            controller: rootBar.displaysController
            anchorItem: monitorProfileButton
        }

        NightLightFeature.NightLightPopup {
            id: nightLightPopup

            theme: rootBar.theme
            controller: rootBar.nightLightController
            anchorItem: nightLightButton
        }

        ThemeModeFeature.ThemeModePopup {
            id: themeModePopup

            theme: rootBar.theme
            service: themeModeService
            anchorItem: themeModeButton
        }

        WayvibesFeature.WayvibesPopup {
            id: wayvibesPopup

            theme: rootBar.theme
            service: wayvibesService
            anchorItem: wayvibesButton
        }

        MprisFeature.MprisPanel {
            id: mprisPanel

            theme: rootBar.theme
            service: mprisService
            anchorItem: mprisButton
        }

        NetworkFeature.NetworkPanel {
            id: networkPanel

            theme: rootBar.theme
            service: network.service
            anchorItem: networkButton

            onMoreRequested: section => {
                visible = false;
                network.section = section;
                network.show();
            }
        }

        Connections {
            target: upchecker.service

            function onToggleRequested() {
                sharedTooltip.hideLater();
            }
        }

        Connections {
            target: power.service

            function onToggleRequested() {
                sharedTooltip.hideLater();
            }
        }

        Connections {
            target: soundService

            function onSinkFeedbackRequested(percent, muted) {
                rootBar.volumeFeedbackRequested(percent, muted, soundService.volumeIcon(percent, muted));
            }
        }

        Connections {
            target: barPillStateService

            function onPillStateChanged(id) {
                if (!barPillStateService.isVisible(id))
                    rootBar.closeSurfacesForPill(id);

                sharedTooltip.hideLater();
            }
        }
    }
}
