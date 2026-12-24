# Android

Made for tablets, upright or on their side; a phone plays it upright, as an
iPhone does. The release has a signed `StickSlayer-<version>.apk`: Android 7 or
later, 64-bit or 32-bit ARM. The one permission
it has is the network, for an account; Android does not ask about that one.

## Installing it

1. Open the release page on the tablet and download the `.apk`.
2. Tap it. The first time, Android asks whether the browser may install apps:
   allow it for that browser. Play Protect may add that it does not know the app.
3. An update installs over the old one and keeps the saves. Removing the game
   removes them.

## What is different on it

- `Platform.is_tablet()`: a handheld squarer than 1.7 to 1 gets a canvas of its
  own, `TABLET_PORTRAIT` or `TABLET_LANDSCAPE`, and may be turned. iPads too.
- Back is Esc (`Platform._notification`): out of whatever is open, into the
  pause menu, and from the title out of the game.
- It draws with OpenGL, as the PC does, not with the Vulkan of the iPhone's
  renderer. It is set in the preset, `command_line/extra_args`. With Vulkan the
  picture stayed black on Google's emulator.
- `Curtain` hides the road until it is ready, on every phone and tablet.

## Building it

Godot 4.7.2 with its export templates, a JDK, and from Google's Android SDK
`build-tools;35.0.1` and `platform-tools`; both paths go into Godot's editor
settings. No Gradle. The key is not in the repository:

```
GODOT_ANDROID_KEYSTORE_RELEASE_PATH      the keystore
GODOT_ANDROID_KEYSTORE_RELEASE_USER      stickslayer
GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD  its password
godot --headless --path . --export-release Android build/android/StickSlayer.apk
```

**The same key every time**, or Android refuses to update the game that is
there. And `version/code` in the preset goes up by one with every release.

## What has been tried

The signed file on Google's emulator, a 2560 by 1600 tablet with Android 14:
installing, updating over an older one, playing, turning it, Back, leaving and
coming back, being closed and going on from the save. Not yet on a real one: how
fast it is there, how it sounds, and the 32-bit half.
