# Quack in Toronto

![Quack in Toronto](QuackInToronto/preview.png)

A Mac screen saver: a snowy night in Toronto, with Quack wandering down the street. Works on macOS 12 or later, on any Mac.

## Install

1. **[Download Quack-in-Toronto.zip](https://github.com/chrischambers888/quack-in-toronto-screensaver/raw/main/Quack-in-Toronto.zip)**, then open your Downloads folder and double-click the zip to unzip it. You'll get **Quack in Toronto.saver**.

2. **Before you open it**, tell your Mac to trust it. This saver isn't signed by a registered Apple developer, so macOS won't open it until you do this.

   Open **Terminal** (press ⌘ Space, type `Terminal`, press Return), paste this line, and press Return:

   ```sh
   xattr -cr ~/Downloads/Quack\ in\ Toronto.saver
   ```

   If nothing is printed, it worked.

3. Double-click **Quack in Toronto.saver**. If macOS asks, click **Install**.

4. Open **System Settings → Screen Saver** and choose **Quack in Toronto**.

### If macOS says it can't open it

Step 2 was probably skipped. Do step 2, then step 3 again. If the saver had already installed, also paste this into Terminal, press Return, and choose it again in System Settings:

```sh
xattr -cr ~/Library/Screen\ Savers/Quack\ in\ Toronto.saver
```

## Uninstall

In Finder, choose **Go → Go to Folder**, paste `~/Library/Screen Savers`, and drag **Quack in Toronto.saver** to the Trash.

## Build it yourself

With Apple's command line tools installed (`xcode-select --install`), run `./build.sh install` inside `QuackInToronto/`. The other folders are experimental versions that build the same way.

## Quack in Toronto Seasons

![The same street in spring, summer, fall and at Christmas](QuackSeasons/preview.png)

The same city and the same duck, but all year round. It follows the calendar, the time of day and the real weather in Toronto, and it has a word of the day. The holidays take over from whichever season they fall in.

| | |
|---|---|
| **Winter** | January 1 to March 31 |
| **Spring** | April 1 to July 1 |
| **Summer** | July 2 to September 1 |
| **Fall** | September 2 to December 31 |
| **Christmas** | November 12 to January 1, with snow |
| **Halloween** | October 15 to 31 |
| **Easter** | the two weeks before Easter Sunday, to Easter Monday |

To install it, run `./build.sh install` inside `QuackSeasons/`, then choose **Quack in Toronto Seasons** in **System Settings → Wallpaper → Screen Saver…** (on older versions of macOS, **System Settings → Screen Saver**). Its **Options** button lets you pick a season, holiday, time of day or weather instead of following the real ones.

The weather comes from [Open-Meteo](https://open-meteo.com), and is always for downtown Toronto: the saver never looks up where you are. Without a connection it shows weather that is typical for the season.
