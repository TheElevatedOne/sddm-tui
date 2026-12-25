# sddm-theme-tui

![Static Badge](https://img.shields.io/badge/CLAUDE-VIBECODED?style=for-the-badge&logo=claude&label=VIBECODED&labelColor=%23333333&color=%23de7356)

An SDDM login theme that looks like Neovim in a terminal: a buffer line on top, a dashboard with a big block clock in the middle, a lualine status line and a command line at the bottom.

![Login screen as a Neovim dashboard: a tab named login on top, a big block-digit clock, rows for user, password, session, Login and Power with their keys, and a status line that reads INSERT, the host name, the session, the date and the time](theme/preview.png)

- **The Neovim look**: the mode in the status line follows what you do (`NORMAL`, `INSERT` while you type, `SELECT` in a list, `LOGIN` while it checks), errors come up on the command line as `E: login incorrect`, lists open as floating windows.
- **Or the dialog look**: `Style=dialog` gives the first design, an ncurses-style window with a drop shadow over a blurred wallpaper and a tmux status line.

  ![The dialog style: a box-drawn login window under the clock, with a status line along the bottom](docs/dialog.png)
- **On a character grid**: every box, field and label sits on whole monospace cells. Border lines run through the middle of a cell, the way `┌─┐` does in a terminal, and land on whole pixels.
- **Blur at the edges too**: the wallpaper is drawn larger than the screen by the blur radius (`MultiEffect`, up to 64 px plus a multiplier), so the edges don't fade to black.
- **Keyboard first**: <kbd>Tab</kbd>/arrows move between fields, <kbd>←</kbd> <kbd>→</kbd> change the user or session, <kbd>F2</kbd> <kbd>F3</kbd> <kbd>F10</kbd> open the user, session and power lists, and you can start typing your password from any field. <kbd>Ctrl</kbd>+<kbd>U</kbd> and <kbd>Ctrl</kbd>+<kbd>W</kbd> work as in readline. The mouse and scroll wheel work as well.
- **dialog(1) details**: buttons look like `< Login >` with a highlighted hotkey (<kbd>Alt</kbd>+<kbd>L</kbd>, <kbd>Alt</kbd>+<kbd>P</kbd>), and windows drop a shadow 2 columns right and 1 row down. A failed login flashes the border 3 times. While the login runs, a `|/-\` spinner shows.
- **Shows what you'd want to know**: a CAPS warning in the password field, Num Lock, the keyboard layout (<kbd>F4</kbd> switches it), the host name, and a list of every session and power action SDDM allows.
- **Your colours**: `sddm-tui-colors` builds a palette from whatever background image you set, and `sddm-tui-sync` copies your hyprhue or [pywal] palette and current wallpaper instead.
- **Square, no decorations**: no rounded corners. Opaque by default; with a wallpaper set, `TerminalOpacity` makes the terminal as see-through as yours is.

## Sections

- **[Install](#install)**
  - [Turn it on](#turn-it-on)
- **[Your colours and wallpaper](#your-colours-and-wallpaper)**
  - [Colours from the background](#colours-from-the-background)
  - [Colours from hyprhue or pywal](#colours-from-hyprhue-or-pywal)
- **[Keys](#keys)**
- **[Configuration](#configuration)**
- **[Preview without logging out](#preview-without-logging-out)**
- **[Known limitations](#known-limitations)**

## Install

You need SDDM 0.20 or newer with the Qt 6 greeter (`sddm-greeter-qt6`), and Qt 6.5 or newer for `QtQuick.Effects`. The default font is GeistMono Nerd Font at 15 px, which is 11 pt (`otf-geist-mono-nerd`); its icons are used when it is installed. Any monospace font works, and without a Nerd Font the icons are left out.

Nothing gets compiled. `make install` copies the theme to `/usr/share/sddm/themes/tui` and puts `sddm-tui-colors` and `sddm-tui-sync` in `/usr/bin`.

```sh
git clone https://github.com/TheElevatedOne/sddm-tui
cd sddm-tui
sudo make install                 # PREFIX=/usr by default, honours DESTDIR
sudo make uninstall
```

`make lint` runs `qmllint` on every file. `make package` writes `build/sddm-theme-tui-<version>.tar.gz`.

### Turn it on

```sh
sudo mkdir -p /etc/sddm.conf.d
printf '[Theme]\nCurrent=tui\n' | sudo tee /etc/sddm.conf.d/theme.conf
```

`metadata.desktop` sets `QtVersion=6`, so SDDM starts the Qt 6 greeter for this theme by itself.

## Your colours and wallpaper

SDDM runs as its own user and can't read your home folder. Both scripts below write `theme.conf.user` next to `theme.conf` (SDDM reads it on top), and copy images into the theme folder when needed. They run `sudo` only for that final copy. Each one changes only its own keys and keeps the rest of the file, so you can use both.

### Colours from the background

`sddm-tui-colors` reads the theme's background image, finds its accent hue and builds the palette around it. Run it again whenever you change `Background`.

```sh
sddm-tui-colors                              # colour from the Background the theme uses now
sddm-tui-colors --set-background ~/pic.jpg   # copy pic.jpg in as the Background and colour from it
sddm-tui-colors ~/pic.jpg                    # colour from pic.jpg, keep the current Background
sddm-tui-colors --preview                    # print the palette as swatches, write nothing
sddm-tui-colors --hue 140                    # no image, just this hue (0-360)
sddm-tui-colors --reset                      # drop the colour keys
```

The accent is the peak of a hue histogram over the image's colourful mid-tone pixels (the image is scaled to 96×96 first). Grays, near-black and near-white pixels are ignored. If under 3% of the pixels are colourful, you get a neutral gray palette. The lightness steps match the shipped colours: the default wallpaper gives hue 201, which is the shipped palette.

Two rules keep text readable on any image:

- The accent gets lighter until the dark text on it (buttons, highlighted rows, the status line) has at least 4.5:1 contrast. Blues and purples need this.
- Error, warning and success keep their red, amber and green, but move at least 25° away from the accent hue. On a red wallpaper, for example, errors turn pink.

It needs ImageMagick (`magick`), or ffmpeg if ImageMagick is missing. For an animated image it reads the first frame. `--saturation 0-1` overrides how colourful the palette is.

### Colours from hyprhue or pywal

`sddm-tui-sync` copies your desktop palette and current wallpaper instead.

```sh
sddm-tui-sync                       # hyprhue palette if present, else pywal; current wallpaper
sddm-tui-sync --wallpaper ~/pic.jpg # choose the image yourself
sddm-tui-sync --no-wallpaper        # colours only
sddm-tui-sync --set Dim=0.4 --set ClockStyle=small
sddm-tui-sync --print               # show what would be written
sddm-tui-sync --reset               # back to the shipped look
```

| Source | Read from |
| --- | --- |
| Palette | `~/.cache/hyprhue/colors.json`, else `~/.cache/wal/colors.json` (`--source hyprhue\|wal\|none` to pick) |
| Wallpaper | `awww query`, `swww query`, `hyprctl hyprpaper listactive`, then pywal's `wallpaper` key |

To keep the login screen in step with your desktop, run it from hyprhue: `hyprhue --daemon -q -r sddm-tui-sync`. Each run will ask for your sudo password unless you allow the command in sudoers.

## Keys

| Key | Does |
| --- | --- |
| <kbd>Tab</kbd> <kbd>↓</kbd> / <kbd>Shift</kbd>+<kbd>Tab</kbd> <kbd>↑</kbd> | Next / previous field |
| <kbd>←</kbd> <kbd>→</kbd> | Change the user or session |
| <kbd>Space</kbd> | Open the list for the focused field |
| <kbd>Enter</kbd> | Log in, from any field. On **Power** it opens the power menu |
| <kbd>Ctrl</kbd>+<kbd>U</kbd> / <kbd>Ctrl</kbd>+<kbd>W</kbd> | Clear the password / delete a word |
| <kbd>Esc</kbd> | Close a pop-up, or clear the password |
| <kbd>F1</kbd> | Key help |
| <kbd>F2</kbd> / <kbd>F3</kbd> | User list (with **other…** to type a name) / session list |
| <kbd>F4</kbd> | Next keyboard layout (shown only when there is more than one) |
| <kbd>F10</kbd> / <kbd>Alt</kbd>+<kbd>P</kbd> | Power menu |
| <kbd>Alt</kbd>+<kbd>L</kbd> | Log in |

In a list, letters jump to the next entry that starts with that letter. <kbd>Home</kbd>, <kbd>End</kbd>, <kbd>PgUp</kbd> and <kbd>PgDn</kbd> work too.

## Configuration

Edit `/usr/share/sddm/themes/tui/theme.conf`, or put your changes in `theme.conf.user` in the same folder so package updates leave them alone. All keys go in `[General]`.

| Key | Default | Description |
| --- | --- | --- |
| `Style` | `nvim` | `nvim` (buffer line, dashboard, status line, command line) or `dialog` (ncurses window over the wallpaper, tmux status line) |
| `TerminalOpacity` | `0.78` | nvim style with a `Background` image: how solid the terminal is over it. 1 = opaque |
| `Icons` | empty | Nerd Font icons. Empty = on when `Font` is a Nerd Font that is installed |
| `Background` | empty | Image, relative to the theme folder or absolute. GIF and WebP animate. Empty = no wallpaper: the nvim style is one flat terminal colour, the dialog style uses `BackgroundColor` |
| `BackgroundColor` | `#031620` | Shown when there's no image |
| `Blur` | `true` | Blur the wallpaper |
| `BlurRadius` | `64` | 1–64 px |
| `BlurAmount` | `1.0` | 0–1 |
| `BlurMultiplier` | `0.6` | Spreads the blur past `BlurRadius`. 0 turns it off |
| `BackgroundBrightness` / `Saturation` / `Contrast` | `0` | −1 to 1 each |
| `Dim` / `DimColor` | `0.3` / `#000000` | Solid layer over the wallpaper |
| `Font` | `GeistMono Nerd Font` | Any monospace family |
| `FontSize` | `15` | Pixels (15 px is 11 pt). 0 = screen height ÷ 60, between 12 and 48 |
| `LineSpacing` | `1.25` | Cell height as a multiple of the font height |
| `NativeTextRendering` | `true` | Hint glyphs to the pixel grid like a terminal. `false` uses Qt's smoother rendering |
| `Color*` | hyprhue hue 201 | `Base`, `Surface`, `Border`, `BorderFocus`, `Text`, `Muted`, `Dim`, `Accent`, `AccentText`, `Selection`, `Error`, `Warning`, `Success`, `Shadow` |
| `Title` | `login` | Window title. `%h` is the host name |
| `Width` | `56` | Login window width in cells (44 minimum) |
| `VerticalPosition` | `0.5` | 0 = top, 1 = bottom |
| `BorderWidth` | `2` | Line width in px |
| `Shadows` | empty | Drop shadows under windows. Empty = on in the dialog style, off in the nvim style |
| `CursorBlink` | `true` | Blink the block cursor |
| `UserInput` | `select` | `select` picks from the list, `text` always asks you to type the name |
| `UserDisplay` | `name` | `name`, `realname` or `both` |
| `PasswordEcho` | `mask` | `mask` shows one `PasswordChar` per character, `none` shows nothing (like sudo), `normal` shows the text |
| `PasswordChar` | `*` | Mask character |
| `ClockStyle` | `big` | `big` (the digits of [blockfont.h](https://github.com/TheElevatedOne/blockfont.h)), `small` (one line) or `none` |
| `ClockFormat` / `DateFormat` | `hh:mm` / `dddd, d MMMM yyyy` | [Qt format strings][qtformat]. `none` hides the date |
| `StatusBar` | `bottom` | `bottom`, `top` or `none` |
| `StatusTimeFormat` / `StatusDateFormat` | `hh:mm` / `ddd d MMM` | `none` hides one. The date shows only when `ClockStyle` isn't `big` |
| `SecondaryScreen` | `clock` | Other monitors show the blurred wallpaper with a dim clock (`clock`) or nothing else (`blank`) |

## Preview without logging out

`test/preview.py` loads the theme with mock SDDM objects: 3 users, 4 sessions, 2 keyboard layouts and every power action. It needs PySide6 (`pyside6`). The password `password` "logs in" and anything else fails. Nothing is ever logged in or powered off.

```sh
make preview                                    # a window you can type into
python3 test/preview.py --shot out.png --keys F10 Down
python3 test/preview.py --size 3840x2160 --set Blur=false --shot 4k.png
make shots                                      # every state into build/shots/
```

Screenshots render headless on the GPU (Qt's `offscreen` platform with OpenGL), since the software renderer can't run the blur. Other flags: `--secondary`, `--caps`, `--users 0` (type the name), `--theme DIR`.

## Known limitations

- **Keyboard layout switching** (<kbd>F4</kbd>) needs SDDM's X11 greeter. On a Wayland greeter, SDDM may report a single layout, and then the key and its hint are hidden.
- **Avatars aren't shown.** A terminal has no pictures. The user list shows the login name and real name.
- **Glyphs**: the theme uses box drawing, `◀ ▶ • × ●` and arrows. Geist Mono and JetBrains Mono have them all. Another font may borrow missing glyphs from a fallback font, and those can be a different width.

## License

[GPL-3.0-or-later](LICENSE)

[pywal]: https://github.com/dylanaraps/pywal
[qtformat]: https://doc.qt.io/qt-6/qml-qtqml-qt.html#formatDateTime-method
