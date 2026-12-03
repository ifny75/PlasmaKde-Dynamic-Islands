import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NotificationManager
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasmoid
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.workspace.components as WorkspaceComponents
import "EventPolicy.js" as Events
import "Translator.js" as Tr

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    toolTipMainText: popupOpen || hiddenWhileIdle ? "" : (compactTitle || timeText)
    toolTipSubText: {
        if (popupOpen) return ""
        if (activeMode === Events.Mode.Media) return mediaArtist || mediaIdentity || ""
        if (activeMode === Events.Mode.Notification) return notificationBody || notificationApp || ""
        return ""
    }

    readonly property int compactMinWidth: 82
    readonly property int compactMaxWidth: 560
    readonly property int compactSidePadding: 18
    readonly property int compactTextMaxWidth: 420
    readonly property int compactTextWidth: Math.min(compactTextMaxWidth, Math.ceil(compactTitleMetrics.width))
    readonly property int compactLeadingWidth: activeMode === Events.Mode.Media ? (showInhibitionDot ? 86 : 68) : 24
    readonly property int compactTrailingWidth: (activeMode === Events.Mode.Notification && unreadCount > 0 ? 22 : Math.ceil(compactTimeMetrics.width)) + (showFps ? 48 : 0)
    readonly property int compactGapWidth: activeMode === Events.Mode.Media ? 24 : 16
    readonly property int compactSeparatorsWidth: moduleSeparators ? Math.max(0, compactVisibleList.length - 1) * 16 : 0
    readonly property int compactContentWidth: idleMode ? Math.ceil(compactTimeMetrics.width)
        : compactLeadingWidth + compactTextWidth + compactTrailingWidth + compactGapWidth + compactSeparatorsWidth
    readonly property int compactWidth: Math.max(compactMinWidth, Math.min(compactMaxWidth, compactContentWidth + compactSidePadding * 2))
    readonly property int expandedWidth: popupMode === Events.Mode.Media ? Plasmoid.configuration.expandedWidthMusic
        : popupMode === Events.Mode.Notification ? Plasmoid.configuration.expandedWidthNotification
        : popupMode === Events.Mode.System ? systemWidth
        : Plasmoid.configuration.expandedWidthStatus
    readonly property int systemWidthLimit: Math.min(760, popup.anchorScreen?.width ?? 760)
    readonly property int systemHeightLimit: Math.min(680, Math.round((popup.anchorScreen?.height ?? 1000) * 0.8))
    readonly property int systemWidth: Math.min(systemWidthLimit,
        Math.max(360, popup.resizeWidth || Plasmoid.configuration.quickPanelWidth || Plasmoid.configuration.expandedWidthStatus))
    readonly property int systemHeight: Math.min(systemHeightLimit, Plasmoid.configuration.quickPanelHeight)
    readonly property int compactHeight: 32
    readonly property int expandedHeight: Plasmoid.configuration.expandedHeight
    readonly property bool animationsEnabled: Plasmoid.configuration.animationsEnabled
    readonly property real animMultiplier: 100 / Math.max(40, Plasmoid.configuration.animationSpeed)
    readonly property string accent: Plasmoid.configuration.accentColor
    readonly property int cornerRadius: Plasmoid.configuration.cornerRadius
    readonly property bool backgroundEnabled: Plasmoid.configuration.backgroundEnabled
    readonly property bool borderEnabled: Plasmoid.configuration.borderEnabled
    readonly property bool followTheme: Plasmoid.configuration.followSystemTheme
    readonly property color panelBackground: !backgroundEnabled ? "transparent"
        : withAlpha(followTheme ? Kirigami.Theme.backgroundColor : Plasmoid.configuration.backgroundColor, Plasmoid.configuration.backgroundOpacity)
    readonly property color borderColor: (borderEnabled && backgroundEnabled)
        ? (followTheme ? withAlpha(Kirigami.Theme.textColor, 16) : Qt.rgba(1, 1, 1, 0.16))
        : Qt.rgba(0, 0, 0, 0)
    // Primary/secondary text colors. On a transparent panel white reads best, but
    // when the user opts into the Plasma theme we follow its text color instead.
    readonly property color textPrimary: followTheme ? Kirigami.Theme.textColor : "white"
    readonly property color textSecondary: followTheme
        ? withAlpha(Kirigami.Theme.textColor, 75)
        : Qt.rgba(1, 1, 1, 0.74)
    readonly property string sharingDotColor: Plasmoid.configuration.sharingDotColor
    readonly property string timeText: {
        let fmt = Plasmoid.configuration.use24HourClock ? "HH:mm" : "h:mm"
        if (Plasmoid.configuration.showSeconds) {
            fmt += ":ss"
        }
        if (!Plasmoid.configuration.use24HourClock) {
            fmt += " AP"
        }
        return Qt.formatTime(currentTime, fmt)
    }
    readonly property string compactTimeText: !idleMode && Plasmoid.configuration.showDate
        ? Qt.formatDate(currentTime, "ddd d") + "  " + timeText : timeText

    readonly property bool enableMedia: Plasmoid.configuration.enableMedia
    readonly property bool enableNotifications: Plasmoid.configuration.enableNotifications
    readonly property bool enableKeyboard: Plasmoid.configuration.enableKeyboard
    readonly property bool enableDownloads: Plasmoid.configuration.enableDownloads
    readonly property bool enableInhibitionIndicator: Plasmoid.configuration.enableScreenSharing
    readonly property bool enableBuild: Plasmoid.configuration.ideBuildEnabled
    readonly property bool enableSysMonitor: Plasmoid.configuration.enableSysMonitor
    readonly property bool showFps: Plasmoid.configuration.showFps
    readonly property string fpsStyle: Plasmoid.configuration.fpsStyle
    readonly property var compactOrderList: {
        const valid = ["content", "time", "fps"]
        const parts = (Plasmoid.configuration.compactOrder || "").split("-")
        let out = []
        for (let i = 0; i < parts.length; i++) {
            if (valid.indexOf(parts[i]) !== -1 && out.indexOf(parts[i]) === -1) {
                out.push(parts[i])
            }
        }
        for (let j = 0; j < valid.length; j++) {
            if (out.indexOf(valid[j]) === -1) {
                out.push(valid[j])
            }
        }
        return out
    }
    readonly property bool moduleSeparators: Plasmoid.configuration.moduleSeparators
    readonly property var compactVisibleList: {
        if (idleMode) return ["time"]

        let out = []
        for (let i = 0; i < compactOrderList.length; i++) {
            const m = compactOrderList[i]
            if (m === "time") {
                if (activeMode !== Events.Mode.Notification || unreadCount === 0) {
                    out.push(m)
                }
            } else if (m === "fps") {
                if (showFps) {
                    out.push(m)
                }
            } else {
                out.push(m)
            }
        }
        return out
    }
    readonly property real cpuUsage: sysLoader.item ? sysLoader.item.cpuUsage : 0
    readonly property real ramUsage: sysLoader.item ? sysLoader.item.ramUsage : 0
    readonly property real cpuTemp: sysLoader.item ? sysLoader.item.cpuTemp : 0
    readonly property bool showCpuStat: Plasmoid.configuration.showCpuStat
    readonly property bool showRamStat: Plasmoid.configuration.showRamStat
    readonly property bool showTempStat: Plasmoid.configuration.showTempStat
    readonly property string statsText: {
        let parts = []
        if (showCpuStat) parts.push("CPU " + Math.round(cpuUsage) + "%")
        if (showRamStat) parts.push("RAM " + Math.round(ramUsage) + "%")
        if (showTempStat && cpuTemp > 0) parts.push(Math.round(cpuTemp) + "°C")
        return parts.join("  ")
    }
    readonly property bool sysReady: statsText.length > 0 && (cpuUsage > 0 || ramUsage > 0 || cpuTemp > 0)
    readonly property int fps: fpsMeter.smoothFrameTime > 0 ? Math.round(1 / fpsMeter.smoothFrameTime) : 0

    readonly property bool hasMedia: enableMedia && mediaRepeater.count > 0
    readonly property bool mediaPlaying: hasMedia && mediaStatus === Mpris.PlaybackStatus.Playing
    readonly property bool inhibitedByApplication: notificationSettings.notificationsInhibitedByApplication
    readonly property bool notificationsSilenced: inhibitedByApplication
        || Number(notificationSettings.notificationsInhibitedUntil) > Number(currentTime)
    readonly property var notification: notificationItem ? notificationItem.entry : null
    readonly property bool hasNotification: enableNotifications && notification !== null
    readonly property int notificationActionCount: hasNotification
        ? Math.min(2, notification.actionNames.length, notification.actionLabels.length) : 0
    readonly property bool notificationPreview: hasNotification && !notificationsSilenced && notificationPulse.running
        && notification.notificationId === announcedNotificationId
    readonly property bool hasJobs: enableDownloads && jobsModel.activeJobsCount > 0
    readonly property bool showInhibitionDot: enableInhibitionIndicator && inhibitedByApplication && activeMode === Events.Mode.Media
    readonly property string activeMode: Events.compactMode({
        build: enableBuild && buildTimer.running,
        inhibited: enableInhibitionIndicator && inhibitedByApplication,
        playing: mediaPlaying,
        notification: notificationPreview,
        keyboard: enableKeyboard && keyboardTimer.running,
        downloads: hasJobs
    })
    readonly property bool idleMode: activeMode === Events.Mode.Clock
    // Keep the panel item accessible in edit mode and keep an open popup anchored.
    readonly property bool hiddenWhileIdle: Plasmoid.configuration.hideWhenIdle && idleMode
        && !popup.visible && !(Plasmoid.containment?.corona?.editMode ?? false)
    readonly property bool systemOnlyPopup: Plasmoid.configuration.quickSystemOnly
    readonly property var availablePopupModes: Events.popupModes(activeMode, hasMedia, hasNotification, hasJobs, systemOnlyPopup)
    readonly property string popupMode: systemOnlyPopup ? Events.Mode.System
        : availablePopupModes.includes(selectedPopupMode) ? selectedPopupMode : activeMode
    readonly property string compactTitle: idleMode ? "" : titleForMode(activeMode)

    property string selectedPopupMode: ""
    onAvailablePopupModesChanged: {
        if (!availablePopupModes.includes(selectedPopupMode)) selectedPopupMode = ""
    }

    property bool popupOpen: false
    property int mediaStatus: Mpris.PlaybackStatus.Stopped
    readonly property int unreadCount: notificationsModel.unreadNotificationsCount
    readonly property int jobsPercent: jobsModel.jobsPercentage
    property real mediaPosition: 0
    property real mediaLength: 0
    readonly property real mediaProgress: mediaLength > 0 ? Math.max(0, Math.min(1, mediaPosition / mediaLength)) : 0
    property date currentTime: new Date()
    property string mediaTitle: ""
    property string mediaArtist: ""
    property string mediaArtUrl: ""
    property string mediaIdentity: ""
    property Item notificationItem: null
    property double lastAnnouncementTime: Date.now()
    property double lastAnnouncementId: -1
    property double announcedNotificationId: -1
    readonly property string notificationTitle: notification ? notification.title : ""
    readonly property string notificationBody: notification ? notification.body : ""
    readonly property string notificationIcon: notification ? notification.icon : "notifications"
    readonly property string notificationApp: notification ? notification.applicationName : ""
    property string keyboardShortName: ""
    property string keyboardLongName: ""
    property bool keyboardReady: false
    property var mediaContainer: null
    property bool buildSuccess: true
    property string buildLabel: ""
    property string buildApp: ""

    Layout.minimumWidth: Layout.preferredWidth
    Layout.minimumHeight: Layout.preferredHeight
    Layout.preferredWidth: hiddenWhileIdle ? 0 : compactWidth
    Layout.preferredHeight: hiddenWhileIdle ? 0 : compactHeight
    Layout.maximumWidth: Layout.preferredWidth
    Layout.maximumHeight: Layout.preferredHeight

    implicitWidth: Layout.preferredWidth
    implicitHeight: Layout.preferredHeight

    TextMetrics {
        id: compactTitleMetrics
        text: root.compactTitle
        font.pointSize: 12
        font.weight: Font.Medium
    }

    TextMetrics {
        id: compactTimeMetrics
        text: root.compactTimeText
        font.pointSize: 16
        font.weight: Font.Medium
    }

    // Isolated in its own file so an unavailable sensors module can never break
    // the whole widget — the Loader just fails and stats fall back to the clock.
    Loader {
        id: sysLoader
        active: popup.visible && ((root.enableSysMonitor && root.popupMode === Events.Mode.Clock)
            || (root.popupMode === Events.Mode.System && Plasmoid.configuration.quickControls.split(",").includes("load")))
        source: "SystemMonitor.qml"
    }

    FrameAnimation {
        id: fpsMeter
        running: root.showFps && (!root.idleMode || (popup.visible && root.popupMode === Events.Mode.Clock))
    }

    function dur(ms) {
        return animationsEnabled ? Math.round(ms * animMultiplier) : 0
    }

    function withAlpha(hex, percent) {
        const c = Qt.lighter(hex, 1.0)
        return Qt.rgba(c.r, c.g, c.b, Math.max(0, Math.min(100, percent)) / 100)
    }

    function setMedia(roleModel) {
        mediaTitle = roleModel.track || ""
        mediaArtist = roleModel.artist || roleModel.identity || ""
        mediaArtUrl = roleModel.artUrl || ""
        mediaIdentity = roleModel.identity || ""
        mediaStatus = roleModel.playbackStatus
        mediaPosition = roleModel.position || 0
        mediaLength = roleModel.length || 0
        mediaContainer = roleModel.container
    }

    function titleForMode(mode) {
        switch (mode) {
        case Events.Mode.Media: return mediaTitle || Tr.t("Music")
        case Events.Mode.Notification: return notificationTitle || Tr.t("Notification")
        case Events.Mode.Keyboard: return keyboardLongName || keyboardShortName || Tr.t("Keyboard layout")
        case Events.Mode.Downloads: return Tr.t("Download active")
        case Events.Mode.Inhibited: return Tr.t("Notifications paused")
        case Events.Mode.Build: return buildLabel || (buildSuccess ? Tr.t("Build succeeded") : Tr.t("Build failed"))
        default: return timeText
        }
    }

    function popupTabLabel(mode) {
        switch (mode) {
        case Events.Mode.Media: return Tr.t("Music")
        case Events.Mode.Notification: return Tr.t("Notifications")
        case Events.Mode.Downloads: return Tr.t("Downloads")
        case Events.Mode.System: return Tr.t("System")
        case Events.Mode.Clock: return Tr.t("Clock")
        default: return Tr.t("Status")
        }
    }

    function currentNotificationIndex(expectedId) {
        if (!hasNotification || notification.notificationId !== expectedId) return null
        const index = notificationsModel.index(notificationItem.index, 0)
        return notificationsModel.data(index, NotificationManager.Notifications.IdRole) === expectedId ? index : null
    }

    function dismissNotification(expectedId) {
        const index = currentNotificationIndex(expectedId)
        if (index !== null && notification.closable) {
            notificationsModel.close(index)
            notificationPulse.stop()
        }
    }

    function activateNotification(expectedId) {
        const index = currentNotificationIndex(expectedId)
        if (index !== null && notification.hasDefaultAction) {
            notificationsModel.invokeDefaultAction(index)
            closePopup()
        }
    }

    function invokeNotificationAction(expectedId, actionName) {
        const index = currentNotificationIndex(expectedId)
        if (index !== null && notification.actionNames.includes(actionName)) {
            notificationsModel.invokeAction(index, actionName)
            closePopup()
        }
    }

    // Scroll over the capsule controls the active media player: volume when the
    // player exposes it, otherwise skip to the next/previous track.
    function handleWheel(deltaY) {
        if (activeMode !== Events.Mode.Media || !mediaContainer || deltaY === 0) {
            return false
        }
        const up = deltaY > 0
        if (typeof mediaContainer.volume === "number") {
            const step = 0.05
            mediaContainer.volume = Math.max(0, Math.min(1, mediaContainer.volume + (up ? step : -step)))
        } else if (up) {
            mediaContainer.Next()
        } else {
            mediaContainer.Previous()
        }
        return true
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            root.currentTime = new Date()
            if (root.mediaContainer && root.mediaPlaying) {
                root.mediaContainer.updatePosition()
            }
        }
    }

    Timer {
        id: keyboardTimer
        interval: 3000
    }

    Timer {
        id: notificationPulse
        interval: 15000
    }

    Timer {
        id: buildTimer
        interval: 6000
    }

    function announceNotification() {
        const entry = notification
        if (!entry || !Number.isFinite(entry.timestamp) || entry.timestamp < lastAnnouncementTime
                || (entry.timestamp === lastAnnouncementTime && entry.notificationId <= lastAnnouncementId)) return
        lastAnnouncementTime = entry.timestamp
        lastAnnouncementId = entry.notificationId
        if (notificationsSilenced) return

        const result = enableBuild ? Events.buildResult(entry.desktopEntry, entry.applicationName, entry.title, entry.body) : ""
        if (result !== "") {
            buildSuccess = result === "succeeded"
            buildApp = entry.applicationName || "IntelliJ IDEA"
            buildLabel = entry.title
            buildTimer.restart()
        } else if (enableNotifications) {
            announcedNotificationId = entry.notificationId
            notificationPulse.restart()
        }
    }

    Timer {
        id: popupCloseTimer
        interval: root.dur(170)
        onTriggered: popup.visible = false
    }

    function openPopup() {
        popupCloseTimer.stop()
        selectedPopupMode = systemOnlyPopup ? Events.Mode.System : activeMode
        popup.resizeLeft = null
        popup.resizeWidth = 0
        const origin = root.mapToGlobal(0, 0)
        popup.anchorRect = Qt.rect(origin.x, origin.y, root.width, root.height)
        popup.visible = true
        popupOpen = true
    }

    function closePopup() {
        popupOpen = false
        if (animationsEnabled) popupCloseTimer.restart()
        else popup.visible = false
    }

    function togglePopup() {
        if (popupOpen) {
            closePopup()
        } else {
            openPopup()
        }
    }

    WorkspaceComponents.KeyboardLayoutSwitcher {
        id: keyboardLayoutSwitcher

        width: 1
        height: 1
        visible: false
        acceptedButtons: Qt.NoButton

        readonly property string currentShortName: layoutNames.shortName || layoutNames.displayName || ""
        readonly property string currentLongName: layoutNames.longName || layoutNames.displayName || currentShortName

        Component.onCompleted: root.updateKeyboardLayout(false)
        onCurrentShortNameChanged: root.updateKeyboardLayout(root.keyboardReady)
    }

    function updateKeyboardLayout(announce) {
        keyboardShortName = normalizeLayoutName(keyboardLayoutSwitcher.currentShortName)
        keyboardLongName = keyboardLayoutSwitcher.currentLongName
        if (announce && enableKeyboard && keyboardShortName.length > 0) {
            keyboardTimer.restart()
        }
        keyboardReady = true
    }

    function normalizeLayoutName(name) {
        const lower = (name || "").toLowerCase()
        if (lower === "us" || lower === "en" || lower.indexOf("english") !== -1) {
            return "Eng"
        }
        if (lower === "ru" || lower.indexOf("russian") !== -1 || lower.indexOf("рус") !== -1) {
            return "Ru"
        }
        return name || ""
    }

    NotificationManager.Settings {
        id: notificationSettings
    }

    NotificationManager.Notifications {
        id: notificationsModel
        limit: 1
        showExpired: true
        showDismissed: false
        showNotifications: root.enableNotifications || root.enableBuild
        showJobs: false
        sortMode: NotificationManager.Notifications.SortByDate
        sortOrder: Qt.DescendingOrder
        groupMode: NotificationManager.Notifications.GroupDisabled
    }

    NotificationManager.Notifications {
        id: jobsModel
        showNotifications: false
        showJobs: root.enableDownloads
        showExpired: false
        showDismissed: false
        groupMode: NotificationManager.Notifications.GroupDisabled
    }

    Repeater {
        model: notificationsModel
        onItemAdded: (index, item) => {
            root.notificationItem = item
            root.announceNotification()
        }
        onItemRemoved: (index, item) => {
            if (root.notificationItem === item) root.notificationItem = null
        }

        Item {
            id: notificationDelegate
            required property int index
            required property var model
            visible: false

            readonly property var entry: ({
                notificationId: model.notificationId,
                timestamp: Number(model.updated) || Number(model.created),
                desktopEntry: model.desktopEntry || "",
                applicationName: model.applicationName || "",
                title: model.summary || model.applicationName || "",
                body: model.body || "",
                icon: model.applicationIconName || model.iconName || "notifications",
                actionNames: model.actionNames || [],
                actionLabels: model.actionLabels || [],
                hasDefaultAction: model.hasDefaultAction || false,
                closable: model.closable || false
            })

            onEntryChanged: {
                if (root.notificationItem === notificationDelegate) Qt.callLater(root.announceNotification)
            }
        }
    }

    Repeater {
        id: mediaRepeater

        model: Mpris.MultiplexerModel {
        }

        Item {
            readonly property string trackValue: model.track || ""
            readonly property string artistValue: model.artist || ""
            readonly property string artValue: model.artUrl || ""
            readonly property int statusValue: model.playbackStatus
            readonly property real positionValue: model.position || 0
            readonly property real lengthValue: model.length || 0

            visible: false
            Component.onCompleted: {
                if (index === 0) {
                    root.setMedia(model)
                }
            }
            onTrackValueChanged: if (index === 0) root.setMedia(model)
            onArtistValueChanged: if (index === 0) root.setMedia(model)
            onArtValueChanged: if (index === 0) root.setMedia(model)
            onPositionValueChanged: if (index === 0) root.setMedia(model)
            onLengthValueChanged: if (index === 0) root.setMedia(model)
            readonly property var containerValue: model.container
            onContainerValueChanged: if (index === 0) root.setMedia(model)
            onStatusValueChanged: if (index === 0) root.setMedia(model)
        }
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        enabled: !root.hiddenWhileIdle
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        property double pressedNotificationId: -1
        onPressed: (mouse) => {
            pressedNotificationId = mouse.button === Qt.MiddleButton && root.notificationPreview
                ? root.notification.notificationId : -1
        }
        onClicked: (mouse) => {
            if (mouse.button === Qt.MiddleButton) {
                if (root.activeMode === Events.Mode.Notification) root.dismissNotification(pressedNotificationId)
                return
            }
            root.togglePopup()
        }
        onWheel: (wheel) => { wheel.accepted = root.handleWheel(wheel.angleDelta.y) }
    }

    onActiveModeChanged: if (animationsEnabled) islandPop.restart()

    Rectangle {
        id: island

        anchors.centerIn: parent
        visible: !root.hiddenWhileIdle
        width: root.compactWidth
        height: root.compactHeight
        radius: height / 2
        color: "transparent"
        border.width: 0
        transformOrigin: Item.Center

        Behavior on color { ColorAnimation { duration: root.animationsEnabled ? Math.round(160 * root.animMultiplier) : 0 } }
        Behavior on opacity { NumberAnimation { duration: root.animationsEnabled ? Math.round(140 * root.animMultiplier) : 0; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: root.animationsEnabled ? Math.round(220 * root.animMultiplier) : 0; easing.type: Easing.OutCubic } }

        SequentialAnimation {
            id: islandPop

            NumberAnimation { target: island; property: "scale"; to: 1.06; duration: root.animationsEnabled ? Math.round(110 * root.animMultiplier) : 0; easing.type: Easing.OutCubic }
            NumberAnimation { target: island; property: "scale"; to: 1.0; duration: root.animationsEnabled ? Math.round(170 * root.animMultiplier) : 0; easing.type: Easing.OutBack }
        }

        Loader {
            id: compactLoader

            anchors.fill: parent
            active: !root.hiddenWhileIdle
            sourceComponent: compactContent

            onLoaded: {
                item.opacity = 0
                item.scale = 0.96
                compactFade.target = item
                compactScale.target = item
                compactFade.restart()
                compactScale.restart()
            }
        }

        NumberAnimation {
            id: compactFade
            property: "opacity"
            to: 1
            duration: root.animationsEnabled ? Math.round(120 * root.animMultiplier) : 0
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            id: compactScale
            property: "scale"
            to: 1
            duration: root.animationsEnabled ? Math.round(160 * root.animMultiplier) : 0
            easing.type: Easing.OutCubic
        }
    }

    PlasmaCore.Dialog {
        id: popup

        // Floating dialogs use no panel slide effect. Place this window in screen coordinates.
        transientParent: root.Window.window
        location: PlasmaCore.Types.Floating
        visible: false
        width: popupContent.width
        height: popupContent.height
        property rect anchorRect
        property var resizeLeft: null
        property int resizeWidth: 0
        readonly property int gap: Plasmoid.configuration.popupGap
        readonly property var anchorScreen: transientParent ? transientParent.screen : null
        x: {
            let left = anchorRect.x + (anchorRect.width - width) / 2
            if (Plasmoid.location === PlasmaCore.Types.LeftEdge) left = anchorRect.x + anchorRect.width + gap
            if (Plasmoid.location === PlasmaCore.Types.RightEdge) left = anchorRect.x - width - gap
            if (root.popupMode === Events.Mode.System && resizeLeft !== null) left = resizeLeft
            if (!anchorScreen) return Math.round(left)
            return Math.round(Math.max(anchorScreen.virtualX, Math.min(left, anchorScreen.virtualX + anchorScreen.width - width)))
        }
        y: {
            let top = anchorRect.y + (anchorRect.height - height) / 2
            if (Plasmoid.location === PlasmaCore.Types.TopEdge) {
                top = anchorRect.y + anchorRect.height + gap
            } else if (Plasmoid.location !== PlasmaCore.Types.LeftEdge && Plasmoid.location !== PlasmaCore.Types.RightEdge) {
                top = anchorRect.y - height - gap
                if (top < anchorScreen?.virtualY && Plasmoid.location !== PlasmaCore.Types.BottomEdge) {
                    top = anchorRect.y + anchorRect.height + gap
                }
            }
            if (!anchorScreen) return Math.round(top)
            return Math.round(Math.max(anchorScreen.virtualY, Math.min(top, anchorScreen.virtualY + anchorScreen.height - height)))
        }
        hideOnWindowDeactivate: true
        backgroundHints: PlasmaCore.Dialog.NoBackground

        Component.onCompleted: flags = flags | Qt.WindowStaysOnTopHint

        // Visibility is driven imperatively (openPopup/closePopup). If the window
        // manager hides the dialog itself (e.g. losing focus while switching
        // monitors) reset the open state so it cannot linger on another screen.
        onVisibleChanged: {
            if (!visible) {
                popupCloseTimer.stop()
                root.popupOpen = false
            }
        }

        mainItem: Item {
            id: popupContent

            width: root.expandedWidth
            height: contentHeight + 38
            readonly property int contentHeight: {
                switch (root.popupMode) {
                case Events.Mode.System:
                    return root.systemHeight - 38
                case Events.Mode.Media:
                    return Math.max(root.expandedHeight, 88)
                case Events.Mode.Notification:
                    return root.notificationActionCount > 0 ? Math.max(root.expandedHeight, 112) : root.expandedHeight
                default:
                    return root.expandedHeight
                }
            }
            opacity: root.popupOpen ? 1 : 0

            Behavior on opacity { NumberAnimation { duration: root.dur(130); easing.type: Easing.OutCubic } }

            Shortcut {
                sequence: "Escape"
                enabled: root.popupOpen
                onActivated: root.closePopup()
            }

            Rectangle {
                anchors.fill: parent
                radius: root.cornerRadius
                color: root.panelBackground
                border.width: root.borderEnabled && root.backgroundEnabled ? 1 : 0
                border.color: root.borderColor

                Loader {
                    id: expandedLoader

                    anchors.fill: parent
                    active: popup.visible
                    sourceComponent: expandedContent
                }

                SystemResizeEdge { leftEdge: true }
                SystemResizeEdge { leftEdge: false }
            }
        }
    }

    Component {
        id: compactContent

        RowLayout {
            id: compactLayout

            anchors.fill: parent
            anchors.leftMargin: root.compactSidePadding
            anchors.rightMargin: root.compactSidePadding
            spacing: root.moduleSeparators ? 6 : 8

            Repeater {
                model: root.compactVisibleList

                RowLayout {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.fillWidth: root.idleMode || modelData === "content"
                    spacing: root.moduleSeparators ? 6 : 8

                    PlasmaComponents.Label {
                        visible: index > 0 && root.moduleSeparators
                        text: "/"
                        color: Qt.rgba(1, 1, 1, 0.4)
                        font.pointSize: 15
                        font.weight: Font.Light
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Loader {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.fillWidth: root.idleMode || modelData === "content"
                        sourceComponent: modelData === "time" ? compactTimeBlock
                                       : modelData === "fps" ? compactFpsBlock
                                       : compactContentBlock
                    }
                }
            }
        }
    }

    Component {
        id: compactContentBlock

        RowLayout {
            spacing: 8

            Rectangle {
                id: inhibitionDot
                visible: root.showInhibitionDot
                Layout.preferredWidth: 10
                Layout.preferredHeight: 10
                radius: 5
                color: root.sharingDotColor
                transformOrigin: Item.Center

                SequentialAnimation on opacity {
                    running: inhibitionDot.visible && root.animationsEnabled
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.45; duration: root.dur(700); easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: root.dur(700); easing.type: Easing.InOutSine }
                }
            }

            SoundBars {
                visible: root.activeMode === Events.Mode.Media
                playing: root.mediaPlaying
                Layout.preferredWidth: 30
                Layout.preferredHeight: 26
            }

            Item {
                visible: root.activeMode === Events.Mode.Media
                Layout.preferredWidth: 6
                Layout.preferredHeight: 1
            }

            MediaCompactIcon {
                visible: root.activeMode === Events.Mode.Media
                artUrl: root.mediaArtUrl
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
            }

            StatusIcon {
                visible: root.activeMode !== Events.Mode.Media && !root.idleMode
                mode: root.activeMode
                iconName: mode === Events.Mode.Notification ? root.notificationIcon : root.statusIconName(mode)
                Layout.preferredWidth: 24
                Layout.preferredHeight: 24
            }

            PlasmaComponents.Label {
                text: root.compactTitle
                visible: !root.idleMode && text.length > 0
                color: root.textPrimary
                font.pointSize: 12
                font.weight: Font.Medium
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.maximumWidth: root.compactTextMaxWidth
            }

            Rectangle {
                id: unreadBadge
                visible: root.activeMode === Events.Mode.Notification && root.unreadCount > 0
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
                radius: 6
                color: root.accent
                transformOrigin: Item.Center

                SequentialAnimation on scale {
                    running: unreadBadge.visible && notificationPulse.running && root.animationsEnabled
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.18; duration: root.dur(520); easing.type: Easing.OutCubic }
                    NumberAnimation { to: 1.0; duration: root.dur(520); easing.type: Easing.InCubic }
                }

                PlasmaComponents.Label {
                    anchors.centerIn: parent
                    text: root.unreadCount
                    color: "white"
                    font.bold: true
                }
            }
        }
    }

    Component {
        id: compactTimeBlock

        PlasmaComponents.Label {
            text: root.compactTimeText
            color: root.textPrimary
            horizontalAlignment: root.idleMode ? Text.AlignHCenter : Text.AlignLeft
            font.pointSize: 16
            font.weight: Font.Medium
        }
    }

    Component {
        id: compactFpsBlock

        PlasmaComponents.Label {
            text: root.fps + " fps"
            color: root.fpsStyle === "plain" ? root.textPrimary : root.accent
            font.pointSize: root.fpsStyle === "plain" ? 14 : 9
            font.weight: root.fpsStyle === "plain" ? Font.Medium : Font.Bold
        }
    }

    Component {
        id: expandedContent

        Item {
            RowLayout {
                id: eventSelector

                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 14
                anchors.rightMargin: 8
                height: 38
                spacing: 2

                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: root.popupTabLabel(root.popupMode)
                    color: root.textPrimary
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Repeater {
                    model: root.availablePopupModes.length > 1 ? root.availablePopupModes : []

                    PlasmaComponents.ToolButton {
                        required property string modelData

                        Layout.preferredWidth: root.availablePopupModes.length > 5 ? 24 : 28
                        Layout.preferredHeight: 28
                        text: root.popupTabLabel(modelData)
                        icon.name: root.statusIconName(modelData)
                        display: QQC2.AbstractButton.IconOnly
                        checkable: true
                        checked: root.popupMode === modelData
                        autoExclusive: true
                        onClicked: root.selectedPopupMode = modelData
                        QQC2.ToolTip.visible: hovered
                        QQC2.ToolTip.text: text
                    }
                }

                PlasmaComponents.ToolButton {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    text: Tr.t("Close")
                    icon.name: "window-close"
                    display: QQC2.AbstractButton.IconOnly
                    onClicked: root.closePopup()
                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.text: text
                }
            }

            Rectangle {
                anchors.top: eventSelector.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 12
                anchors.topMargin: 0
                height: 1
                color: root.withAlpha(root.textPrimary, 16)
            }

            Loader {
                anchors.top: eventSelector.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                sourceComponent: {
                    if (root.popupMode === Events.Mode.Media) return musicExpanded
                    if (root.popupMode === Events.Mode.Notification) return notificationExpanded
                    if (root.popupMode === Events.Mode.System) return quickSettingsExpanded
                    if (root.popupMode === Events.Mode.Clock) return clockExpanded
                    return statusExpanded
                }
            }
        }
    }

    Component {
        id: quickSettingsExpanded

        QuickSettings {
            applet: root
            mediaArtwork: quickMediaArtwork
            foreground: root.textPrimary
            secondary: root.textSecondary
            accent: root.accent
            monitor: sysLoader.item
            panelWidth: root.systemWidth
            panelHeight: root.systemHeight
            maximumPanelWidth: root.systemWidthLimit
            maximumPanelHeight: root.systemHeightLimit
        }
    }

    Component {
        id: quickMediaArtwork

        MediaCompactIcon { artUrl: root.mediaArtUrl }
    }

    component SystemResizeEdge: MouseArea {
        id: edge

        required property bool leftEdge
        property real pressX
        property int startWidth
        property int startLeft
        property var previousLeft
        readonly property int minWidth: Math.min(360, root.systemWidthLimit)

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: leftEdge ? parent.left : undefined
        anchors.right: leftEdge ? undefined : parent.right
        width: 7
        z: 2
        enabled: root.popupOpen && root.popupMode === Events.Mode.System
        visible: enabled
        hoverEnabled: true
        cursorShape: Qt.SizeHorCursor
        preventStealing: true

        Rectangle {
            anchors.centerIn: parent
            width: 2
            height: Math.min(28, parent.height)
            radius: 1
            color: root.accent
            visible: edge.containsMouse || edge.pressed
        }

        onPressed: mouse => {
            pressX = mapToGlobal(mouse.x, mouse.y).x
            startWidth = popup.width
            startLeft = popup.x
            previousLeft = popup.resizeLeft
        }
        onPositionChanged: mouse => {
            if (!pressed) return
            const dx = mapToGlobal(mouse.x, mouse.y).x - pressX
            const screen = popup.anchorScreen
            const available = !screen ? root.systemWidthLimit : leftEdge
                ? startLeft + startWidth - screen.virtualX : screen.virtualX + screen.width - startLeft
            const limit = Math.min(root.systemWidthLimit, available)
            const width = Math.round(Math.max(minWidth, Math.min(limit, startWidth + (leftEdge ? -dx : dx))))
            popup.resizeLeft = leftEdge ? startLeft + startWidth - width : startLeft
            popup.resizeWidth = width
        }
        onReleased: {
            if (popup.resizeWidth > 0) Plasmoid.configuration.quickPanelWidth = popup.resizeWidth
            popup.resizeWidth = 0
        }
        onCanceled: {
            popup.resizeLeft = previousLeft
            popup.resizeWidth = 0
        }
    }

    Component {
        id: clockExpanded

        Item {
            RowLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 16
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 2

                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        text: root.timeText
                        color: root.textPrimary
                        font.pointSize: 24
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        text: Qt.formatDate(root.currentTime, "dddd, d MMMM")
                        color: root.textSecondary
                        elide: Text.ElideRight
                    }
                }

                ColumnLayout {
                    id: clockDetails
                    readonly property bool showStats: root.enableSysMonitor && root.sysReady
                    visible: showStats || root.showFps
                    Layout.maximumWidth: parent.width * 0.48
                    spacing: 2

                    PlasmaComponents.Label {
                        visible: clockDetails.showStats
                        Layout.fillWidth: true
                        text: root.statsText
                        color: root.textSecondary
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignRight
                    }

                    PlasmaComponents.Label {
                        visible: root.showFps
                        Layout.alignment: Qt.AlignRight
                        text: root.fps + " fps"
                        color: root.fpsStyle === "plain" ? root.textPrimary : root.accent
                    }
                }
            }
        }
    }

    Component {
        id: musicExpanded

        Item {
            RowLayout {
                anchors.fill: parent
                anchors.margins: 16
                anchors.topMargin: 8
                anchors.bottomMargin: 8
                spacing: 14

                MediaCompactIcon {
                    artUrl: root.mediaArtUrl
                    Layout.preferredWidth: 52
                    Layout.preferredHeight: 52
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 2

                            PlasmaComponents.Label {
                                Layout.fillWidth: true
                                text: root.mediaTitle || Tr.t("No title")
                                color: root.textPrimary
                                font.pointSize: 14
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                            }

                            PlasmaComponents.Label {
                                Layout.fillWidth: true
                                text: root.mediaArtist || root.mediaIdentity || Tr.t("Media player")
                                color: root.textSecondary
                                font.pointSize: 10
                                elide: Text.ElideRight
                            }
                        }

                        SoundBars {
                            Layout.preferredWidth: 40
                            Layout.preferredHeight: 28
                            playing: root.mediaPlaying
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 5
                            radius: 3
                            color: Qt.rgba(1, 1, 1, 0.22)

                            Rectangle {
                                width: parent.width * root.mediaProgress
                                height: parent.height
                                radius: parent.radius
                                color: root.accent

                                Behavior on width { NumberAnimation { duration: root.dur(220); easing.type: Easing.OutCubic } }
                            }
                        }

                        Row {
                            spacing: 14

                            Kirigami.Icon {
                                source: "media-skip-backward"
                                width: 24
                                height: 24
                                anchors.verticalCenter: parent.verticalCenter
                                opacity: root.mediaContainer ? 1 : 0.35

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: if (root.mediaContainer) root.mediaContainer.Previous()
                                }
                            }

                            Kirigami.Icon {
                                source: root.mediaPlaying ? "media-playback-pause" : "media-playback-start"
                                width: 26
                                height: 26
                                anchors.verticalCenter: parent.verticalCenter
                                opacity: root.mediaContainer ? 1 : 0.35

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: if (root.mediaContainer) root.mediaContainer.PlayPause()
                                }
                            }

                            Kirigami.Icon {
                                source: "media-skip-forward"
                                width: 24
                                height: 24
                                anchors.verticalCenter: parent.verticalCenter
                                opacity: root.mediaContainer ? 1 : 0.35

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: if (root.mediaContainer) root.mediaContainer.Next()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: notificationExpanded

        Item {
            id: notifRoot
            anchors.fill: parent

            readonly property bool hasActions: root.notificationActionCount > 0

            Item {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: notifRoot.hasActions ? notifActions.top : parent.bottom
                anchors.margins: 16
                anchors.topMargin: 8
                anchors.bottomMargin: 8

                RowLayout {
                    anchors.fill: parent
                    spacing: 12

                    StatusIcon {
                        Layout.preferredWidth: 40
                        Layout.preferredHeight: 40
                        mode: Events.Mode.Notification
                        iconName: root.notificationIcon
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 3

                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: root.notificationTitle || Tr.t("Notification")
                            color: root.textPrimary
                            font.pointSize: 13
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }

                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: root.notificationBody || root.notificationApp || (root.unreadCount > 0 ? Tr.tr("%1 unread", root.unreadCount) : Tr.t("New notification"))
                            color: root.textSecondary
                            font.pointSize: 10
                            wrapMode: Text.Wrap
                            maximumLineCount: notifRoot.hasActions ? Math.min(2, Plasmoid.configuration.notificationBodyLines) : Plasmoid.configuration.notificationBodyLines
                            elide: Text.ElideRight
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    property double pressedNotificationId: -1
                    enabled: root.hasNotification && root.notification.hasDefaultAction
                    onPressed: pressedNotificationId = root.notification.notificationId
                    onClicked: root.activateNotification(pressedNotificationId)
                }
            }

            RowLayout {
                id: notifActions
                visible: notifRoot.hasActions
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                spacing: 8

                Repeater {
                    model: root.notificationActionCount

                    PlasmaComponents.Button {
                        id: notificationButton
                        required property int index

                        property double pressedNotificationId: -1
                        property string pressedActionName: ""
                        text: root.hasNotification ? root.notification.actionLabels[index] || "" : ""
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        contentItem: PlasmaComponents.Label {
                            text: notificationButton.text
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        onPressed: {
                            if (!root.hasNotification) return
                            pressedNotificationId = root.notification.notificationId
                            pressedActionName = root.notification.actionNames[index]
                        }
                        onClicked: root.invokeNotificationAction(pressedNotificationId, pressedActionName)
                    }
                }
            }
        }
    }

    Component {
        id: statusExpanded

        Item {
            id: statusRoot
            anchors.fill: parent

            readonly property bool showingBuild: root.popupMode === Events.Mode.Build
            readonly property bool showingDownloads: root.popupMode === Events.Mode.Downloads
            readonly property bool hasProgress: showingBuild || showingDownloads

            StatusIcon {
                id: statusIcon
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                width: 44
                height: 44
                mode: root.popupMode
            }

            Column {
                anchors.left: statusIcon.right
                anchors.leftMargin: 14
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5

                PlasmaComponents.Label {
                    width: parent.width
                    text: root.titleForMode(root.popupMode)
                    color: root.textPrimary
                    font.pointSize: 13
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }

                PlasmaComponents.Label {
                    width: parent.width
                    text: {
                        switch (root.popupMode) {
                        case Events.Mode.Keyboard: return Tr.t("Keyboard layout")
                        case Events.Mode.Downloads: return Tr.tr("%1% complete", root.jobsPercent)
                        case Events.Mode.Inhibited: return Tr.t("An application paused notifications")
                        case Events.Mode.Build: return root.buildApp + " · " + (root.buildSuccess ? Tr.t("success") : Tr.t("failed"))
                        default: return Qt.formatDate(root.currentTime, "dddd, d MMMM")
                        }
                    }
                    color: root.textSecondary
                    font.pointSize: 10
                    elide: Text.ElideRight
                }

                Rectangle {
                    visible: statusRoot.hasProgress
                    width: parent.width
                    height: 5
                    radius: 3
                    color: Qt.rgba(1, 1, 1, 0.18)

                    Rectangle {
                        width: parent.width * (statusRoot.showingBuild ? 1 : Math.max(0, Math.min(100, root.jobsPercent)) / 100)
                        height: parent.height
                        radius: parent.radius
                        color: statusRoot.showingBuild ? (root.buildSuccess ? "#55e36a" : "#ff4f6f") : root.accent

                        Behavior on width { NumberAnimation { duration: root.dur(260); easing.type: Easing.OutCubic } }
                    }
                }
            }
        }
    }

    function statusIconName(mode) {
        switch (mode) {
        case Events.Mode.Media: return "audio-x-generic"
        case Events.Mode.Notification: return "notifications"
        case Events.Mode.Keyboard: return "input-keyboard"
        case Events.Mode.Downloads: return "download"
        case Events.Mode.Inhibited: return "notifications-disabled"
        case Events.Mode.Build: return buildSuccess ? "emblem-success" : "emblem-error"
        case Events.Mode.System: return "configure-symbolic"
        default: return "chronometer"
        }
    }

    component StatusIcon: Item {
        property string mode: Events.Mode.Clock
        property string iconName: root.statusIconName(mode)

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: {
                switch (mode) {
                case Events.Mode.Notification: return "#2da6e8"
                case Events.Mode.Keyboard: return Qt.rgba(0.5, 0.56, 0.68, 0.38)
                case Events.Mode.Downloads: return Qt.rgba(0.12, 0.6, 0.95, 0.34)
                case Events.Mode.Inhibited: return root.withAlpha(root.sharingDotColor, 28)
                case Events.Mode.Build: return root.buildSuccess ? Qt.rgba(0.33, 0.89, 0.41, 0.30) : Qt.rgba(0.92, 0.30, 0.36, 0.32)
                default: return Qt.rgba(0.55, 0.4, 1, 0.3)
                }
            }

            Behavior on color { ColorAnimation { duration: root.dur(160) } }
        }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: parent.width * 0.62
            height: width
            source: iconName
        }
    }

    component MediaCompactIcon: Item {
        property string artUrl: ""

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: Qt.rgba(1, 1, 1, 0.12)
            visible: artUrl.length === 0

            Kirigami.Icon {
                anchors.centerIn: parent
                width: parent.width * 0.7
                height: width
                source: "audio-x-generic"
            }
        }

        Image {
            anchors.fill: parent
            visible: artUrl.length > 0
            source: artUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }

    component SoundBars: Row {
        property bool playing: false

        spacing: 5
        width: 44
        height: 34

        Repeater {
            model: [18, 27, 14, 24, 20]

            Rectangle {
                id: bar

                width: 4
                height: modelData
                y: (parent.height - height) / 2
                radius: 2
                color: root.textPrimary
                opacity: playing ? 0.9 : 0.55
                transformOrigin: Item.Center
                transform: Scale {
                    id: barScale
                    origin.x: bar.width / 2
                    origin.y: bar.height / 2
                    xScale: 1
                    yScale: playing ? 1 : 0.45

                    SequentialAnimation on yScale {
                        running: playing && root.animationsEnabled && bar.visible
                        loops: Animation.Infinite
                        NumberAnimation {
                            to: 0.35 + ((index * 17) % 45) / 100
                            duration: root.dur(260 + index * 45)
                            easing.type: Easing.InOutSine
                        }
                        NumberAnimation {
                            to: 1
                            duration: root.dur(260 + index * 45)
                            easing.type: Easing.InOutSine
                        }
                    }
                }
            }
        }
    }
}
