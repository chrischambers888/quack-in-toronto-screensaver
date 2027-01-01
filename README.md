# Quack in Toronto

![Quack in Toronto](QuackInToronto/preview.png)

A Mac screen saver: a snowy night in Toronto, with Quack wandering down the street. Works on macOS 12 or later, on any Mac.

![Quack takes a run at a snowbank and ends up head first in it](gifs/winter-night.gif)

There are two savers here: **Quack in Toronto**, which is always a snowy Christmas night, and **[Quack in Toronto Seasons](#quack-in-toronto-seasons)**, which follows the real date, time and weather.

## Install

There are two ways. The download is the simplest, and is for Quack in Toronto only. [Terminal](#install-with-terminal) works for both savers, and makes updating easy.

### Install from a download

1. **[Download Quack-in-Toronto.zip](https://github.com/chrischambers888/quack-in-toronto-screensaver/raw/main/Quack-in-Toronto.zip)**, then open your Downloads folder and double-click the zip to unzip it. You'll get **Quack in Toronto.saver**.

2. **Before you open it**, tell your Mac to trust it. This saver isn't signed by a registered Apple developer, so macOS won't open it until you do this.

   Open **Terminal** (press ⌘ Space, type `Terminal`, press Return), paste this line, and press Return:

   ```sh
   xattr -cr ~/Downloads/Quack\ in\ Toronto.saver
   ```

   If nothing is printed, it worked.

3. Double-click **Quack in Toronto.saver**. If macOS asks, click **Install**.

4. Open **System Settings → Wallpaper → Screen Saver…** (on older versions of macOS, **System Settings → Screen Saver**) and choose **Quack in Toronto**.

#### If macOS says it can't open it

Step 2 was probably skipped. Do step 2, then step 3 again. If the saver had already installed, also paste this into Terminal, press Return, and choose it again in System Settings:

```sh
xattr -cr ~/Library/Screen\ Savers/Quack\ in\ Toronto.saver
```

### Install with Terminal

This downloads the code and builds the saver on your own Mac, so macOS trusts it without any extra steps. You don't need a GitHub account.

1. Open **Terminal** (press ⌘ Space, type `Terminal`, press Return) and install Apple's free command line tools. If it says they're already installed, go on to the next step.

   ```sh
   xcode-select --install
   ```

2. Download the code:

   ```sh
   git clone --depth 1 https://github.com/chrischambers888/quack-in-toronto-screensaver.git ~/quack-in-toronto-screensaver
   ```

3. Build and install the saver you want, or both. Each takes a few minutes at most, and is done when it says **Installed to**.

   Quack in Toronto Seasons:

   ```sh
   ~/quack-in-toronto-screensaver/QuackSeasons/build.sh install
   ```

   Quack in Toronto:

   ```sh
   ~/quack-in-toronto-screensaver/QuackInToronto/build.sh install
   ```

4. Open **System Settings → Wallpaper → Screen Saver…** (on older versions of macOS, **System Settings → Screen Saver**) and choose it. If it isn't in the list, quit System Settings and open it again.

**To update later,** get the newest code, then do step 3 again:

```sh
git -C ~/quack-in-toronto-screensaver pull
```

If the saver still looks the same afterwards, macOS has the old one loaded. Run `killall legacyScreenSaver` and start it again.

## Uninstall

In Finder, choose **Go → Go to Folder**, paste `~/Library/Screen Savers`, and drag the saver to the Trash. If you installed it with Terminal, you can also delete the `quack-in-toronto-screensaver` folder in your home folder.

## Quack in Toronto Seasons

![The same street in spring, summer, fall and at Christmas, with a new word of the day each time](gifs/seasons.gif)

The same city and the same duck, but all year round. It follows the calendar, the time of day and the real weather in Toronto, and it has a word of the day. The holidays take over from whichever season they fall in.

| Spring | Summer |
|---|---|
| ![Quack leads a line of ducklings past the shops](gifs/spring.gif) | ![A beach ball lands on the sandcastle that Quack has just finished](gifs/summer.gif) |
| **Fall** | **Halloween** |
| ![Quack dives into a heap of leaves](gifs/fall.gif) | ![Quack tastes what is in the cauldron, and is a frog for a while](gifs/halloween.gif) |

| | |
|---|---|
| **Winter** | January 1 to March 31 |
| **Spring** | April 1 to July 1 |
| **Summer** | July 2 to September 1 |
| **Fall** | September 2 to December 31 |
| **Christmas** | November 12 to January 1, with snow |
| **Halloween** | October 15 to 31 |
| **Easter** | the two weeks before Easter Sunday, to Easter Monday |

To get it, [install it with Terminal](#install-with-terminal). Its **Options** button in System Settings lets you pick a season, holiday, time of day or weather instead of following the real ones.

The weather comes from [Open-Meteo](https://open-meteo.com), and is always for downtown Toronto: the saver never looks up where you are. Without a connection it shows weather that is typical for the season.

## The other folders

They are earlier experiments, kept for reference. Their build scripts need Xcode, because they always build for Intel Macs as well.
