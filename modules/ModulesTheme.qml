import QtQuick

import "awake" as AwakeModule
import "backup" as BackupModule
import "bar" as BarModule
import "bloom" as BloomModule
import "city" as CityModule
import "clipboard" as ClipboardModule
import "dashboard" as DashboardModule
import "dashboard/features/aegis" as AegisFeature
import "dashboard/features/weather" as WeatherFeature
import "displays" as DisplaysModule
import "doctor" as DoctorModule
import "expose" as ExposeModule
import "fastpassword" as FastPasswordModule
import "hablo" as HabloModule
import "kip" as KipModule
import "nightlight" as NightLightModule
import "notification" as NotificationModule
import "orbit" as OrbitModule
import "osd" as OsdModule
import "places" as PlacesModule
import "platen" as PlatenModule
import "polkit" as PolkitModule
import "prism" as PrismModule
import "qyui" as QyuiModule
import "record" as RecordModule
import "questlog" as QuestLogModule
import "resume" as ResumeModule
import "screenshot" as ScreenshotModule
import "sound" as SoundModule
import "timer" as TimerModule
import "triage" as TriageModule
import "wallpaper" as WallpaperModule

QtObject {
    id: rootModulesTheme

    required property QtObject qreep

    readonly property QtObject aegis: AegisFeature.AegisTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject awake: AwakeModule.AwakeTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject bar: BarModule.BarTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject bloom: BloomModule.BloomTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject city: CityModule.CityTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject clipboard: ClipboardModule.ClipboardTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject dashboard: DashboardModule.DashboardTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject displays: DisplaysModule.DisplaysTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject expose: ExposeModule.ExposeTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject fastPassword: FastPasswordModule.FastPasswordTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject kip: KipModule.KipTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject nightlight: NightLightModule.NightLightTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject notification: NotificationModule.NotificationTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject orbit: OrbitModule.OrbitTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject osd: OsdModule.OsdTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject places: PlacesModule.PlacesTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject platen: PlatenModule.PlatenTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject polkit: PolkitModule.PolkitTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject prism: PrismModule.PrismTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject hablo: HabloModule.HabloTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject sound: SoundModule.SoundTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject record: RecordModule.RecordTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject qyui: QyuiModule.QyuiTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject qyuiLook: QyuiModule.QyuiLook {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject backup: BackupModule.BackupTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject doctor: DoctorModule.DoctorTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject questlog: QuestLogModule.QuestLogTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject weather: WeatherFeature.WeatherTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject resume: ResumeModule.ResumeTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject screenshot: ScreenshotModule.ScreenshotTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject timer: TimerModule.TimerTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject triage: TriageModule.TriageTheme {
        qreep: rootModulesTheme.qreep
    }

    readonly property QtObject wallpaper: WallpaperModule.WallpaperTheme {
        qreep: rootModulesTheme.qreep
    }
}
