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
    property bool editing: false
    property string dropKey: ""
    property string dragKey: ""
    readonly property var enabledControls: Plasmoid.configuration.quickControls.split(",")
    readonly property var controls: ({
        load: { title: Tr.t("System load"), icon: "utilities-system-monitor", content: loadTile },
        wifi: { title: "Wi-Fi", icon: "network-wireless-symbolic", content: wifiTile, settings: "kcm_networkmanagement" },
        bluetooth: { title: "Bluetooth", icon: "network-bluetooth-symbolic", content: bluetoothTile, settings: "kcm_bluetooth" },
        brightness: { title: Tr.t("Brightness"), icon: "video-display-brightness-symbolic", content: brightnessTile },
        volume: { title: Tr.t("Volume"), icon: "audio-volume-high-symbolic", content: volumeTile },
        media: { title: Tr.t("Music"), icon: "audio-x-generic-symbolic", content: mediaTile },
        notifications: { title: Tr.t("Notifications"), icon: "notifications", content: notificationsTile }
    })
    readonly property var tileOrder: Policy.orderedKeys(Plasmoid.configuration.quickControlOrder, Object.keys(controls))

    function setControl(key, enabled) {
        const selected = enabledControls.filter(control => control !== key)
        if (enabled) selected.push(key)
        Plasmoid.configuration.quickControls = tileOrder.filter(control => selected.includes(control)).join(",")
    }

    function moveTile(source, target) {
        dropKey = ""
        const order = Policy.moveBeforeOrAfter(tileOrder, source, target)
        if (order !== tileOrder) Plasmoid.configuration.quickControlOrder = order.join(",")
    }

    function tileAt(point, skipKey) {
        const viewport = scroll.mapFromItem(null, point.x, point.y)
        if (!scroll.contains(viewport)) return ""
        for (let i = 0; i < tiles.count; ++i) {
            const tile = tiles.itemAt(i)
            if (tile && tile.modelData !== skipKey && tile.contains(tile.mapFromItem(null, point.x, point.y))) return tile.modelData
        }
        return ""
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
            contentHeight: grid.implicitHeight
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds
            QQC2.ScrollBar.vertical: PlasmaComponents.ScrollBar {}

            GridLayout {
                id: grid
                width: scroll.width - (scroll.contentHeight > scroll.height ? 8 : 0)
                columns: width >= 328 ? 2 : 1
                columnSpacing: 8
                rowSpacing: 8

                Repeater {
                    id: tiles
                    model: page.tileOrder.filter(key => page.enabledControls.includes(key))

                    Rectangle {
                        id: tile

                        required property string modelData
                        required property int index
                        readonly property var definition: page.controls[modelData]
                        property point dragOffset
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        implicitHeight: Math.max(76, tileContent.implicitHeight + 20)
                        radius: 8
                        z: page.dragKey === modelData ? 2 : 0
                        transform: Translate { x: tile.dragOffset.x; y: tile.dragOffset.y }
                        color: Qt.rgba(page.foreground.r, page.foreground.g, page.foreground.b, 0.06)
                        border.color: page.dropKey === modelData ? page.accent : Qt.rgba(page.foreground.r, page.foreground.g, page.foreground.b, 0.12)

                        ColumnLayout {
                            id: tileContent
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.minimumHeight: 24
                                spacing: 6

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

                                SettingsButton {
                                    visible: Boolean(tile.definition.settings)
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
                                sourceComponent: tile.definition.content
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: page.editing
                            visible: enabled
                            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                            preventStealing: true
                            activeFocusOnTab: enabled
                            property point pressPoint

                            function moveByKeyboard(offset) {
                                const target = tiles.itemAt(tile.index + offset)
                                if (target) Qt.callLater(page.moveTile, tile.modelData, target.modelData)
                            }

                            Keys.onLeftPressed: moveByKeyboard(-1)
                            Keys.onRightPressed: moveByKeyboard(1)
                            Keys.onUpPressed: moveByKeyboard(-grid.columns)
                            Keys.onDownPressed: moveByKeyboard(grid.columns)

                            onPressed: mouse => {
                                forceActiveFocus()
                                pressPoint = mapToItem(null, mouse.x, mouse.y)
                                page.dragKey = tile.modelData
                            }
                            onPositionChanged: mouse => {
                                if (!pressed) return
                                const point = mapToItem(null, mouse.x, mouse.y)
                                tile.dragOffset = Qt.point(point.x - pressPoint.x, point.y - pressPoint.y)
                                page.dropKey = page.tileAt(point, tile.modelData)
                            }
                            onReleased: {
                                const target = page.dropKey
                                tile.dragOffset = Qt.point(0, 0)
                                page.dragKey = ""
                                page.dropKey = ""
                                if (target) Qt.callLater(page.moveTile, tile.modelData, target)
                            }
                            onCanceled: {
                                tile.dragOffset = Qt.point(0, 0)
                                page.dragKey = ""
                                page.dropKey = ""
                            }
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
                    visible: tiles.count === 0
                    Layout.columnSpan: grid.columns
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
                    page.dropKey = ""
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

        ColumnLayout {
            spacing: 4

            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 2

                    Subtitle {
                        text: page.applet.hasMedia ? (page.applet.mediaTitle || Tr.t("No title")) : Tr.t("No active player")
                        color: page.foreground
                    }

                    Subtitle {
                        visible: text.length > 0
                        text: page.applet.hasMedia ? (page.applet.mediaArtist || page.applet.mediaIdentity) : ""
                    }
                }

                IconButton {
                    visible: page.applet.hasMedia
                    enabled: Boolean(page.applet.mediaContainer)
                    icon.name: page.applet.mediaPlaying ? "media-playback-pause" : "media-playback-start"
                    text: page.applet.mediaPlaying ? Tr.t("Pause playback") : Tr.t("Resume playback")
                    onClicked: page.applet.mediaContainer?.PlayPause()
                }
            }

            PlasmaComponents.ProgressBar {
                visible: page.applet.hasMedia && page.applet.mediaLength > 0
                Layout.fillWidth: true
                value: page.applet.mediaProgress
            }
        }
    }

    Component {
        id: notificationsTile

        ColumnLayout {
            spacing: 4

            Subtitle {
                text: page.applet.hasNotification ? (page.applet.notificationTitle || Tr.t("Notification")) : Tr.t("No notifications")
                color: page.foreground
            }

            Subtitle {
                visible: text.length > 0
                text: page.applet.hasNotification ? (page.applet.notificationBody || page.applet.notificationApp) : ""
                wrapMode: Text.Wrap
                maximumLineCount: 2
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
