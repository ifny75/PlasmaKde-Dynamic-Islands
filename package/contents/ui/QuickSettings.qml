import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQml.Models
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasmoid
import "QuickSettingsPolicy.js" as Policy
import "Translator.js" as Tr

Item {
    id: page

    required property color foreground
    required property color secondary
    required property color accent
    required property Item applet
    required property int panelWidth
    required property int panelHeight
    required property int maximumPanelWidth
    required property int maximumPanelHeight
    property Item monitor: null
    required property Component mediaArtwork
    property bool editing: false
    property string gestureKey: ""
    property bool resizing: false
    property point pointerOrigin
    property point pointerScene
    property point dragOffset
    property var previewCell: null
    readonly property int columns: 4
    readonly property int gap: 8
    readonly property int rowHeight: 48
    readonly property real columnStep: (grid.width + gap) / columns
    readonly property int rowStep: rowHeight + gap
    readonly property var enabledControls: Plasmoid.configuration.quickControls.split(",")
    readonly property var controls: ({
        load: { title: Tr.t("System load"), icon: "utilities-system-monitor", content: loadTile, width: 2, height: 2, minHeight: 2 },
        wifi: { title: "Wi-Fi", icon: "network-wireless-symbolic", content: wifiTile, compact: compactWifi,
            settings: "kcm_networkmanagement", width: 2, height: 1, minHeight: 1 },
        bluetooth: { title: "Bluetooth", icon: "network-bluetooth-symbolic", content: bluetoothTile, compact: compactBluetooth,
            settings: "kcm_bluetooth", width: 2, height: 1, minHeight: 1 },
        brightness: { title: Tr.t("Brightness"), icon: "video-display-brightness-symbolic", content: brightnessTile, width: 2, height: 2, minHeight: 2 },
        volume: { title: Tr.t("Volume"), icon: "audio-volume-high-symbolic", content: volumeTile, width: 2, height: 2, minHeight: 2 },
        media: { title: Tr.t("Music"), icon: "audio-x-generic-symbolic", content: mediaTile, width: 4, height: 3, minHeight: 2 },
        notifications: { title: Tr.t("Notifications"), icon: "notifications", content: notificationsTile, width: 2, height: 2, minHeight: 2 }
    })
    readonly property var tileOrder: Policy.orderedKeys(Plasmoid.configuration.quickControlOrder, Object.keys(controls))
    readonly property var visibleTiles: tileOrder.filter(key => enabledControls.includes(key))
    readonly property var savedPlacements: Policy.readPlacements(Plasmoid.configuration.quickTilePlacements)
    readonly property var tileLayout: Policy.tileLayout(visibleTiles, controls, savedPlacements, columns)
    readonly property int occupiedRows: visibleTiles.reduce((rows, key) => Math.max(rows, tileLayout[key].row + tileLayout[key].height), 0)

    function setControl(key, enabled) {
        const selected = enabledControls.filter(control => control !== key)
        if (enabled) selected.push(key)
        Plasmoid.configuration.quickControls = tileOrder.filter(control => selected.includes(control)).join(",")
    }

    function placeTile(key, cell) {
        const current = tileLayout[key]
        if (current.column === cell.column && current.row === cell.row && current.width === cell.width && current.height === cell.height) return
        const preferred = Object.assign({}, tileLayout)
        preferred[key] = cell
        const packed = Policy.tileLayout(visibleTiles, controls, preferred, columns, key)
        Plasmoid.configuration.quickTilePlacements = JSON.stringify(Object.assign({}, savedPlacements, packed))
    }

    function beginGesture(key, point, resize) {
        gestureKey = key
        resizing = resize
        pointerScene = point
        pointerOrigin = grid.mapFromItem(null, point.x, point.y)
        previewCell = tileLayout[key]
    }

    function updateGesture(point) {
        if (!gestureKey) return
        pointerScene = point
        const position = grid.mapFromItem(null, point.x, point.y)
        const dx = position.x - pointerOrigin.x
        const dy = position.y - pointerOrigin.y
        const original = tileLayout[gestureKey]
        if (resizing) {
            const size = Policy.tileSize(controls[gestureKey], {
                width: original.width + dx / columnStep,
                height: original.height + dy / rowStep
            }, columns - original.column)
            previewCell = Object.assign({}, original, size)
        } else {
            const x = Math.max(0, Math.min((columns - original.width) * columnStep, original.column * columnStep + dx))
            const y = Math.max(0, Math.min(Policy.maxPositionRow * rowStep, original.row * rowStep + dy))
            dragOffset = Qt.point(x - original.column * columnStep, y - original.row * rowStep)
            previewCell = Object.assign({}, original, { column: Math.round(x / columnStep), row: Math.round(y / rowStep) })
        }
    }

    function endGesture(commit) {
        const key = gestureKey
        const cell = previewCell
        gestureKey = ""
        previewCell = null
        dragOffset = Qt.point(0, 0)
        if (commit && key) placeTile(key, cell)
    }

    Timer {
        interval: 25
        repeat: true
        running: page.gestureKey.length > 0
        onTriggered: {
            const pointer = scroll.mapFromItem(null, page.pointerScene.x, page.pointerScene.y)
            const step = pointer.y < 24 ? -9 : pointer.y > scroll.height - 24 ? 9 : 0
            if (step === 0) return
            const next = Math.max(0, Math.min(scroll.contentHeight - scroll.height, scroll.contentY + step))
            if (next === scroll.contentY) return
            scroll.contentY = next
            page.updateGesture(page.pointerScene)
        }
    }

    Loader {
        id: wifi
        active: page.enabledControls.includes("wifi")
        source: "QuickWifi.qml"
    }

    Loader {
        id: bluetooth
        active: page.enabledControls.includes("bluetooth")
        source: "QuickBluetooth.qml"
    }

    Loader {
        id: brightnessBackend
        active: page.enabledControls.includes("brightness")
        source: "QuickBrightness.qml"
    }

    Loader {
        id: volume
        active: page.enabledControls.includes("volume")
        source: "QuickVolume.qml"
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        anchors.topMargin: 8
        spacing: 8

        Flickable {
            id: scroll

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 40
            clip: true
            contentWidth: width
            contentHeight: grid.height
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds
            QQC2.ScrollBar.vertical: PlasmaComponents.ScrollBar {}

            Item {
                id: grid
                width: Math.max(1, scroll.width - page.gap)
                height: {
                    if (page.visibleTiles.length === 0) return emptyLabel.implicitHeight
                    const previewRows = page.previewCell ? page.previewCell.row + page.previewCell.height : 0
                    const rows = Math.max(page.occupiedRows, previewRows)
                    return (rows + (page.editing ? 2 : 0)) * page.rowStep - page.gap
                }

                Rectangle {
                    visible: page.previewCell !== null
                    x: (page.previewCell?.column ?? 0) * page.columnStep
                    y: (page.previewCell?.row ?? 0) * page.rowStep
                    width: Math.max(0, (page.previewCell?.width ?? 0) * page.columnStep - page.gap)
                    height: Math.max(0, (page.previewCell?.height ?? 0) * page.rowStep - page.gap)
                    radius: 8
                    color: Qt.rgba(page.accent.r, page.accent.g, page.accent.b, 0.20)
                    border.color: page.accent
                    z: 1
                }

                Repeater {
                    model: page.visibleTiles

                    Rectangle {
                        id: tile

                        required property string modelData
                        readonly property var definition: page.controls[modelData]
                        readonly property var cell: page.tileLayout[modelData]
                        readonly property bool inGesture: page.gestureKey === modelData
                        readonly property var extent: inGesture && page.resizing && page.previewCell ? page.previewCell : cell
                        readonly property bool compactRadio: Boolean(definition.compact) && extent.height === 1
                        x: cell.column * page.columnStep
                        y: cell.row * page.rowStep
                        width: Math.max(0, extent.width * page.columnStep - page.gap)
                        height: extent.height * page.rowStep - page.gap
                        clip: true
                        radius: 8
                        z: inGesture ? 2 : 0
                        transform: Translate {
                            x: tile.inGesture && !page.resizing ? page.dragOffset.x : 0
                            y: tile.inGesture && !page.resizing ? page.dragOffset.y : 0
                        }
                        color: Qt.rgba(page.foreground.r, page.foreground.g, page.foreground.b, 0.06)
                        border.color: tileDrag.activeFocus ? page.accent : Qt.rgba(page.foreground.r, page.foreground.g, page.foreground.b, 0.12)

                        ColumnLayout {
                            id: tileContent
                            anchors.fill: parent
                            anchors.margins: tile.compactRadio ? 6 : 8
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.minimumHeight: 24
                                spacing: tile.compactRadio ? 4 : 6

                                Kirigami.Icon {
                                    Layout.preferredWidth: 16
                                    Layout.preferredHeight: 16
                                    source: tile.definition.icon
                                }

                                PlasmaComponents.Label {
                                    Layout.fillWidth: true
                                    text: tile.definition.title
                                    color: page.foreground
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Loader {
                                    visible: active
                                    active: tile.compactRadio
                                    sourceComponent: tile.definition.compact ?? null
                                }

                                SettingsButton {
                                    visible: Boolean(tile.definition.settings) && !(tile.compactRadio && page.editing)
                                    moduleName: tile.definition.settings || ""
                                    description: Tr.t("Open system settings") + " · " + tile.definition.title
                                }

                                Item {
                                    visible: page.editing
                                    Layout.preferredWidth: tile.modelData === "load" ? 46 : 22
                                }
                            }

                            Loader {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                visible: active
                                active: !tile.compactRadio
                                sourceComponent: tile.definition.content
                            }
                        }

                        MouseArea {
                            id: tileDrag
                            anchors.fill: parent
                            enabled: page.editing
                            visible: enabled
                            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                            preventStealing: true
                            activeFocusOnTab: enabled

                            function nudge(dx, dy) {
                                const column = Math.max(0, Math.min(page.columns - tile.cell.width, tile.cell.column + dx))
                                const row = Math.max(0, Math.min(Policy.maxPositionRow, tile.cell.row + dy))
                                page.placeTile(tile.modelData, Object.assign({}, tile.cell, { column, row }))
                            }

                            Keys.onLeftPressed: nudge(-1, 0)
                            Keys.onRightPressed: nudge(1, 0)
                            Keys.onUpPressed: nudge(0, -1)
                            Keys.onDownPressed: nudge(0, 1)

                            onPressed: mouse => {
                                forceActiveFocus()
                                page.beginGesture(tile.modelData, mapToItem(null, mouse.x, mouse.y), false)
                            }
                            onPositionChanged: mouse => {
                                if (pressed) page.updateGesture(mapToItem(null, mouse.x, mouse.y))
                            }
                            onReleased: page.endGesture(true)
                            onCanceled: page.endGesture(false)
                        }

                        MouseArea {
                            id: tileResize
                            visible: page.editing
                            enabled: visible
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            width: 22
                            height: 22
                            cursorShape: Qt.SizeFDiagCursor
                            preventStealing: true
                            Accessible.name: Tr.t("Resize tile")
                            hoverEnabled: true

                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: 14
                                height: width
                                source: "transform-scale-symbolic"
                                opacity: tileResize.containsMouse || tileResize.pressed ? 1 : 0.65
                            }

                            onPressed: mouse => page.beginGesture(tile.modelData, mapToItem(null, mouse.x, mouse.y), true)
                            onPositionChanged: mouse => {
                                if (pressed) page.updateGesture(mapToItem(null, mouse.x, mouse.y))
                            }
                            onReleased: page.endGesture(true)
                            onCanceled: page.endGesture(false)
                        }

                        IconButton {
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.topMargin: 8
                            anchors.rightMargin: 6
                            width: 24
                            height: 24
                            visible: page.editing
                            icon.name: "list-remove-symbolic"
                            text: Tr.t("Remove tile")
                            onClicked: Qt.callLater(page.setControl, tile.modelData, false)
                        }

                        IconButton {
                            id: loadSettingsButton

                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.topMargin: 8
                            anchors.rightMargin: 32
                            width: 24
                            height: 24
                            visible: page.editing && tile.modelData === "load"
                            icon.name: "configure-symbolic"
                            text: Tr.t("Load display")
                            onClicked: loadOptions.popup(loadSettingsButton, 0, height)
                        }
                    }
                }

                Subtitle {
                    id: emptyLabel
                    visible: page.visibleTiles.length === 0
                    width: parent.width
                    text: Tr.t("Select controls in Edit.")
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: page.editing
            spacing: 4

            PlasmaComponents.Switch {
                text: Tr.t("Open only the System tab")
                checked: Plasmoid.configuration.quickSystemOnly
                onToggled: Plasmoid.configuration.quickSystemOnly = checked
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Subtitle { text: Tr.t("Panel transparency") }

                LevelSlider {
                    Layout.fillWidth: true
                    enabled: Plasmoid.configuration.backgroundEnabled
                    current: 100 - Plasmoid.configuration.backgroundOpacity
                    Accessible.name: Tr.t("Panel transparency")
                    onEdited: value => Plasmoid.configuration.backgroundOpacity = 100 - value
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                PanelDimension {
                    label: Tr.t("Panel width")
                    minimum: Math.min(360, page.maximumPanelWidth)
                    maximum: page.maximumPanelWidth
                    current: page.panelWidth
                    onEdited: value => Plasmoid.configuration.quickPanelWidth = value
                }

                PanelDimension {
                    label: Tr.t("Panel height")
                    minimum: Math.min(240, page.maximumPanelHeight)
                    maximum: page.maximumPanelHeight
                    current: page.panelHeight
                    onEdited: value => Plasmoid.configuration.quickPanelHeight = value
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true

            PlasmaComponents.Button {
                visible: page.editing
                text: Tr.t("Add tile")
                icon.name: "list-add-symbolic"
                enabled: page.tileOrder.some(key => !page.enabledControls.includes(key))
                onClicked: addTileMenu.open()

                QQC2.Menu {
                    id: addTileMenu

                    Instantiator {
                        model: page.tileOrder.filter(key => !page.enabledControls.includes(key))
                        delegate: QQC2.MenuItem {
                            required property string modelData
                            text: page.controls[modelData].title
                            icon.name: page.controls[modelData].icon
                            onTriggered: Qt.callLater(page.setControl, modelData, true)
                        }
                        onObjectAdded: (index, object) => addTileMenu.insertItem(index, object)
                        onObjectRemoved: (index, object) => addTileMenu.removeItem(object)
                    }
                }
            }

            Item { Layout.fillWidth: true }

            PlasmaComponents.Button {
                icon.name: page.editing ? "dialog-ok-symbolic" : "document-edit-symbolic"
                text: page.editing ? Tr.t("Done") : Tr.t("Edit")
                onClicked: {
                    page.editing = !page.editing
                    page.endGesture(false)
                }
            }
        }
    }

    QQC2.Menu {
        id: loadOptions

        Instantiator {
            model: [
                { key: "text", label: Tr.t("Values") },
                { key: "graph", label: Tr.t("Graph") },
                { key: "gauge", label: Tr.t("Gauge") }
            ]
            delegate: QQC2.MenuItem {
                required property var modelData
                text: modelData.label
                checkable: true
                checked: Plasmoid.configuration.quickLoadStyle === modelData.key
                onTriggered: Plasmoid.configuration.quickLoadStyle = modelData.key
            }
            onObjectAdded: (index, object) => loadOptions.insertItem(index, object)
            onObjectRemoved: (index, object) => loadOptions.removeItem(object)
        }

        QQC2.MenuSeparator {}

        Instantiator {
            model: [{ key: "cpu", label: "CPU" }, { key: "ram", label: "RAM" },
                { key: "temp", label: Tr.t("CPU temperature") }]
            delegate: QQC2.MenuItem {
                required property var modelData
                text: modelData.label
                checkable: true
                checked: Plasmoid.configuration.quickLoadMetrics.split(",").includes(modelData.key)
                onTriggered: {
                    const metrics = Plasmoid.configuration.quickLoadMetrics.split(",").filter(key => key && key !== modelData.key)
                    if (checked) metrics.push(modelData.key)
                    Plasmoid.configuration.quickLoadMetrics = metrics.join(",")
                }
            }
            onObjectAdded: (index, object) => loadOptions.insertItem(4 + index, object)
            onObjectRemoved: (index, object) => loadOptions.removeItem(object)
        }
    }

    Component {
        id: loadTile
        QuickLoad {
            monitor: page.monitor
            foreground: page.foreground
            secondary: page.secondary
            accent: page.accent
            displayStyle: Plasmoid.configuration.quickLoadStyle
            selectedMetrics: Plasmoid.configuration.quickLoadMetrics.split(",")
        }
    }

    Component {
        id: wifiTile
        RadioControl {
            enabled: wifi.item?.available ?? false
            checked: wifi.item?.checked ?? false
            subtitle: wifi.item?.networkName ?? ""
            description: "Wi-Fi"
            onToggled: checked => wifi.item?.setChecked(checked)
        }
    }

    Component {
        id: bluetoothTile
        RadioControl {
            enabled: bluetooth.item?.available ?? false
            checked: bluetooth.item?.checked ?? false
            subtitle: bluetooth.item?.deviceName ?? ""
            description: "Bluetooth"
            onToggled: checked => bluetooth.item?.setChecked(checked)
        }
    }

    Component {
        id: compactWifi
        PlasmaComponents.Switch {
            enabled: wifi.item?.available ?? false
            checked: wifi.item?.checked ?? false
            Accessible.name: "Wi-Fi"
            onToggled: wifi.item?.setChecked(checked)
            QQC2.ToolTip.visible: hovered && Boolean(wifi.item?.networkName)
            QQC2.ToolTip.text: wifi.item?.networkName ?? ""
        }
    }

    Component {
        id: compactBluetooth
        PlasmaComponents.Switch {
            enabled: bluetooth.item?.available ?? false
            checked: bluetooth.item?.checked ?? false
            Accessible.name: "Bluetooth"
            onToggled: bluetooth.item?.setChecked(checked)
            QQC2.ToolTip.visible: hovered && Boolean(bluetooth.item?.deviceName)
            QQC2.ToolTip.text: bluetooth.item?.deviceName ?? ""
        }
    }

    Component {
        id: brightnessTile

        ColumnLayout {
            spacing: 4

            PlasmaComponents.ComboBox {
                id: displayPicker
                Layout.fillWidth: true
                visible: count > 1
                model: brightnessBackend.item?.displays ?? null
                textRole: "label"
                valueRole: "displayName"
                // PowerDevil orders displays by priority. Start with the first supported display.
                currentIndex: count > 0 ? Math.max(0, indexOfValue(Plasmoid.configuration.quickBrightnessDisplay)) : -1
                onActivated: Plasmoid.configuration.quickBrightnessDisplay = currentValue
                Accessible.name: Tr.t("Display")
            }

            Subtitle {
                visible: displayPicker.count === 0
                text: Tr.t("Unavailable")
            }

            Repeater {
                model: displayPicker.model

                LevelSlider {
                    id: displayLevel
                    required property int index
                    required property string displayName
                    required property string label
                    required property int brightness
                    required property int maxBrightness

                    visible: index === Math.max(0, displayPicker.currentIndex)
                    Layout.fillWidth: true
                    enabled: maxBrightness > 0
                    maximum: Math.max(1, maxBrightness)
                    percentageBase: maximum
                    current: brightness
                    step: Math.max(1, Math.round(maxBrightness / 100))
                    commitOnRelease: true
                    Accessible.name: Tr.t("Brightness") + " · " + label
                    onEdited: value => brightnessBackend.item?.setBrightness(displayLevel.displayName, value)
                }
            }
        }
    }

    Component {
        id: mediaTile

        RowLayout {
            id: player
            readonly property bool narrow: width < 180
            spacing: narrow ? 6 : 10

            Loader {
                Layout.preferredWidth: player.narrow ? 34 : Math.max(34, Math.min(104, player.height, player.width * 0.34))
                Layout.preferredHeight: Layout.preferredWidth
                sourceComponent: page.mediaArtwork
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 3

                Subtitle {
                    text: page.applet.hasMedia ? (page.applet.mediaTitle || Tr.t("No title")) : Tr.t("No active player")
                    color: page.foreground
                    font.pointSize: player.width >= 250 ? 13 : 10
                    font.weight: Font.DemiBold
                }

                Subtitle {
                    visible: text.length > 0
                    text: page.applet.hasMedia ? (page.applet.mediaArtist || page.applet.mediaIdentity) : ""
                }

                RowLayout {
                    visible: page.applet.hasMedia
                    Layout.fillWidth: true
                    spacing: 2

                    PlasmaComponents.ProgressBar {
                        visible: page.applet.mediaLength > 0
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        value: page.applet.mediaProgress
                    }

                    Item {
                        visible: page.applet.mediaLength <= 0
                        Layout.fillWidth: true
                    }

                    IconButton {
                        enabled: page.applet.mediaContainer?.canGoPrevious ?? false
                        icon.name: "media-skip-backward"
                        text: Tr.t("Previous track")
                        onClicked: page.applet.mediaContainer?.Previous()
                    }

                    IconButton {
                        enabled: page.applet.mediaPlaying ? (page.applet.mediaContainer?.canPause ?? false)
                            : (page.applet.mediaContainer?.canPlay ?? false)
                        icon.name: page.applet.mediaPlaying ? "media-playback-pause" : "media-playback-start"
                        text: page.applet.mediaPlaying ? Tr.t("Pause playback") : Tr.t("Resume playback")
                        onClicked: page.applet.mediaContainer?.PlayPause()
                    }

                    IconButton {
                        enabled: page.applet.mediaContainer?.canGoNext ?? false
                        icon.name: "media-skip-forward"
                        text: Tr.t("Next track")
                        onClicked: page.applet.mediaContainer?.Next()
                    }
                }
            }
        }
    }

    Component {
        id: notificationsTile

        ColumnLayout {
            id: notificationCard
            spacing: 4

            Subtitle {
                text: page.applet.hasNotification ? (page.applet.notificationTitle || Tr.t("Notification")) : Tr.t("No notifications")
                color: page.foreground
            }

            Subtitle {
                visible: text.length > 0
                text: page.applet.hasNotification ? (page.applet.notificationBody || page.applet.notificationApp) : ""
                wrapMode: Text.Wrap
                maximumLineCount: notificationCard.height >= 72 ? 2 : 1
            }

            RowLayout {
                visible: page.applet.hasNotification
                Layout.fillWidth: true
                spacing: 4

                IconButton {
                    visible: page.applet.notification?.hasDefaultAction ?? false
                    icon.name: "document-open-symbolic"
                    text: Tr.t("Open notification")
                    property real pressedId: -1
                    onPressed: pressedId = page.applet.notification?.notificationId ?? -1
                    onClicked: page.applet.activateNotification(pressedId)
                }

                IconButton {
                    visible: page.applet.notification?.closable ?? false
                    icon.name: "window-close-symbolic"
                    text: Tr.t("Dismiss notification")
                    property real pressedId: -1
                    onPressed: pressedId = page.applet.notification?.notificationId ?? -1
                    onClicked: page.applet.dismissNotification(pressedId)
                }
            }
        }
    }

    Component {
        id: volumeTile

        RowLayout {
            spacing: 2

            IconButton {
                enabled: volume.item?.available ?? false
                icon.name: volume.item?.muted ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"
                text: volume.item?.muted ? Tr.t("Unmute") : Tr.t("Mute")
                onClicked: volume.item?.setMuted(!volume.item.muted)
            }

            LevelSlider {
                Layout.fillWidth: true
                enabled: volume.item?.available ?? false
                current: volume.item?.volume ?? 0
                maximum: Math.max(100, current)
                Accessible.name: Tr.t("Volume")
                onEdited: value => volume.item?.setVolume(value)
            }
        }
    }

    component Subtitle: PlasmaComponents.Label {
        Layout.fillWidth: true
        color: page.secondary
        font.pointSize: 9
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }

    component IconButton: PlasmaComponents.ToolButton {
        Layout.preferredWidth: 24
        Layout.preferredHeight: 24
        display: QQC2.AbstractButton.IconOnly
        QQC2.ToolTip.visible: hovered
        QQC2.ToolTip.text: text
    }

    component SettingsButton: IconButton {
        required property string moduleName
        required property string description
        icon.name: "configure-symbolic"
        text: description
        onClicked: KCM.KCMLauncher.openSystemSettings(moduleName)
    }

    component RadioControl: RowLayout {
        id: radio
        property bool checked: false
        property string subtitle
        required property string description
        signal toggled(bool checked)
        spacing: 2

        Subtitle {
            text: radio.enabled ? radio.subtitle : Tr.t("Unavailable")
        }

        PlasmaComponents.Switch {
            checked: radio.checked
            Accessible.name: radio.description
            onToggled: radio.toggled(checked)
        }
    }

    component PanelDimension: ColumnLayout {
        id: dimension
        required property string label
        required property int minimum
        required property int maximum
        required property int current
        signal edited(int value)

        Layout.fillWidth: true
        spacing: 2

        Subtitle { text: dimension.label }

        PlasmaComponents.SpinBox {
            Layout.fillWidth: true
            Accessible.name: dimension.label
            from: dimension.minimum
            to: dimension.maximum
            stepSize: 8
            editable: true
            value: dimension.current
            onValueModified: dimension.edited(value)
        }
    }

    component LevelSlider: RowLayout {
        id: field
        required property int current
        property int maximum: 100
        property int percentageBase: 100
        property int step: 1
        property bool commitOnRelease: false
        signal edited(int value)
        spacing: 4

        PlasmaComponents.Slider {
            id: slider
            Layout.fillWidth: true
            Layout.minimumWidth: 32
            from: 0
            to: field.maximum
            stepSize: field.step
            live: !field.commitOnRelease
            value: field.current
            Accessible.name: field.Accessible.name
            onMoved: {
                if (live || !pressed) field.edited(Math.round(value))
            }
            onPressedChanged: {
                if (field.commitOnRelease && !pressed && value !== field.current) field.edited(Math.round(value))
            }
        }

        Subtitle {
            Layout.fillWidth: false
            Layout.preferredWidth: 35
            horizontalAlignment: Text.AlignRight
            text: field.enabled ? Math.round(100 * slider.valueAt(slider.position) / field.percentageBase) + "%" : "—"
        }
    }
}
