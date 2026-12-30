import QtQuick.Effects

// What a page looks like behind something that lies over it. Use it as the page's
// `layer.effect`, with `layer.enabled: amount > 0`.
MultiEffect {
    // 0 sharp, 1 as soft as it gets.
    property real amount: 0

    blurEnabled: true
    blurMax: 40
    blur: amount
    opacity: 1 - amount * 0.5
}
