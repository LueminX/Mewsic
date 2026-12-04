# Mewsic

A music visualizer for your desktop. It shows the music already playing on your computer, or songs you drop in. It works fully offline, and nothing is uploaded or recorded.

## Get the Mac app

Mewsic for Mac listens to whatever your Mac is playing, like Spotify, Apple Music or YouTube, and draws visuals to it. There are no files to pick and no browser.

1. Go to this repository's **Releases** page and download **Mewsic.dmg** from the latest release.
2. Open it and drag **Mewsic** into **Applications**.
3. Open Mewsic. The first time, macOS says it can't check the app for malware, because Mewsic isn't signed with a paid Apple developer account. Click **Done**, then go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway** next to Mewsic. You only do this once.
4. When macOS asks whether Mewsic can **record system audio**, click **Allow**. That lets it hear what's playing. Nothing is recorded or saved.
5. Play some music.

Needs macOS 14.2 (Sonoma) or later. If you see "Waiting for music…" while music is playing, open **System Settings → Privacy & Security → Screen & System Audio Recording** and turn on Mewsic.

### How the Mac app is built

The app is a small Swift program (`mac/Sources`) that opens a window showing the same `index.html` visualizer.

- `SystemAudioTap.swift` uses a macOS feature called a *process tap* to hear the Mac's sound. It keeps the last moment of sound in a small rolling buffer.
- `AppDelegate.swift` sends that sound to the page 60 times a second. The page splits it into pitches with a Fast Fourier Transform, the same math the browser uses for song files.
- Every push to GitHub builds the app on one of GitHub's Macs (`.github/workflows/mac-app.yml` runs `mac/build.sh`) and posts the newest `Mewsic.dmg` on the Releases page.

## Use it in a browser

1. Download `index.html` from this repository (or **Code → Download ZIP**).
2. Double-click it. It opens in your web browser. No internet, install or account needed.
3. Pick how to feed it music:
   - **Visualize what's playing** shows music already playing on your computer, like Spotify or YouTube. See below.
   - **Choose music** (or drag songs onto the window) plays files from your computer.
   - **Use microphone** shows whatever is playing in the room, like a speaker, a TV or a guitar.

### Visualizing music that's already playing

Browsers don't let web pages hear other apps on their own, for privacy. Mewsic uses the browser's screen-share window, the same one video calls use, and only listens to the sound.

1. Open Mewsic in **Chrome or Edge**. Safari and Firefox can't share sound with pages.
2. Click **Visualize what's playing**, then **Continue**.
3. Pick the tab your music is playing in (for example, open.spotify.com), turn on **Share audio** and click **Share**.

| Music playing in… | Works? |
|---|---|
| A Chrome or Edge tab (Spotify, YouTube, Apple Music, SoundCloud on the web) | Yes, on any computer |
| A desktop app, on Windows | Yes. Pick **Entire screen** and turn on **Share system audio** |
| A desktop app, on a Mac | On newer Chrome and macOS, pick **Entire screen** and turn on audio sharing. If there's no audio option, play the music in a browser tab instead |

To stop, click the screen button in Mewsic again, or **Stop sharing** in Chrome's bar.

## Styles

Mewsic opens on Ribbon. Press 1–4 to switch.

1. **Ribbon:** a big sheet of fine glowing lines in 3D, folded like a paper fan. Every line takes the same shape, the music right now, so the whole sheet rises and folds together. With no music it lies flat while a slow wave rolls across it. The bass makes a spike in the middle, and the higher pitches spread into folds toward the sides.
2. **Halo:** the same folded sheet bent into a ring, with the bass at the top. In the middle, a neon-green oscilloscope draws the sound wave itself, held steady like a real scope.
3. **Waves:** layered hills that rise and fall with each pitch range.
4. **Tunnel:** fly through rings of fine lines. Each ring starts far away with the music right now and rushes toward you, so the sound streams past.

Each style comes in five color themes: Aurora, Sunset, Ocean, Neon and Mono. Your theme is remembered.

## Keyboard shortcuts

| Key | Does |
|---|---|
| Space | Play or pause |
| ← → | Skip back or ahead 5 seconds |
| N | Next song |
| 1 2 3 4 | Change style |
| T | Next color theme |
| D | Visualize what's playing |
| M | Microphone on or off |
| F | Full screen |

The controls hide themselves when you stop moving the mouse.

## How it works

Everything is in one file, `index.html`, with no outside links, so it runs offline.

1. **Reading the music.** The browser's built-in Web Audio API has an *analyser* that measures the sound 60 times a second. It splits the sound into pitch ranges, from deep bass to high treble, and reports how loud each one is.
2. **Grouping it like ears do.** The app sorts those readings into 120 bands spaced the way people hear pitch. Each octave gets the same room, so the bass isn't squeezed into a corner.
3. **Finding the beat.** When the bass suddenly jumps well above its recent average, that counts as a beat. The visuals pulse or burst on it.
4. **Drawing.** Each frame paints a see-through dark layer over the last one and then draws the new shapes. Old frames fade slowly, which gives the glowing trails.

Your songs are opened directly from your computer by the browser. Shared sound and the microphone are measured live and thrown away straight after; Mewsic never plays them back, so there's no echo, and never records them. Nothing is uploaded.
