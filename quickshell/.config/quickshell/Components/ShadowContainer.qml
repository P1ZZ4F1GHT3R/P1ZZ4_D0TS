import QtQuick
import QtQuick.Effects
import "../"

Item {
    id: shadowContainer

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: Variables.shadowColor
        shadowBlur: Variables.shadowBlur
        shadowVerticalOffset: 0
        shadowHorizontalOffset: 0
    }
}
