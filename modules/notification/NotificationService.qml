import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications

Scope {
    id: rootNotificationService

    required property QtObject theme
    property var osd: null
    property var popupNotifications: []
    property var freshPopupIds: ({})
    property bool groupedByApp: true
    property var groupFoldOverrides: ({})
    readonly property var notificationValues: notifServer.trackedNotifications.values
    readonly property var notificationGroups: buildGroups(notificationValues, groupFoldOverrides)
    readonly property int notificationCount: notificationValues.length

    readonly property alias server: notifServer
    readonly property alias notifications: notifServer.trackedNotifications

    // Do not disturb: popups stay quiet, the center still collects everything,
    // and critical ones still pop. Held by you, or by a running recording so a
    // screencast does not show the world your chat. Not saved across restarts.
    property bool dndManual: false
    property bool dndRecording: false
    property bool dndFocus: false
    readonly property bool doNotDisturb: dndManual || dndRecording || dndFocus
    readonly property var dndHolders: (dndManual ? ["you"] : []).concat(dndRecording ? ["record"] : []).concat(dndFocus ? ["focus"] : [])
    // Popups held back since quiet started; reset when it ends.
    property int dndHeldCount: 0
    // App name -> how many. Names only, and only until the quiet ends.
    property var dndHeldApps: ({})

    property string pendingWindowClass: ""
    property var focusDispatchQueue: []

    signal notificationReceived(var notification)
    signal dndAcknowledged
    signal quietEnded(int count, string apps)

    Process {
        id: clientsRunner

        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: rootNotificationService.focusClientFromJson(text)
        }
    }

    Process {
        id: focusRunner

        onExited: rootNotificationService.runNextFocusDispatch()
    }

    onDoNotDisturbChanged: {
        if (doNotDisturb)
            return;

        const count = dndHeldCount;
        const apps = heldAppsText();

        dndHeldCount = 0;
        dndHeldApps = {};
        quietEnded(count, apps);
    }

    NotificationServer {
        id: notifServer

        actionsSupported: true
        actionIconsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: false
        bodyImagesSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: notification => {
            notification.tracked = true;

            if (rootNotificationService.doNotDisturb && rootNotificationService.urgencyValue(notification) !== "2") {
                const app = String(notification.appName || "").trim() || "Unknown app";

                // The count last: it is what tells the pill's card to read the apps again.
                rootNotificationService.dndHeldApps[app] = (rootNotificationService.dndHeldApps[app] || 0) + 1;
                rootNotificationService.dndHeldCount += 1;
                return;
            }

            rootNotificationService.showPopupNotification(notification);
            rootNotificationService.notificationReceived(notification);
        }
    }

    function showPopupNotification(notification) {
        const id = notificationId(notification);
        const nextNotifications = popupNotifications.filter(item => item && notificationId(item) !== id);
        const nextFreshPopupIds = Object.assign({}, freshPopupIds);

        nextFreshPopupIds[id] = true;
        freshPopupIds = nextFreshPopupIds;

        nextNotifications.unshift(snapshotNotification(notification));
        popupNotifications = nextNotifications.slice(0, theme.modules.notification.maxPopupItems);
        freshPopupClearTimer.restart();
    }

    // "Slack 3, Element 1 and 2 more apps", busiest first.
    function heldAppsText() {
        const names = Object.keys(dndHeldApps).sort((a, b) => dndHeldApps[b] - dndHeldApps[a]);
        const more = names.length - 3;

        return names.slice(0, 3).map(name => name + " " + dndHeldApps[name]).join(", ") + (more > 0 ? " and " + more + (more === 1 ? " more app" : " more apps") : "");
    }

    function setDnd(value): string {
        const text = String(value || "").trim().toLowerCase();

        if (text !== "on" && text !== "off")
            return "use on or off";

        dndManual = text === "on";
        dndAcknowledged();
        if (dndManual)
            return "do not disturb: on";
        return doNotDisturb ? "do not disturb: released; still held by " + dndHolders.join(" and ") : "do not disturb: off";
    }

    function toggleDnd(): string {
        return setDnd(dndManual ? "off" : "on");
    }

    function dndState(): string {
        return "dnd=" + doNotDisturb + " holders=" + dndHolders.join(",") + " held=" + dndHeldCount;
    }

    function popupFresh(notification) {
        const id = notificationId(notification);

        return !!freshPopupIds[id];
    }

    readonly property Timer freshPopupClearTimer: Timer {
        interval: theme.modules.notification.popupEnterDuration + 80
        repeat: false
        onTriggered: freshPopupIds = ({})
    }

    function hidePopupNotification(notification) {
        if (!notification)
            return;

        hidePopupNotificationId(notificationId(notification));
    }

    function hidePopupNotificationId(id) {
        const value = String(id || "");

        if (value.length === 0)
            return;

        popupNotifications = popupNotifications.filter(item => item && notificationId(item) !== value);
    }

    function dismissNotification(notification) {
        if (!notification)
            return;

        hidePopupNotification(notification);
        notification.dismiss();
    }

    function dismissNotificationId(id) {
        const value = String(id || "");
        const notification = findNotification(value);

        hidePopupNotificationId(value);
        if (notification)
            notification.dismiss();
    }

    function dismissAll() {
        const values = notificationValues.slice();

        popupNotifications = [];
        for (let i = 0; i < values.length; i++) {
            if (values[i])
                values[i].dismiss();
        }
    }

    function dismissGroup(group) {
        const key = String(group && group.key || "");
        const values = key.length > 0 ? notificationValues.filter(notification => groupKey(notification) === key) : [];

        for (let i = 0; i < values.length; i++) {
            if (values[i])
                dismissNotification(values[i]);
        }
    }

    function expirePopup(notification) {
        hidePopupNotification(notification);
    }

    function expirePopupId(id) {
        hidePopupNotificationId(id);
    }

    function invokePopupAction(id, actionIndex) {
        hidePopupNotificationId(id);
        invokeNotificationActionId(id, actionIndex);
    }

    function invokeNotificationActionId(id, actionIndex) {
        const notification = findNotification(id);
        const index = Number(actionIndex);

        if (!notification || index < 0)
            return;

        const actions = notification.actions || [];
        const action = actions[index];

        if (action)
            action.invoke();
    }

    // Clicking a card: run the app's own "default" action, then raise its
    // window, because a web app on Wayland often cannot raise itself.
    function activateNotificationId(id) {
        const notification = findNotification(id);

        if (!notification)
            return;

        const windowClass = appWindowClass(notification);
        const defaultAction = findDefaultAction(notification);

        hidePopupNotificationId(id);

        // invoke() can destroy the notification, so nothing touches it after.
        if (defaultAction)
            defaultAction.invoke();
        else
            notification.dismiss();

        if (windowClass.length > 0)
            focusAppWindow(windowClass);
    }

    function notificationActivatable(notification) {
        if (isSnapshot(notification))
            return !!notification.activatable;

        return !!findDefaultAction(notification) || appWindowClass(notification).length > 0;
    }

    function findDefaultAction(notification) {
        const actions = notification && notification.actions || [];

        for (let i = 0; i < actions.length; i++) {
            if (actions[i] && actions[i].identifier === "default")
                return actions[i];
        }

        return null;
    }

    function appWindowClass(notification) {
        const app = (String(notification && notification.appName || "") + " " + String(notification && notification.desktopEntry || "")).toLowerCase();
        const context = /chrome|chromium/.test(app) ? body(notification).split("\n")[0].toLowerCase() : "";
        const haystack = app + " " + context;
        const rules = theme.modules.notification.appWindows;

        for (let i = 0; i < rules.length; i++) {
            if (rules[i].matches.some(match => haystack.indexOf(match) !== -1))
                return rules[i].windowClass;
        }

        return "";
    }

    function focusAppWindow(windowClass) {
        if (clientsRunner.running)
            return;

        pendingWindowClass = windowClass;
        clientsRunner.running = true;
    }

    function focusClientFromJson(text) {
        let clients = [];

        try {
            clients = JSON.parse(text);
        } catch (error) {
            return;
        }

        const client = clients.filter(item => item.class === pendingWindowClass).sort((a, b) => a.focusHistoryID - b.focusHistoryID)[0];

        if (!client)
            return;

        const workspaceId = Number(client.workspace && client.workspace.id || 0);
        const requests = [];

        if (workspaceId > 0 && (!Hyprland.focusedWorkspace || Hyprland.focusedWorkspace.id !== workspaceId))
            requests.push(dispatchRequest("workspace", String(workspaceId)));

        requests.push(dispatchRequest("focuswindow", "address:" + client.address));
        focusDispatchQueue = requests;
        runNextFocusDispatch();
    }

    function dispatchRequest(dispatcher, argument) {
        if (!Hyprland.usingLua)
            return ["hyprctl", "dispatch", dispatcher, argument];

        const key = dispatcher === "workspace" ? "workspace" : "window";

        return ["hyprctl", "dispatch", "hl.dsp.focus({ " + key + " = \"" + argument + "\" })"];
    }

    function runNextFocusDispatch() {
        if (focusRunner.running || focusDispatchQueue.length === 0)
            return;

        const nextQueue = focusDispatchQueue.slice();

        focusRunner.command = nextQueue.shift();
        focusDispatchQueue = nextQueue;
        focusRunner.running = true;
    }

    // wl-copy instead of Quickshell.clipboardText: on Wayland that one only
    // works while a Qreep window has keyboard focus, and popups never do.
    function copyText(text) {
        Quickshell.execDetached(["wl-copy", "--", String(text || "")]);

        if (osd)
            osd.showMessage("Copied", theme.modules.osd.defaultDuration, theme.modules.notification.copyOsdPosition, "", "edit-copy-symbolic");
        else
            console.warn("Notification copy: no OSD to tell about it");
    }

    function findNotification(id) {
        const value = String(id || "");

        if (value.length === 0)
            return null;

        for (let i = 0; i < notificationValues.length; i++) {
            const notification = notificationValues[i];
            if (notification && String(notification.id) === value)
                return notification;
        }

        return null;
    }

    function notificationId(notification) {
        return String(notification && notification.id || "");
    }

    function isSnapshot(notification) {
        return !!(notification && notification.__qreepSnapshot);
    }

    function snapshotNotification(notification) {
        return {
            __qreepSnapshot: true,
            id: notificationId(notification),
            appName: appLabel(notification),
            iconName: iconName(notification),
            summary: summary(notification),
            body: body(notification),
            image: imageSource(notification),
            urgency: urgencyValue(notification),
            actions: notificationActions(notification),
            activatable: notificationActivatable(notification)
        };
    }

    function closeFromPointer(notification, modifiers) {
        if ((modifiers & Qt.ControlModifier) !== 0) {
            dismissAll();
            return;
        }

        dismissNotification(notification);
    }

    function appLabel(notification) {
        if (isSnapshot(notification))
            return String(notification.appName || "Unknown");

        const appName = String(notification && notification.appName || "").trim();
        const desktopEntry = String(notification && notification.desktopEntry || "").trim();

        if (appName.length > 0)
            return appName;

        if (desktopEntry.length > 0)
            return desktopEntry;

        return "Unknown";
    }

    function iconName(notification) {
        if (isSnapshot(notification))
            return String(notification.iconName || "dialog-information-symbolic");

        const appIcon = String(notification && notification.appIcon || "").trim();
        const desktopEntry = String(notification && notification.desktopEntry || "").trim();

        if (appIcon.length > 0)
            return appIcon;

        if (desktopEntry.length > 0)
            return desktopEntry;

        return "dialog-information-symbolic";
    }

    function summary(notification) {
        if (isSnapshot(notification))
            return String(notification.summary || appLabel(notification));

        const text = plainText(notification && notification.summary || "").trim();
        return text.length > 0 ? text : appLabel(notification);
    }

    function body(notification) {
        if (isSnapshot(notification))
            return String(notification.body || "");

        return plainText(notification && notification.body || "").trim();
    }

    function imageSource(notification) {
        return String(notification && notification.image || "");
    }

    function urgencyValue(notification) {
        return String(notification && notification.urgency || "");
    }

    function notificationActions(notification) {
        if (!notification)
            return [];

        if (isSnapshot(notification))
            return notification.actions || [];

        const actions = notification.actions || [];
        const visibleActions = [];

        for (let i = 0; i < actions.length; i++) {
            const action = actions[i];
            const text = String(action && action.text || "").trim();
            const hidden = theme.modules.notification.hiddenActionIdentifiers.indexOf(String(action && action.identifier || "")) !== -1;

            if (text.length > 0 && !hidden) {
                visibleActions.push({
                    index: i,
                    text
                });
            }
        }

        return visibleActions;
    }

    function contrastTextColor(hexColor) {
        const text = String(hexColor || "").replace("#", "");

        if (text.length !== 6)
            return theme.modules.notification.primaryTextColor;

        const red = parseInt(text.slice(0, 2), 16);
        const green = parseInt(text.slice(2, 4), 16);
        const blue = parseInt(text.slice(4, 6), 16);
        const luminance = (red * 299 + green * 587 + blue * 114) / 1000;

        return luminance > 150 ? "#20242d" : "#f4f7ff";
    }

    function groupKey(notification) {
        return appLabel(notification).toLowerCase();
    }

    function groupFolded(group) {
        const key = String(group && group.key || "");
        const override = groupFoldOverrides[key];

        return override === undefined ? true : !!override;
    }

    function toggleGroupFolded(group) {
        const key = String(group && group.key || "");

        if (key.length === 0)
            return;

        const nextOverrides = Object.assign({}, groupFoldOverrides);
        nextOverrides[key] = !groupFolded(group);
        groupFoldOverrides = nextOverrides;
    }

    function buildGroups(values, foldOverrides) {
        const groupsByKey = {};
        const groups = [];

        for (let i = 0; i < values.length; i++) {
            const notification = values[i];
            const key = groupKey(notification);

            if (!groupsByKey[key]) {
                groupsByKey[key] = {
                    key,
                    title: appLabel(notification),
                    notifications: []
                };
                groups.push(groupsByKey[key]);
            }

            groupsByKey[key].notifications.push(notification);
        }

        for (let groupIndex = 0; groupIndex < groups.length; groupIndex++) {
            const group = groups[groupIndex];
            const override = foldOverrides[group.key];
            const folded = override === undefined ? true : !!override;
            const notifications = group.notifications;

            group.folded = folded;
            group.visibleNotifications = folded && notifications.length > 1 ? [notifications[notifications.length - 1]] : notifications;
        }

        return groups;
    }

    function plainText(value) {
        return String(value || "")
            .replace(/<br\s*\/?>/gi, "\n")
            .replace(/<\/p>/gi, "\n")
            .replace(/<[^>]*>/g, "")
            .replace(/&lt;/g, "<")
            .replace(/&gt;/g, ">")
            .replace(/&amp;/g, "&")
            .replace(/&quot;/g, "\"")
            .replace(/&#39;/g, "'");
    }
}
