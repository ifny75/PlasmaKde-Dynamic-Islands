import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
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
    required property int panelWidth
    required property int panelHeight
    required property int maximumPanelWidth
    required property int maximumPanelHeight
    property Item monitor: null
    property bool editing: false
    property string dropKey: ""
    readonly property var enabledControls: Plasmoid.configuration.quickControls.split(",")
    readonly property var controls: ({
        load: { title: Tr.t("System load"), icon: "utilities-system-monitor", content: loadTile },
        wifi: { title: "Wi-Fi", icon: "network-wireless-symbolic", content: wifiTile, settings: "kcm_networkmanagement" },
        bluetooth: { title: "Bluetooth", icon: "network-bluetooth-symbolic", content: bluetoothTile, settings: "kcm_bluetooth" },
        brightness: { title: Tr.t("Brightness"), icon: "video-display-brightness-symbolic", content: brightnessTile },
        volume: { title: Tr.t("Volume"), icon: "audio-volume-high-symbolic", content: volumeTile }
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

    function tileAt(point) {
        const viewport = scroll.mapFromItem(null, point.x, point.y)
        if (!scroll.contains(viewport)) return ""
        for (let i = 0; i < tiles.count; ++i) {
            const tile = tiles.itemAt(i)
            if (tile && tile.contains(tile.mapFromItem(null, point.x, point.y))) return tile.modelData
        }
        return ""
    }

    Loader {
        id: wifi
        active: !page.editing && page.enabledControls.includes("wifi")
        source: "QuickWifi.qml"
    }

    Loader {
        id: bluetooth
        active: !page.editing && page.enabledControls.includes("bluetooth")
        source: "QuickBluetooth.qml"
    }

    Loader {
        id: brightnessBackend
        active: !page.editing && page.enabledControls.includes("brightness")
        source: "QuickBrightness.qml"
    }

    Loader {
        id: volume
        active: !page.editing && page.enabledControls.includes("volume")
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
                    model: page.editing ? page.tileOrder : page.tileOrder.filter(key => page.enabledControls.includes(key))

                    Rectangle {
                        id: tile

                        required property string modelData
                        required property int index
                        readonly property var definition: page.controls[modelData]
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        implicitHeight: Math.max(76, tileContent.implicitHeight + 20)
                        radius: 8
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
                                    visible: !page.editing && Boolean(tile.definition.settings)
                                    moduleName: tile.definition.settings || ""
                                    description: Tr.t("Open system settings") + " · " + tile.definition.title
                                }
                            }

                            Loader {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                visible: active
                                active: !page.editing
                                sourceComponent: tile.definition.content
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                visible: page.editing
                                spacing: 1

                                Item {
                                    Layout.preferredWidth: 24
                                    Layout.preferredHeight: 28

                                    Kirigami.Icon {
                                        anchors.centerIn: parent
                                        width: 16
                                        height: 16
                                        source: "handle-sort-symbolic"
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                        preventStealing: true
                                        onPressed: page.dropKey = tile.modelData
                                        onPositionChanged: mouse => {
                                            if (pressed) page.dropKey = page.tileAt(mapToItem(null, mouse.x, mouse.y))
                                        }
                                        onReleased: mouse => {
                                            const target = page.tileAt(mapToItem(null, mouse.x, mouse.y))
                                            Qt.callLater(page.moveTile, tile.modelData, target)
                                        }
                                        onCanceled: page.dropKey = ""
                                    }
                                }

                                PlasmaComponents.CheckBox {
                                    Layout.fillWidth: true
                                    checked: page.enabledControls.includes(tile.modelData)
                                    Accessible.name: Tr.t("Show") + " · " + tile.definition.title
                                    onToggled: page.setControl(tile.modelData, checked)
                                }

                                IconButton {
                                    icon.name: "go-up-symbolic"
                                    text: Tr.t("Move earlier")
                                    enabled: tile.index > 0
                                    onClicked: Qt.callLater(page.moveTile, tile.modelData, page.tileOrder[tile.index - 1])
                                }

                                IconButton {
                                    icon.name: "go-down-symbolic"
                                    text: Tr.t("Move later")
                                    enabled: tile.index < page.tileOrder.length - 1
                                    onClicked: Qt.callLater(page.moveTile, tile.modelData, page.tileOrder[tile.index + 1])
                                }
                            }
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

        PlasmaComponents.Button {
            Layout.alignment: Qt.AlignRight
            icon.name: page.editing ? "dialog-ok-symbolic" : "document-edit-symbolic"
            text: page.editing ? Tr.t("Done") : Tr.t("Edit")
            onClicked: {
                page.editing = !page.editing
                page.dropKey = ""
                scroll.contentY = 0
            }
        }
    }

    Component {
        id: loadTile
        Subtitle {
            text: {
                const values = []
                if (page.monitor?.cpuAvailable) values.push("CPU " + Math.round(page.monitor.cpuUsage) + "%")
                if (page.monitor?.ramAvailable) values.push("RAM " + Math.round(page.monitor.ramUsage) + "%")
                return values.length ? values.join("  ·  ") : Tr.t("Unavailable")
            }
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
