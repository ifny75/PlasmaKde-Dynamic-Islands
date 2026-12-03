import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import "Translator.js" as Tr

ColumnLayout {
    id: view

    required property string displayStyle
    required property var selectedMetrics
    required property color foreground
    required property color secondary
    required property color accent
    property Item monitor: null
    spacing: 4

    PlasmaComponents.Label {
        visible: metrics.count === 0
        Layout.fillWidth: true
        text: Tr.t("No metrics selected")
        color: view.secondary
        elide: Text.ElideRight
    }

    Repeater {
        id: metrics
        model: ["cpu", "ram", "temp"].filter(key => view.selectedMetrics.includes(key))

        RowLayout {
            id: metric

            required property string modelData
            readonly property bool temperature: modelData === "temp"
            readonly property bool available: temperature ? (view.monitor?.tempAvailable ?? false)
                : modelData === "cpu" ? (view.monitor?.cpuAvailable ?? false) : (view.monitor?.ramAvailable ?? false)
            readonly property real reading: temperature ? (view.monitor?.cpuTemp ?? 0)
                : modelData === "cpu" ? (view.monitor?.cpuUsage ?? 0) : (view.monitor?.ramUsage ?? 0)
            readonly property real ratio: Math.max(0, Math.min(1, reading / 100))
            property var samples: []
            Layout.fillWidth: true
            spacing: 6

            PlasmaComponents.Label {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: metric.temperature ? Tr.t("CPU temperature") : metric.modelData.toUpperCase()
                color: view.secondary
                font.pointSize: 9
                elide: Text.ElideRight
            }

            Canvas {
                id: chart

                visible: metric.available && (view.displayStyle === "graph" || view.displayStyle === "gauge")
                Layout.preferredWidth: view.displayStyle === "gauge" ? 29 : 43
                Layout.preferredHeight: view.displayStyle === "gauge" ? 25 : 19
                onVisibleChanged: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.lineWidth = 2
                    ctx.lineCap = "round"
                    ctx.lineJoin = "round"

                    if (view.displayStyle === "gauge") {
                        const radius = Math.max(1, Math.min(width, height) / 2 - 2)
                        const start = Math.PI * 0.8
                        const sweep = Math.PI * 1.4
                        ctx.strokeStyle = view.secondary
                        ctx.beginPath()
                        ctx.arc(width / 2, height / 2, radius, start, start + sweep)
                        ctx.stroke()
                        ctx.strokeStyle = view.accent
                        ctx.beginPath()
                        ctx.arc(width / 2, height / 2, radius, start, start + sweep * metric.ratio)
                        ctx.stroke()
                    } else {
                        const samples = metric.samples.length > 1 ? metric.samples : [metric.ratio, metric.ratio]
                        ctx.strokeStyle = view.accent
                        ctx.beginPath()
                        for (let i = 0; i < samples.length; ++i) {
                            const x = 1 + (width - 2) * i / (samples.length - 1)
                            const y = height - 1 - (height - 2) * samples[i]
                            if (i === 0) ctx.moveTo(x, y)
                            else ctx.lineTo(x, y)
                        }
                        ctx.stroke()
                    }
                }
            }

            PlasmaComponents.Label {
                text: metric.available ? Math.round(metric.reading) + (metric.temperature ? " °C" : "%") : "—"
                color: view.foreground
                font.pointSize: 9
            }

            onRatioChanged: chart.requestPaint()

            Connections {
                target: view
                function onDisplayStyleChanged() { chart.requestPaint() }
                function onAccentChanged() { chart.requestPaint() }
            }

            Timer {
                interval: 1500
                running: view.displayStyle === "graph" && metric.available
                repeat: true
                triggeredOnStart: true
                onTriggered: {
                    metric.samples = metric.samples.slice(-29).concat(metric.ratio)
                    chart.requestPaint()
                }
            }
        }
    }
}
