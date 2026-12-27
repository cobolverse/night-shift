# Night Shift

A machine room in 1974, at three in the morning, and all of it is COBOL.

**See it: [cobolverse.github.io/night-shift](https://cobolverse.github.io/night-shift/)**

![Rows of tape drives with their reels behind glass, the ceiling's tubes overhead, drawn by COBOL](docs/poster.jpg)

Eight seconds of it: [the film](https://cobolverse.github.io/night-shift/docs/night-shift.mp4) ([as a GIF](https://cobolverse.github.io/night-shift/docs/night-shift.gif)), recorded in Chrome by the Pages workflow each time `main` changes.

- **The room is laid out by COBOL.** [`ROOM.cpy`](cobol/ROOM.cpy) is the floor plan, one character to a square of floor:
  `T` a tape drive, `C` a frame of the processor, `P` a printer. [`BUILD.cob`](cobol/BUILD.cob) reads it and puts down
  every box the machines are made of. Change the plan in the page and the room is built again.
- **Every surface is painted by COBOL, on your GPU.** Ten materials, each a `PROCEDURE DIVISION`, compiled to shaders as
  the page loads by [cobgl](https://github.com/cobolverse/cobgl) and drawn by [cob3d](https://github.com/cobolverse/cob3d),
  a 3D engine written in COBOL. The tape reels, the lamps, the green bars on the paper, the screen, the floor, the city
  outside the windows: none of it is a texture.
- **The machines are running a COBOL batch job, on your CPU.** [`NIGHTLY.cob`](cobol/NIGHTLY.cob) is a savings and loan's
  nightly posting run, money in `COMP-3`, exact to the cent. The page hands it a card at a time, as a `READ` would: the
  reels turn, the processor's lamps show the card in core in EBCDIC, a disk seeks, the printer prints what it posted and
  the console says what it told the operator.

Open the desk, pick a file, change it and press Run. A mistake is reported with its line, and the room carries on with
the last COBOL that compiled.

## What runs where

| | |
|---|---|
| [`BUILD.cob`](cobol/BUILD.cob), [`ROOM.cpy`](cobol/ROOM.cpy) | the room, from the floor plan. On the CPU, compiled to JavaScript |
| [`NIGHTLY.cob`](cobol/NIGHTLY.cob) | the job. On the CPU, compiled to JavaScript, one `CALL` a card |
| cob3d's `SCENE` and `MESH` | the camera, the lamps, every corner of every box. `SCENE` on the CPU, `MESH` on the GPU |
| [`TAPE`](cobol/TAPE.cob), [`PANEL`](cobol/PANEL.cob), [`PLATTER`](cobol/PLATTER.cob), [`FASCIA`](cobol/FASCIA.cob), [`KEYS`](cobol/KEYS.cob), [`STEEL`](cobol/STEEL.cob) | the machines: reels and vacuum columns, the lamp panel, a disk pack under its lid, the smaller fronts, the keyboard, paint |
| [`PAPER`](cobol/PAPER.cob), [`SCREEN`](cobol/SCREEN.cob) | the printout and the console, with the job's own words on them, drawn with cobgl's `DRAW-TEXT` |
| [`FLOOR`](cobol/FLOOR.cob), [`SHELL`](cobol/SHELL.cob) | the raised floor, which reads the floor plan for its shadows, and the walls, the ceiling, the clock and the city |
| [`ROOMLIGHT.cpy`](cobol/ROOMLIGHT.cpy) | the lighting every material `PERFORM`s: cob3d's microfacet lighting, and forty ceiling tubes of which `FUNCTION INTEGER` lights the four nearest |
| [`BRIGHT`](cobol/BRIGHT.cob), [`BLUR`](cobol/BLUR.cob), [`FINISH`](cobol/FINISH.cob) | the film: the glow round every lamp, ACES, the lens and the grain |

The JavaScript in [`app/`](app) is the glue a browser needs: it turns BUILD's boxes into triangles, feeds NIGHTLY its
cards, keeps the reels and lamps moving between cards, and walks the camera round.

## How do we know it's right?

[`test/night.test.mjs`](test/night.test.mjs) runs in Node: BUILD lays out the plan, and NIGHTLY's balances are held to the
same night worked out in JavaScript, in cents. [`test/render.mjs`](test/render.mjs) is a reference renderer: the same
COBOL materials, compiled to JavaScript and run on the CPU a pixel at a time. CI opens the page in Chrome on a software
GPU, walks to every place in the room at desktop and phone sizes, changes the COBOL and checks the room follows, and holds
the GPU's picture to the reference renderer's.

```sh
npm test
sh site/build.sh _site && npm install --no-save playwright-core@1 && node site/check.mjs _site
```

## Credits

cob3d and cobgl are in [`vendor/`](vendor). The letters on the paper, the screen and the walls are the IBM VGA font, public
domain, as Marcel Sondaar and Daniel Hepper wrote it down (font8x8), which cobgl carries. The page's fonts are IBM Plex and
Unbounded, under the SIL Open Font License (in `app/fonts`). The bank, its customers and its machines are made up.
