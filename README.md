# Mewsic

A music visualizer for your desktop. It shows the music already playing on your computer, or songs you drop in. It works fully offline, and nothing is uploaded or recorded.

## Use it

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

- **Halo:** a ring of bars that spins and pulses with the bass.
- **Waves:** layered hills that rise and fall with each pitch range.
- **Nebula:** a swirling galaxy of particles that bursts on every beat.

Each style comes in five color themes: Aurora, Sunset, Ocean, Neon and Mono. Your choices are remembered.

## Keyboard shortcuts

| Key | Does |
|---|---|
| Space | Play or pause |
| ← → | Skip back or ahead 5 seconds |
| N | Next song |
| 1 2 3 | Change style |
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
