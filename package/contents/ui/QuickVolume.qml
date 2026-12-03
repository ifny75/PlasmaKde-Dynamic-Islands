import QtQuick
import org.kde.plasma.private.volume as Audio

Item {
    id: root

    readonly property var sink: {
        for (let i = 0; i < outputs.count; ++i) {
            const output = outputs.itemAt(i)
            if (output?.defaultOutput && output.device && output.device.name !== "auto_null") return output.device
        }
        return null
    }
    readonly property bool available: sink !== null
    readonly property int volume: sink ? Math.round(100 * sink.volume / Audio.PulseAudio.NormalVolume) : 0
    readonly property bool muted: sink?.muted ?? false

    function setVolume(percent) {
        if (sink) sink.volume = Math.round(Audio.PulseAudio.NormalVolume * percent / 100)
    }

    function setMuted(value) {
        if (sink) sink.muted = value
    }

    Audio.SinkModel { id: sinkModel }

    Repeater {
        id: outputs
        model: sinkModel

        Item {
            required property var model
            readonly property bool defaultOutput: model.Default
            readonly property var device: model.PulseObject
            visible: false
        }
    }
}
