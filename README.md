# YT Music Remote

Control YouTube Music playing in your desktop Chrome browser from a native Android app over your local network.

The project has three main parts:

- **Android app** (`android/`) - Kotlin + Jetpack Compose remote with live Now Playing, search, library, playlists and settings.
- **Desktop server** (`server/`) - Node.js/TypeScript REST + WebSocket bridge on port `8765`, backed by a Python bridge (`ytmusicapi` + `yt-dlp`).
- **Chrome extension** (`extension/`) - Manifest V3 extension that reads and controls the `music.youtube.com` tab and forwards the desktop session cookie to the local server.

---

## Architecture

```
Desktop Chrome (music.youtube.com)
  |-- Chrome extension (content script <-> background service worker)
  |       WebSocket /ws/control?role=extension&roomId=ytm_xxxxxx
  |       HTTP cookie header for search / library / playback
  v
Local server (Express REST + WebSocket, default port 8765)
  |-- Python bridge (JSON lines): ytmusicapi + yt-dlp
  v
Android app (WebSocket /ws/control?role=mobile&roomId=ytm_xxxxxx + REST /api/*)
```

1. The extension creates a room ID (`ytm_xxxxxx`) and connects to the local server on `http://127.0.0.1:8765`.
2. The server exposes `/api/pairing` with the PC's LAN address. The extension popup renders a QR code containing `http://<LAN-IP>:8765/#room=ytm_xxxxxx`.
3. The Android app pairs by scanning that QR code or by entering the desktop address and room ID manually.
4. Playback state flows to the phone over WebSocket; search, library, playlist and stream requests go through REST to the local server and Python bridge.

---

## Features

- **Pairing** - QR scan or manual address + room ID.
- **Now Playing** - live track/artist/artwork and playback state over WebSocket.
- **Playback controls** - play/pause, next/previous, seek, volume/mute, like/dislike, shuffle, repeat, queue and start radio.
- **Search** - Songs and Videos with debounce, pagination and search history. Other filter chips are not fully supported yet (see Known limitations).
- **Library** - Liked Songs, Playlists, playlist creation and playlist detail (play, shuffle, reorder and remove tracks).
- **Settings** - server URL override, save and reconnect, clear cache, log out, version and open-source licenses.
- **Local cache** - Room stores search history and cached data for offline fallback.

---

## Requirements

- **Node.js** (tested with v26.14.0) and npm
- **Python 3** (tested with 3.14.11) with dependencies from `server/python/requirements.txt`
- **Chrome / Chromium 116+** for the extension
- **Android Studio JBR / JDK** and Android SDK 37 to build the Android app (minSdk 24, targetSdk 37)
- Phone and PC on the same Wi-Fi/LAN (or `adb reverse` when using an emulator)

---

## Quick Start

### 1. Install server dependencies

From the project root:

```powershell
cd server
npm install
python -m pip install -r python\requirements.txt
```

### 2. Start the desktop server

Windows shortcuts from the project root:

```powershell
.\start.ps1
```

or double-click `start.bat`. Both scripts install `node_modules` when missing and run `server/src/index.ts` with `tsx`.

Manual alternative:

```powershell
cd server
npm run dev
```

For a compiled build:

```powershell
cd server
npm run build
npm start
```

The server listens on `http://localhost:8765` by default. Verify it with:

```powershell
Invoke-WebRequest http://localhost:8765/api/health
```

### 3. Load the Chrome extension

1. Open `chrome://extensions`.
2. Enable **Developer mode**.
3. Click **Load unpacked** and select the `extension/` folder in this repository.
4. Open <https://music.youtube.com> and log in. Keep the tab open.
5. Click the **YT Music Remote** extension icon. It shows a status indicator and a QR code once the server is reachable and the YouTube Music tab is connected.

The extension connects to `http://127.0.0.1:8765` by default. The status indicator means:

- **Red** - YouTube Music tab is not open, or the local server is unreachable.
- **Yellow** - Server and tab are connected, but no phone is connected yet.
- **Green** - A phone is connected.

### 4. Build and install the Android app

```powershell
$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"
cd android
.\gradlew.bat :app:assembleDebug --no-daemon --console=plain
adb install -r app\build\outputs\apk\debug\app-debug.apk
```

Open the app, then either scan the QR code from the extension popup or enter the desktop address and room ID manually.

For an Android emulator using the PC's local server:

```powershell
adb -s emulator-5554 reverse tcp:8765 tcp:8765
```

Then enter `127.0.0.1:8765` as the desktop address (the room ID is the one shown in the QR / stored by the extension). If a physical phone cannot reach the PC, allow Node.js through Windows Firewall on a private network for port `8765`.

Manual room ID lookup (extension service worker DevTools console):

```js
chrome.storage.local.get('roomId', console.log)
```

---

## Configuration

Server environment variables (`server/src/config.ts`):

| Variable | Default | Description |
|---|---|---|
| `PORT` | `8765` | HTTP + WebSocket port. The extension and Android pairing must use the same port. |
| `PYTHON_PATH` | `python` | Python interpreter used for `server/python/ytmusic_bridge.py`. On Windows use `python`, not `python3`. |
| `COOKIE_TTL_MS` | `3600000` | How long a cookie header from the extension is trusted. |
| `WS_PING_INTERVAL_MS` | `8000` | WebSocket ping interval. |
| `WS_PONG_TIMEOUT_MS` | `20000` | Drop a WebSocket client after this much silence. |
| `LOG_LEVEL` | `info` | Server log level. |

---

## Tests and Verification

### Server

```powershell
cd server
npm test
npx tsc --noEmit
```

Current suite: 18 test suites / 161 tests.

### Chrome extension

```powershell
cd extension
npm test
```

Current suite: 17 tests (`node --test tests/`).

### Android

```powershell
$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"
cd android
.\gradlew.bat :app:testDebugUnitTest :app:assembleDebug --no-daemon --console=plain
```

Current suite: 28 test suites / 317 tests. The debug APK is written to `android\app\build\outputs\apk\debug\app-debug.apk`.

Instrumented E2E tests require a running emulator (`.\gradlew.bat :app:connectedDebugAndroidTest`). That task uninstalls the app after the test run, so reinstall the APK and pair again afterwards.

---

## Project Structure

```
android/          Native Android app (Kotlin, Jetpack Compose, Hilt, Retrofit, Room, Media3)
  app/src/main/   App code, resources and manifest
  app/src/test/   JVM unit tests
  app/src/androidTest/ Instrumented E2E tests
extension/        Chrome extension (Manifest V3, no npm dependencies)
server/           Node.js/TypeScript desktop server
  src/            Express app, REST routes, WebSocket control server, Python bridge client
  python/         ytmusic_bridge.py and requirements.txt (ytmusicapi + yt-dlp)
  tests/          Jest unit and integration tests
web-app/          Legacy cloud MQTT web client from the earlier version (not used by the current local-server flow)
docs/superpowers/ Architecture plans and API contract specs
start.ps1 / start.bat  Windows launcher for the desktop server
```

---

## Known Limitations

- **Search filters Artists / Albums / Playlists** are not fully supported yet. The server contract currently normalizes song results only, so those filters surface an error in the Android app.
- **Library Artists / Albums tabs** are placeholders; the library API does not expose those lists yet.
- **Real cookie verification** of library contents and playlist saving requires the extension to be loaded in Chrome with a logged-in YouTube Music tab.
- **Stream URL expiry (HTTP 403)** does not auto-refetch yet; re-tap the track to request a fresh stream URL.
- **Offline command queueing** is intentionally not implemented; commands fail fast while the WebSocket is disconnected.
- **Legacy files** (`server/server.js`, `server/public/`, `web-app/`, `ytmusic-remote-extension.zip`) belong to the older cloud-relay version and are not used by the current local-server setup.
