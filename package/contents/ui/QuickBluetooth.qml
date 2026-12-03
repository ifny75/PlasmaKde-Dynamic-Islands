import QtQuick
import org.kde.bluezqt as Bluez

Item {
    readonly property bool available: Bluez.Manager.operational
        && (Bluez.Manager.bluetoothBlocked || Bluez.Manager.adapters.length > 0)
    readonly property bool checked: Bluez.Manager.bluetoothOperational
    readonly property string deviceName: checked && Bluez.Manager.connectedDevices.length
        ? Bluez.Manager.connectedDevices[0].name : ""

    function setChecked(value) {
        Bluez.Manager.bluetoothBlocked = !value
        for (const adapter of Bluez.Manager.adapters) {
            adapter.powered = value
        }
    }
}
