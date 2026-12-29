# City Feature

A pill with a small skyline, between the launcher and the workspaces. Click opens or
closes the city page ([`modules/city/README.md`](../../../city/README.md)).

It only opens the page. It does not ask wildpaper anything, so it does not show what
goes on in the city.

* `CityButton.qml` - the pill and its drawing. `Bar.qml` toggles the City module that
  `shell.qml` gives it (`cityController`); without one there is no pill.

Pill id: `city`. Hide it with `quickshell -c qreep ipc call qreep-bar-pill disablePill city`,
or in QyUI.
