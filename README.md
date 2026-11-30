# Quack in Toronto — a macOS screen saver

![Quack in Toronto](QuackInToronto/preview.png)

A winter night in Toronto: snow falling, the CN Tower, Rogers Centre and Scotiabank Arena on the skyline, a row of lit-up shopfronts, a passing streetcar, and Quack wandering down the street. Everything on screen is drawn in Swift with Core Graphics and Core Animation.

## Install

You need macOS 12 or later and Apple's free command line developer tools.

1. If you don't have the developer tools yet, open Terminal and run:

   ```sh
   xcode-select --install
   ```

2. Download, build and install:

   ```sh
   git clone https://github.com/chrischambers888/quack-in-toronto-screensaver.git
   cd quack-in-toronto-screensaver/QuackInToronto
   ./build.sh install
   ```

   This builds `Quack in Toronto.saver` (universal: Apple silicon and Intel) and copies it into `~/Library/Screen Savers`. Because you build it on your own Mac, macOS won't show an "unidentified developer" warning.

3. Open **System Settings → Screen Saver** and choose **Quack in Toronto**. Savers you install yourself are listed near the bottom.

### Updating

```sh
cd quack-in-toronto-screensaver
git pull
cd QuackInToronto && ./build.sh install
```

If System Settings still shows the old version, macOS has kept it loaded. Log out and back in, or run `killall legacyScreenSaver`.

### Uninstalling

```sh
rm -rf ~/Library/Screen\ Savers/Quack\ in\ Toronto.saver
```

## The other savers in this repo

Each one builds and installs the same way: `cd` into its folder and run `./build.sh install`. They install side by side, so you can try them without replacing Quack in Toronto.

| Folder | Shows up as | What it is |
| --- | --- | --- |
| `QuackInToronto/` | Quack in Toronto | The main saver. |
| `TorontoChristmas/` | Toronto Christmas | An earlier Christmas version of the same street, with Santa's sleigh and no Quack. |
| `QuackInTorontoLean/` | Quack in Toronto Lean | A test copy of Quack in Toronto that keeps its images in memory once instead of twice. It compiles in `QuackInToronto/Sources`, so keep both folders. |
| `TorontoMetal/` | Toronto Metal Spike | A Metal proof of concept that draws the Quack in Toronto art with the GPU. |
| repo root | Snowy Skyline | The original: a snowy, generic city skyline. Run `./build.sh install` from the top folder. |

<p>
  <img src="TorontoChristmas/preview.png" alt="Toronto Christmas" width="49%">
  <img src="preview.png" alt="Snowy Skyline" width="49%">
</p>

## Checking the picture without installing

Every build also makes `build/harness`, a small command-line tool that renders the scene off-screen to a PNG:

```sh
cd QuackInToronto
./build.sh
./build/harness scene out.png --size 2560x1080
```

The full list of options is at the top of `Tools/main.swift`.
