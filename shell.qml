import QtQuick
import Quickshell
import "core" as Core
import "modules/aegis" as AegisModule
import "modules/awake" as AwakeModule
import "modules/backup" as BackupModule
import "modules/notification" as NotificationModule
import "modules/bymyheart" as ByMyHeartModule
import "modules/bymymind" as ByMyMindModule
import "modules/bymysoul" as ByMySoulModule
import "modules/city" as CityModule
import "modules/clipboard" as ClipboardModule
import "modules/dashboard" as DashboardModule
import "modules/displays" as DisplaysModule
import "modules/doctor" as DoctorModule
import "modules/expose" as ExposeModule
import "modules/fastpassword" as FastPasswordModule
import "modules/focus" as FocusModule
import "modules/hablo" as HabloModule
import "modules/kip" as KipModule
import "modules/nightlight" as NightLightModule
import "modules/orbit" as OrbitModule
import "modules/osd" as OsdModule
import "modules/places" as PlacesModule
import "modules/questlog" as QuestLogModule
import "modules/platen" as PlatenModule
import "modules/qookbook" as QookbookModule
import "modules/polkit" as PolkitModule
import "modules/qyui" as QyuiModule
import "modules/record" as RecordModule
import "modules/resume" as ResumeModule
import "modules/schedule" as ScheduleModule
import "modules/screenshot" as ScreenshotModule
import "modules/sound" as SoundModule
import "modules/timer" as TimerModule
import "modules/triage" as TriageModule
import "modules/bloom" as BloomModule
import "modules/wallpaper" as WallpaperModule
import "modules/prism" as PrismModule
import "modules/bar" as BarModule
import "theme" as Theme

ShellRoot {
    id: rootShell

    Theme.QreepTheme {
        id: qreepTheme
    }

    // Shared by the bar vitals pill now; Aegis can read it later.
    Core.SystemSensorsService {
        id: systemSensors
    }

    // Checks the machine now and then, and shows up in the bar only when something is wrong.
    DoctorModule.Doctor {
        id: doctor

        theme: qreepTheme
    }

    // The backup page: last run, four weeks, targets, rules, how to restore.
    BackupModule.Backup {
        id: backup

        theme: qreepTheme
    }

    // Feeds the dashboard weather block, and leaves ~/.cache/qreep/weather/current.json
    // for Mox (Fovia's qreep-weather target).
    Core.WeatherService {
        id: weather

        config: qreepTheme.config
    }

    NotificationModule.Notification {
        id: notification

        theme: qreepTheme
        recording: record.service.recording
        focus: focus.active
        osd: osd
    }

    TimerModule.Timer {
        id: timer

        theme: qreepTheme
        osd: osd
    }

    FocusModule.Focus {
        id: focus

        timerService: timer.service
        notificationService: notification.service
    }

    // Not lazy: always active, so the bar still starts with the shell. The loader
    // exists to rebuild it. Hyprland closes a layer surface when its output goes
    // away (lid closed, monitor disabled), and re-showing the same window comes
    // back as a normal tiled window, so the only way back is a new one.
    LazyLoader {
        id: barLoader

        active: true

        BarModule.Bar {
            theme: qreepTheme
            timerController: timer
            timerService: timer.service
            recordService: record.service
            awakeController: awake
            notificationService: notification.service
            soundController: sound
            nightLightController: nightLight
            triageController: triage
            aegisController: aegis
            displaysController: displays
            doctorController: doctor
            backupController: backup
            questLogController: questLog
            resumeController: resume
            cityController: city
            weatherSource: weather
            sensorsService: systemSensors
            keyboardSoundMuted: platen.quietsWayvibes
            shellFullscreenSurfaceOpen: dashboard.open || expose.open || kip.open || orbit.open

            onClosed: barLoader.active = false

            onVolumeFeedbackRequested: (percent, muted, icon) => {
                osd.showMessage(percent + "%", qreepTheme.modules.osd.defaultDuration, qreepTheme.modules.osd.defaultPosition, muted ? "Volume (Muted)" : "Volume", icon, qreepTheme.modules.osd.progressIconSize, percent / 100);
            }
        }
    }

    // Waits for a screen too: a bar with no output to sit on would just close again.
    Timer {
        interval: qreepTheme.modules.bar.surfaceRebuildDelay
        running: !barLoader.active && Quickshell.screens.length > 0
        onTriggered: barLoader.active = true
    }

    QyuiModule.Qyui {
        id: qyui

        theme: qreepTheme
        bar: barLoader.item
        scheduleModule: schedule
    }

    AegisModule.Aegis {
        id: aegis

        theme: qreepTheme
    }

    DashboardModule.Dashboard {
        id: dashboard

        theme: qreepTheme
        weatherSource: weather
    }

    ClipboardModule.Clipboard {
        id: clipboard

        theme: qreepTheme
    }

    ExposeModule.Expose {
        id: expose

        theme: qreepTheme
    }

    FastPasswordModule.FastPassword {
        id: fastPassword

        theme: qreepTheme
    }

    KipModule.Kip {
        id: kip

        theme: qreepTheme
        timerService: timer.service
        exposeService: expose.service
        placesController: places
        platenController: platen
        qookbookController: qookbook
    }

    PlacesModule.Places {
        id: places

        theme: qreepTheme
        kipController: kip
        questLogController: questLog
    }

    // "Where was I?", on request or after a long break.
    ResumeModule.Resume {
        id: resume

        theme: qreepTheme
        kipController: kip
        placesController: places
    }

    QuestLogModule.QuestLog {
        id: questLog

        theme: qreepTheme
        placesController: places
        placesService: places.service
    }

    OrbitModule.Orbit {
        id: orbit

        theme: qreepTheme
    }

    BloomModule.Bloom {
        id: bloom

        theme: qreepTheme
    }

    WallpaperModule.Wallpaper {
        id: wallpaper

        theme: qreepTheme
    }

    PrismModule.Prism {
        id: prism

        theme: qreepTheme
    }

    TriageModule.Triage {
        id: triage

        theme: qreepTheme
        updaterService: barLoader.item ? barLoader.item.upcheckerService : null
    }

    // What goes on in the city on the wallpaper. Asks wildpaper only while it is open.
    CityModule.City {
        id: city

        theme: qreepTheme
    }

    PolkitModule.Polkit {
        id: polkit

        theme: qreepTheme
    }

    ScreenshotModule.Screenshot {
        id: screenshot

        theme: qreepTheme
    }

    RecordModule.Record {
        id: record

        theme: qreepTheme
        osd: osd
    }

    // Hangs its idle inhibitor off the bar, the one surface that is always mapped.
    AwakeModule.Awake {
        id: awake

        theme: qreepTheme
        window: barLoader.item
        recording: record.service.recording
    }

    SoundModule.Sound {
        id: sound

        theme: qreepTheme
    }

    PlatenModule.Platen {
        id: platen

        theme: qreepTheme
        osd: osd
        kipController: kip
        readers: [byMyHeart, byMyMind]
    }

    // Your recipes, and new ones from the web as drafts in Platen.
    QookbookModule.Qookbook {
        id: qookbook

        theme: qreepTheme
        osd: osd
        platenController: platen
        readers: [byMyHeart, byMyMind]
    }

    HabloModule.Hablo {
        id: hablo

        theme: qreepTheme
    }

    // Texts to learn by heart, with a lector. Its audio is made by tools/bymyheart.
    ByMyHeartModule.ByMyHeart {
        id: byMyHeart

        theme: qreepTheme
        kipController: kip
        // The new page comes over the old one, so the desktop does not blink through.
        onMapRequested: (path, place) => byMyMind.openAt(path, place, byMyHeart.hide)
    }

    // Any Markdown file as a mind map, to look at.
    ByMyMindModule.ByMyMind {
        id: byMyMind

        theme: qreepTheme
        kipController: kip
        onReadRequested: (path, place) => byMyHeart.openAt(path, place, byMyMind.hide)
    }

    // The diagrams of a Markdown file, written as text.
    ByMySoulModule.ByMySoul {
        id: byMySoul

        theme: qreepTheme
        onMapRequested: path => byMyMind.openAt(path, null, byMySoul.hide)
    }

    NightLightModule.NightLight {
        id: nightLight

        theme: qreepTheme
    }

    DisplaysModule.Displays {
        id: displays

        theme: qreepTheme
    }

    // Timed changes from ~/.config/qreep/schedule.json (night light at 22:00...).
    ScheduleModule.Schedule {
        id: schedule

        theme: qreepTheme
    }

    OsdModule.Osd {
        id: osd

        theme: qreepTheme
    }
}
