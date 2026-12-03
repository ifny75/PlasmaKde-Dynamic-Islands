import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasmoid
import "Translator.js" as Tr

Item {
    id: page

    required property color foreground
    required property color secondary
    property Item monitor: null
    property bool editing: false
    readonly property var enabledControls: Plasmoid.configuration.quickControls.split(",").filter(Boolean)
    readonly property var controls: [
        { key: "load", title: Tr.t("System load") },
        { key: "wifi", title: "Wi-Fi" },
        { key: "bluetooth", title: "Bluetooth" },
        { key: "brightness", title: Tr.t("Brightness") },
        { key: "volume", title: Tr.t("Volume") }
    ]

    function setControl(key, enabled) {
        const selected = enabledControls.filter(control => control !== key)
        if (enabled) selected.push(key)
        Plasmoid.configuration.quickControls = controls.map(control => control.key).filter(control => selected.includes(control)).join(",")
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

    Flickable {
        id: scroll

        anchors.fill: parent
        anchors.margins: 16
        anchors.topMargin: 8
        anchors.bottomMargin: 10
        clip: true
        contentWidth: width
        contentHeight: settings.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        QQC2.ScrollBar.vertical: PlasmaComponents.ScrollBar {}

        ColumnLayout {
            id: settings
            width: scroll.width - (scroll.contentHeight > scroll.height ? 10 : 0)
            spacing: 5

            PlasmaComponents.Button {
                Layout.alignment: Qt.AlignRight
                icon.name: page.editing ? "dialog-ok-symbolic" : "document-edit-symbolic"
                text: page.editing ? Tr.t("Done") : Tr.t("Edit")
                onClicked: {
                    page.editing = !page.editing
                    scroll.contentY = 0
                }
            }

            Repeater {
                model: page.editing ? page.controls : []

                PlasmaComponents.CheckBox {
                    required property var modelData
                    text: modelData.title
                    checked: page.enabledControls.includes(modelData.key)
                    onToggled: page.setControl(modelData.key, checked)
                }
            }

            ControlRow {
                visible: page.editing
                title: Tr.t("Panel transparency")
                iconName: "preferences-desktop-color"
                control: PercentSlider {
                    enabled: Plasmoid.configuration.backgroundEnabled
                    current: 100 - Plasmoid.configuration.backgroundOpacity
                    Accessible.name: Tr.t("Panel transparency")
                    onEdited: value => Plasmoid.configuration.backgroundOpacity = 100 - value
                }
            }

            PlasmaComponents.Label {
                visible: !page.editing && page.enabledControls.length === 0
                Layout.fillWidth: true
                text: Tr.t("Select controls in Edit.")
                color: page.secondary
                wrapMode: Text.WordWrap
            }

            ControlRow {
                visible: !page.editing && page.enabledControls.includes("load")
                title: Tr.t("System load")
                iconName: "utilities-system-monitor"
                subtitle: {
                    const values = []
                    if (page.monitor?.cpuAvailable) values.push("CPU " + Math.round(page.monitor.cpuUsage) + "%")
                    if (page.monitor?.ramAvailable) values.push("RAM " + Math.round(page.monitor.ramUsage) + "%")
                    return values.length ? values.join("  ·  ") : Tr.t("Unavailable")
                }
            }

            ControlRow {
                visible: wifi.active
                title: "Wi-Fi"
                iconName: wifi.item?.checked ? "network-wireless-symbolic" : "network-wireless-offline-symbolic"
                subtitle: wifi.item?.available ? wifi.item.networkName : Tr.t("Unavailable")
                control: PlasmaComponents.Switch {
                    enabled: wifi.item?.available ?? false
                    checked: wifi.item?.checked ?? false
                    Accessible.name: "Wi-Fi"
                    onToggled: wifi.item?.setChecked(checked)
                }
            }

            ControlRow {
                visible: bluetooth.active
                title: "Bluetooth"
                iconName: bluetooth.item?.checked ? "network-bluetooth-symbolic" : "bluetooth-disabled-symbolic"
                subtitle: bluetooth.item?.available ? bluetooth.item.deviceName : Tr.t("Unavailable")
                control: PlasmaComponents.Switch {
                    enabled: bluetooth.item?.available ?? false
                    checked: bluetooth.item?.checked ?? false
                    Accessible.name: "Bluetooth"
                    onToggled: bluetooth.item?.setChecked(checked)
                }
            }

            ControlRow {
                visible: brightnessBackend.active && !(brightnessBackend.item?.available ?? false)
                title: Tr.t("Brightness")
                iconName: "video-display-brightness-symbolic"
                subtitle: Tr.t("Unavailable")
            }

            Repeater {
                model: brightnessBackend.item?.displays ?? null

                ControlRow {
                    id: display
                    required property string displayName
                    required property string label
                    required property int brightness
                    required property int maxBrightness

                    title: Tr.t("Brightness")
                    subtitle: label
                    iconName: "video-display-brightness-symbolic"
                    control: PercentSlider {
                        minimum: 1
                        enabled: display.maxBrightness > 0
                        current: enabled ? Math.round(100 * display.brightness / display.maxBrightness) : 0
                        Accessible.name: Tr.t("Brightness") + " " + display.label
                        onEdited: value => {
                            const level = Math.max(1, Math.round(display.maxBrightness * value / 100))
                            brightnessBackend.item?.setBrightness(display.displayName, level)
                        }
                    }
                }
            }

            ControlRow {
                visible: volume.active
                title: Tr.t("Volume")
                iconName: ""
                subtitle: volume.item?.available ? "" : Tr.t("Unavailable")
                control: PercentSlider {
                    enabled: volume.item?.available ?? false
                    current: volume.item?.volume ?? 0
                    maximum: Math.max(100, current)
                    Accessible.name: Tr.t("Volume")
                    onEdited: value => volume.item?.setVolume(value)
                }
                accessory: PlasmaComponents.ToolButton {
                    enabled: volume.item?.available ?? false
                    icon.name: volume.item?.muted ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"
                    text: volume.item?.muted ? Tr.t("Unmute") : Tr.t("Mute")
                    display: QQC2.AbstractButton.IconOnly
                    onClicked: volume.item?.setMuted(!volume.item.muted)
                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.text: text
                }
            }
        }
    }

    component ControlRow: RowLayout {
        id: row

        required property string title
        property string iconName
        property string subtitle
        property Component control
        property Component accessory

        Layout.fillWidth: true
        Layout.minimumHeight: 40
        spacing: 8

        Loader {
            active: row.accessory !== null
            visible: active
            Layout.preferredWidth: 24
            sourceComponent: row.accessory
        }

        Kirigami.Icon {
            visible: row.iconName.length > 0
            Layout.preferredWidth: 24
            Layout.preferredHeight: 20
            source: row.iconName
            color: page.foreground
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 1

            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: row.title
                color: page.foreground
                elide: Text.ElideRight
            }

            PlasmaComponents.Label {
                visible: text.length > 0
                Layout.fillWidth: true
                text: row.subtitle
                color: page.secondary
                font.pointSize: 9
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
        }

        Loader {
            active: row.control !== null
            visible: active
            sourceComponent: row.control
        }
    }

    component PercentSlider: RowLayout {
        id: field

        required property int current
        property int minimum: 0
        property int maximum: 100
        signal edited(int value)
        spacing: 5

        PlasmaComponents.Slider {
            id: slider
            Layout.preferredWidth: 112
            from: field.minimum
            to: field.maximum
            stepSize: 1
            Accessible.name: field.Accessible.name
            Binding on value {
                when: !slider.pressed
                value: field.current
                restoreMode: Binding.RestoreNone
            }
            onMoved: field.edited(Math.round(value))
        }

        PlasmaComponents.Label {
            Layout.preferredWidth: 40
            horizontalAlignment: Text.AlignRight
            text: field.enabled ? Math.round(slider.value) + "%" : "—"
            color: page.secondary
        }
    }
}
