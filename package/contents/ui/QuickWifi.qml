import QtQuick
import org.kde.plasma.networkmanagement as NM

Item {
    readonly property bool available: devices.wirelessDeviceAvailable && connections.wirelessHwEnabled
    readonly property bool checked: connections.wirelessEnabled
    readonly property string networkName: checked ? wireless.wifiSSID : ""

    function setChecked(value) {
        handler.enableWireless(value)
    }

    NM.AvailableDevices { id: devices }
    NM.EnabledConnections { id: connections }
    NM.WirelessStatus { id: wireless }
    NM.Handler { id: handler }
}
