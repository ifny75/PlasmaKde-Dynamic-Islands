import QtQuick
import org.kde.plasma.private.brightnesscontrolplugin as Brightness

Item {
    readonly property bool available: controller.isBrightnessAvailable
    readonly property alias displays: controller.displays

    function setBrightness(displayName, value) {
        controller.setBrightness(displayName, value)
    }

    Brightness.ScreenBrightnessControl {
        id: controller
        isSilent: true
    }
}
