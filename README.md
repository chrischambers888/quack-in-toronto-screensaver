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
