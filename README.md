# Mewsic

A music visualizer for your desktop. Play songs from your computer and watch them come alive. It works fully offline, and your music never leaves your computer.

## Use it

1. Download `index.html` from this repository (or **Code → Download ZIP**).
2. Double-click it. It opens in your web browser. No internet, install or account needed.
3. Drag songs onto the window, or click **Choose music**.

You can also click **Use microphone** to visualize whatever is playing in the room, like a speaker, a TV or a guitar.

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
| M | Microphone on or off |
| F | Full screen |

The controls hide themselves when you stop moving the mouse.

## How it works

Everything is in one file, `index.html`, with no outside links, so it runs offline.

1. **Reading the music.** The browser's built-in Web Audio API has an *analyser* that measures the sound 60 times a second. It splits the sound into pitch ranges, from deep bass to high treble, and reports how loud each one is.
2. **Grouping it like ears do.** The app sorts those readings into 120 bands spaced the way people hear pitch. Each octave gets the same room, so the bass isn't squeezed into a corner.
3. **Finding the beat.** When the bass suddenly jumps well above its recent average, that counts as a beat. The visuals pulse or burst on it.
4. **Drawing.** Each frame paints a see-through dark layer over the last one and then draws the new shapes. Old frames fade slowly, which gives the glowing trails.

Your songs are opened directly from your computer by the browser. Nothing is uploaded.
