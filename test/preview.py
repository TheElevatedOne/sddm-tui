#!/usr/bin/env python3
"""Run the theme outside SDDM with mock greeter objects.

    test/preview.py                       # window you can type into; password is "password"
    test/preview.py --shot out.png        # render one frame offscreen and save it
    test/preview.py --shot out.png --keys F10 Down   # press keys first

Mocks the context objects the SDDM greeter gives a theme: sddm, userModel, sessionModel,
keyboard, config, primaryScreen and screenModel. Nothing is ever logged in or powered off.
"""
import argparse
import atexit
import json
import tempfile
import configparser
import os
import sys
from pathlib import Path

from PySide6.QtCore import (QAbstractListModel, QByteArray, QModelIndex, QObject, QRect,
                            QSettings, QSize, Qt, QTimer, QUrl, Property, Signal, Slot)
from PySide6.QtGui import QGuiApplication, QKeyEvent
from PySide6.QtCore import QEvent
from PySide6.QtQml import QQmlPropertyMap
from PySide6.QtQuick import QQuickView
import warnings
warnings.filterwarnings("ignore", category=DeprecationWarning)


class ListModel(QAbstractListModel):
    def __init__(self, roles, rows, last_index=0, parent=None):
        super().__init__(parent)
        self._roles = roles
        self._rows = rows
        self._last = last_index

    def roleNames(self):
        return {Qt.UserRole + 1 + i: QByteArray(r.encode()) for i, r in enumerate(self._roles)}

    def rowCount(self, parent=QModelIndex()):
        return 0 if parent.isValid() else len(self._rows)

    def data(self, index, role):
        if not index.isValid():
            return None
        i = role - Qt.UserRole - 1
        if 0 <= i < len(self._roles):
            return self._rows[index.row()].get(self._roles[i])
        return None

    def _count(self):
        return len(self._rows)

    def _last_index(self):
        return self._last

    def _last_user(self):
        return self._rows[self._last].get("name", "") if self._rows else ""

    count = Property(int, _count, constant=True)
    lastIndex = Property(int, _last_index, constant=True)
    lastUser = Property(str, _last_user, constant=True)


class Layout(QObject):
    def __init__(self, short, long, parent=None):
        super().__init__(parent)
        self._s, self._l = short, long

    shortName = Property(str, lambda s: s._s, constant=True)
    longName = Property(str, lambda s: s._l, constant=True)


class Keyboard(QObject):
    changed = Signal()

    def __init__(self, caps=False, layouts=("us", "cz")):
        super().__init__()
        self._caps = caps
        self._num = True
        self._layouts = [Layout(l, l, self) for l in layouts]
        self._current = 0

    def _get_current(self):
        return self._current

    def _set_current(self, v):
        self._current = v
        self.changed.emit()

    capsLock = Property(bool, lambda s: s._caps, notify=changed)
    numLock = Property(bool, lambda s: s._num, notify=changed)
    layouts = Property(list, lambda s: s._layouts, notify=changed)
    currentLayout = Property(int, _get_current, _set_current, notify=changed)


class Greeter(QObject):
    loginFailed = Signal()
    loginSucceeded = Signal()
    informationMessage = Signal(str)

    def __init__(self, host, power=True):
        super().__init__()
        self._host = host
        self._power = power

    hostName = Property(str, lambda s: s._host, constant=True)
    canPowerOff = Property(bool, lambda s: s._power, constant=True)
    canReboot = Property(bool, lambda s: s._power, constant=True)
    canSuspend = Property(bool, lambda s: s._power, constant=True)
    canHibernate = Property(bool, lambda s: s._power, constant=True)
    canHybridSleep = Property(bool, lambda s: False, constant=True)

    @Slot(str, str, int)
    def login(self, user, password, session):
        print(f"[mock] login user={user!r} session={session} password={'*' * len(password)}", flush=True)
        if password == "password":
            QTimer.singleShot(700, self.loginSucceeded.emit)
        else:
            QTimer.singleShot(900, self.loginFailed.emit)

    @Slot()
    def powerOff(self): print("[mock] powerOff", flush=True)

    @Slot()
    def reboot(self): print("[mock] reboot", flush=True)

    @Slot()
    def suspend(self): print("[mock] suspend", flush=True)

    @Slot()
    def hibernate(self): print("[mock] hibernate", flush=True)

    @Slot()
    def hybridSleep(self): print("[mock] hybridSleep", flush=True)


def load_config(theme: Path, extra: list[str]) -> QQmlPropertyMap:
    meta = configparser.ConfigParser(interpolation=None)
    meta.optionxform = str
    meta.read(theme / "metadata.desktop")
    conf = meta.get("SddmGreeterTheme", "ConfigFile", fallback="theme.conf")
    cfg = QQmlPropertyMap()
    # With Qt's own parser, as SDDM does: it has its ways with commas and quotes.
    for file in (theme / conf, theme / (conf + ".user")):
        ini = QSettings(str(file), QSettings.IniFormat)
        for k in ini.allKeys():
            cfg.insert(k, ini.value(k))
    for kv in extra:
        k, _, v = kv.partition("=")
        cfg.insert(k, v)
    return cfg


KEYS = {name[4:].lower(): getattr(Qt.Key, name) for name in dir(Qt.Key) if name.startswith("Key_")}


def press(view, spec):
    """spec: a key name (F10, Down, Return), 'type:text', or 'wait:ms'."""
    win = view
    if spec.startswith("type:"):
        for c in spec[5:]:
            for t in (QEvent.KeyPress, QEvent.KeyRelease):
                QGuiApplication.sendEvent(win, QKeyEvent(t, 0, Qt.NoModifier, c))
        return
    mods = Qt.NoModifier
    parts = spec.split("+")
    for m in parts[:-1]:
        mods |= {"ctrl": Qt.ControlModifier, "alt": Qt.AltModifier, "shift": Qt.ShiftModifier}[m.lower()]
    key = KEYS[parts[-1].lower()]
    for t in (QEvent.KeyPress, QEvent.KeyRelease):
        QGuiApplication.sendEvent(win, QKeyEvent(t, key, mods, ""))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--theme", default=str(Path(__file__).resolve().parent.parent / "theme"))
    ap.add_argument("--size", default="1920x1080")
    ap.add_argument("--shot", help="save a PNG and exit")
    ap.add_argument("--keys", nargs="*", default=[], help="keys to press before the shot")
    ap.add_argument("--delay", type=int, default=600, help="ms to wait before the shot")
    ap.add_argument("--secondary", action="store_true", help="render as a non-primary screen")
    ap.add_argument("--caps", action="store_true", help="pretend Caps Lock is on")
    ap.add_argument("--users", type=int, default=3, help="number of mock users (0 = type the name)")
    ap.add_argument("--set", action="append", default=[], metavar="KEY=VALUE", help="override a theme.conf key")
    args = ap.parse_args()

    w, h = (int(x) for x in args.size.split("x"))
    if args.shot:
        # Headless, but on the GPU: the software renderer can't run MultiEffect's blur.
        screens = Path(tempfile.gettempdir()) / f"tui-sddm-offscreen-{os.getpid()}.json"
        screens.write_text(json.dumps({"screens": [
            {"name": "preview", "x": 0, "y": 0, "width": w, "height": h, "logicalDpi": 96}]}))
        atexit.register(screens.unlink, missing_ok=True)
        os.environ["QT_QPA_PLATFORM"] = f"offscreen:configfile={screens}"
        os.environ.setdefault("QT_QUICK_BACKEND", "rhi")
        os.environ.setdefault("QSG_RHI_BACKEND", "opengl")
    app = QGuiApplication(sys.argv)
    theme = Path(args.theme).resolve()

    all_users = [
        {"name": "alice", "realName": "Alice", "homeDir": "/home/alice", "icon": "", "needsPassword": True},
        {"name": "guest", "realName": "Guest Account", "homeDir": "/home/guest", "icon": "", "needsPassword": False},
        {"name": "root", "realName": "", "homeDir": "/root", "icon": "", "needsPassword": True},
        {"name": "build", "realName": "Build Bot", "homeDir": "/var/lib/build", "icon": "", "needsPassword": True},
    ]
    users = ListModel(["name", "realName", "homeDir", "icon", "needsPassword"], all_users[:args.users])
    sessions = ListModel(["file", "type", "name", "exec", "comment"], [
        {"name": "Hyprland", "file": "hyprland.desktop", "type": "wayland", "exec": "Hyprland", "comment": ""},
        {"name": "Hyprland (uwsm)", "file": "hyprland-uwsm.desktop", "type": "wayland", "exec": "uwsm", "comment": ""},
        {"name": "Plasma (Wayland)", "file": "plasma.desktop", "type": "wayland", "exec": "startplasma", "comment": ""},
        {"name": "Xfce Session", "file": "xfce.desktop", "type": "x11", "exec": "startxfce4", "comment": ""},
    ], last_index=0)
    greeter = Greeter("archbox")
    keyboard = Keyboard(caps=args.caps)
    cfg = load_config(theme, args.set)

    view = QQuickView()
    view.setColor(Qt.black)
    view.setResizeMode(QQuickView.SizeRootObjectToView)
    ctx = view.rootContext()
    for name, obj in (("sddm", greeter), ("userModel", users), ("sessionModel", sessions),
                      ("keyboard", keyboard), ("config", cfg)):
        ctx.setContextProperty(name, obj)
    ctx.setContextProperty("primaryScreen", not args.secondary)
    ctx.setContextProperty("screenModel", None)
    view.engine().warnings.connect(lambda ws: [print("QML:", x.toString(), file=sys.stderr) for x in ws])
    view.resize(QSize(w, h))
    view.setSource(QUrl.fromLocalFile(str(theme / "Main.qml")))
    if view.status() == QQuickView.Error:
        for e in view.errors():
            print(e.toString(), file=sys.stderr)
        return 1
    view.setTitle("tui sddm preview")
    view.show()
    view.setGeometry(QRect(0, 0, w, h))
    view.requestActivate()

    if not args.shot:
        return app.exec()

    def step(i=0):
        if i < len(args.keys):
            spec = args.keys[i]
            if spec.startswith("wait:"):
                QTimer.singleShot(int(spec[5:]), lambda: step(i + 1))
                return
            press(view, spec)
            QTimer.singleShot(60, lambda: step(i + 1))
        else:
            QTimer.singleShot(args.delay, shoot)

    def shoot():
        img = view.grabWindow()
        img.save(args.shot)
        print(f"saved {args.shot} {img.width()}x{img.height()} ({view.rendererInterface().graphicsApi().name}, screen {view.screen().geometry().width()}x{view.screen().geometry().height()})")
        app.quit()

    QTimer.singleShot(300, step)
    return app.exec()


if __name__ == "__main__":
    sys.exit(main())
