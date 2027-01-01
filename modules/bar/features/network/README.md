# Network Feature

## What It Does

Shows wired, Wi-Fi, and Bluetooth status in the right bar slot. There are two
surfaces behind it:

- **The popup** under the pill, for what you already know: switches for Wi-Fi
  and Bluetooth, saved networks in range, paired devices. One click connects or
  lets go. A saved network whose password was just refused opens the window.
- **The Network window**, laid out like Triage: three headlines (cable, Wi-Fi,
  Bluetooth), the list behind the chosen one, and the chosen row with its facts
  and buttons. Passwords, eduroam, QR codes, pairing and Forget live here.

`Ctrl+Enter` swaps the window for a full-screen page and back. The choice is
saved as `network.mode`; the window is the default. `Tab` changes the headline,
the arrows choose, `Enter` connects (it never disconnects), `Esc` closes.

QR codes work only in the window: the camera preview and the file dialog are
windows of their own and would open underneath the page.

## Files

* `NetworkButton.qml` - compact bar pill with wired/Wi-Fi/Bluetooth icons.
* `NetworkTooltip.qml` and `NetworkTooltipLine.qml` - the hover card: what carries the traffic (cable speed and address, or the Wi-Fi name and signal, amber behind a captive portal), then one line each for the cable, Wi-Fi with signal bars, and Bluetooth with each device's battery. The cable's address is read from nmcli on hover.
* `Network.qml` - controller: the service, IPC, and the window or page.
* `NetworkBody.qml` - everything the window and the page show.
* `NetworkWindow.qml`, `NetworkPage.qml` - the two frames around it.
* `NetworkPanel.qml` - the popup, with `NetworkKindRow.qml` and `NetworkKnownRow.qml` as its rows.
* `NetworkField.qml` - one input line, for passwords and the sign-in form.
* `WifiEnterpriseForm.qml` - username/password login for 802.1X networks.
* `wifi-enterprise-join` - creates the 802.1X profile with `nmcli` and connects.
* `WifiQrService.qml` - local ZBar camera/image decoding and Wi-Fi QR parsing.
* `BluetoothPairing.qml` - pairs a device so the key is saved: makes the adapter pairable for the moment, pairs, trusts, connects, and says what failed. It connects through `busctl`, because `device.connect()` refuses while the short link left by pairing is still up. It has no BlueZ agent, so a device that asks for a PIN still needs `bluetoothctl`.
* `NetworkService.qml` - shared Quickshell networking/Bluetooth state and actions.
* `NetworkStatusIcon.qml` - active/inactive icon renderer.
* `NetworkTheme.qml` - panel, row, icon, and action tokens.

## Wiring

`modules/bar/Bar.qml` creates one `Network`, which owns the `NetworkService`, and
passes that service to `NetworkButton` and `NetworkPanel`. The popup stays
anchored to the button and closes before the window opens. The window is not a
`PopupWindow`: camera processes and native file dialogs take focus, and making
that close the network manager was a brief but educational mistake.

Its title is still `Qreep Wi-Fi`, because the Hyprland rule that floats Qreep's
windows matches that name.

This is a bar-owned feature. Sources live under
`modules/bar/features/network/`.

Theme is exposed through:

```qml
readonly property QtObject network: NetworkFeature.NetworkTheme {
    qreep: rootBarTheme.qreep
}
```

## Service Notes

`NetworkService.qml` uses Quickshell's NetworkManager-backed API:

```qml
import Quickshell.Networking
import Quickshell.Bluetooth
```

Wi-Fi state, discovery, saved profiles, connections, and failures flow through
those objects. The manager keeps scanning enabled while it is open and forces
a scanner restart for explicit rescans. Networks are grouped by SSID and the
strongest visible entry wins, sorted by signal bars rather than percent so the
list holds still, because showing three copies of the same coffee
shop is technically accurate and practically useless.

The service still runs `nmcli` only for wired IP/gateway/DNS details:

```bash
nmcli -t -f IP4.ADDRESS,IP4.GATEWAY,IP4.DNS device show <device>
```

## Enterprise Wi-Fi (eduroam)

Networks secured with 802.1X open `WifiEnterpriseForm.qml` instead of the
password box. Quickshell can only connect with a PSK or an existing profile, so
`wifi-enterprise-join` (next to this file) creates or updates the profile with
`nmcli` and connects. The password reaches it on stdin and goes on through
stdin, so it never shows up in a process list.

The profile is named after the SSID and NetworkManager keeps it, so later joins
are one click. A failed login opens the form again; the profile stays until a
retry replaces it, or `nmcli connection delete eduroam` removes it.

With neither a server domain nor a CA file, the server is not verified and the
form says so in red. A domain alone is checked against the system's CAs. If your
institution uses a private CA, give the certificate file as well.

The password helper copies an `nmcli` command to the clipboard. It does not
copy stored Wi-Fi secrets directly. That is the correct amount of suspicious.

## Wi-Fi QR

QR support is optional and local. Install ZBar on Arch Linux if wanted:

```bash
sudo pacman -S zbar
```

Qreep never installs it automatically. `zbarcam` opens its live camera preview
with D-Bus disabled and draws its own detected-code outline; Qreep holds the
successful frame for one second before closing the scanner and continuing.
The QR section also turns green during that success state. `zbarimg` handles
selected images without opening a display. Both paths feed one parser and then
the same `NetworkService.connectWifi()` path used by the list. The camera
process is stopped on success, cancellation, or panel close.

Supported payloads use the common form:

```text
WIFI:T:WPA;S:HomeWifi;P:secret123;;
```

WPA-family, WEP, and open (`nopass`) payloads are parsed, including escaped
separators. Hidden-network metadata is recognized, but this first version can
only connect when NetworkManager exposes a matching network in the discovered
list. Passwords are transient and are neither logged nor persisted by Qreep;
NetworkManager remains responsible for saved credentials.

Without `zbarcam` or `zbarimg`, normal Wi-Fi behavior continues and the QR
actions explain what is missing. No terminal window appears to ask for a
password. We have standards, modest though they may be.

## IPC

```bash
quickshell -c qreep ipc call qreep-network toggle
quickshell -c qreep ipc call qreep-network showMe
quickshell -c qreep ipc call qreep-network hideMe
quickshell -c qreep ipc call qreep-network showSection bluetooth   # wired, wifi, bluetooth
quickshell -c qreep ipc call qreep-network toggleMode              # window or page
quickshell -c qreep ipc call qreep-network state
```
