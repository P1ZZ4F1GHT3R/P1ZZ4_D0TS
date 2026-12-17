#!/usr/bin/env python3
"""Screen time tracker & query CLI adapted from serpantinum-core for Hyprland + Quickshell."""

import argparse
import datetime
import fcntl
import json
import os
import re
import select
import signal
import socket
import sqlite3
import subprocess
import sys
import time
from pathlib import Path
from typing import IO

SYSTEM_STATES = {"Desktop", "Locked", "Quickshell", "Unknown"}
MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
WEEKDAYS = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
TITLE_SPLIT_RE = re.compile(r"\s+[-—|]\s+")


def default_state_dir() -> Path:
    env_dir = os.environ.get("QS_STATE_FOCUSTIME")
    if env_dir:
        return Path(env_dir)
    xdg_state = os.environ.get("XDG_STATE_HOME")
    base = Path(xdg_state) if xdg_state else Path.home() / ".local" / "state"
    return base / "quickshell" / "focustime"


def default_run_dir() -> Path:
    env_dir = os.environ.get("QS_RUN_FOCUSTIME")
    if env_dir:
        return Path(env_dir)
    xdg_runtime = os.environ.get("XDG_RUNTIME_DIR")
    base = Path(xdg_runtime) if xdg_runtime else Path("/tmp")
    return base / "quickshell" / "focustime"


def strip_counters(title: str) -> str:
    t = title
    for open_ch, close_ch in (("(", ")"), ("[", "]")):
        if t.startswith(open_ch):
            end = t.find(close_ch)
            if end > 1 and t[1:end].isdigit():
                t = t[end + 1 :].lstrip()
                break
    if t.endswith(")"):
        open_idx = t.rfind("(")
        if open_idx != -1 and open_idx + 1 < len(t) - 1 and t[open_idx + 1 : -1].isdigit():
            t = t[:open_idx].rstrip()
    return t


def resolve_app_name(app_class: str, title: str) -> str:
    if not app_class or app_class in SYSTEM_STATES:
        return app_class if app_class else "Unknown"
    clean = strip_counters(title)
    parts = TITLE_SPLIT_RE.split(clean)
    name = parts[-1].strip() if len(parts) > 1 else clean.strip()
    if len(name) > 25:
        return app_class[:1].upper() + app_class[1:].lower()
    return name or app_class


def classify_window(app_class: str, title: str) -> tuple[str, str]:
    c = (app_class or "").strip()
    t = (title or "").strip()
    cl = c.lower()
    tl = t.lower()
    if "quickshell" in cl or "qs-master" in tl or "qs-master" in cl:
        return ("Quickshell", "Quickshell")
    if cl == "hyprlock":
        return ("Locked", "Locked")
    c = c if c else "Unknown"
    t = t if t else c
    return (c, resolve_app_name(c, t))


def migrate_legacy_db(db_dir: Path) -> None:
    old = Path.home() / ".local" / "share" / "focustime"
    target = db_dir / "focustime.db"
    old_db = old / "focustime.db"
    if target.exists() or not old_db.exists():
        return
    db_dir.mkdir(parents=True, exist_ok=True)
    for entry in old.iterdir():
        if entry.name.startswith("focustime.db"):
            try:
                entry.rename(db_dir / entry.name)
            except OSError:
                pass


def open_db(db_path: Path, readonly: bool = False) -> sqlite3.Connection:
    if readonly:
        conn = sqlite3.connect(f"file:{db_path}?mode=ro", uri=True, timeout=5.0)
        return conn
    db_path.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(db_path, timeout=5.0)
    conn.executescript(
        """
        PRAGMA journal_mode=WAL;
        PRAGMA synchronous=NORMAL;
        CREATE TABLE IF NOT EXISTS focus_log (
            log_date TEXT,
            app_class TEXT,
            seconds INTEGER,
            app_title TEXT,
            PRIMARY KEY (log_date, app_class)
        );
        CREATE INDEX IF NOT EXISTS idx_log_date ON focus_log(log_date);
        CREATE TABLE IF NOT EXISTS focus_hourly (
            log_date TEXT,
            hour INTEGER,
            app_class TEXT,
            seconds INTEGER,
            PRIMARY KEY (log_date, hour, app_class)
        );
        CREATE TABLE IF NOT EXISTS focus_intervals (
            log_date TEXT,
            interval_idx INTEGER,
            app_class TEXT,
            seconds INTEGER,
            PRIMARY KEY (log_date, interval_idx, app_class)
        );
        CREATE TABLE IF NOT EXISTS focus_minutes (
            log_date TEXT,
            minute_idx INTEGER,
            app_class TEXT,
            seconds INTEGER,
            PRIMARY KEY (log_date, minute_idx, app_class)
        );
        """
    )
    cols = {row[1] for row in conn.execute("PRAGMA table_info(focus_log)")}
    if "app_title" not in cols:
        conn.execute("ALTER TABLE focus_log ADD COLUMN app_title TEXT")
        conn.commit()
    return conn


def pct(part: int, total: int) -> float:
    return round(part / total * 100.0, 1) if total > 0 else 0.0


def parse_date(text: str | None) -> datetime.date:
    if text:
        try:
            return datetime.date.fromisoformat(text)
        except ValueError:
            pass
    return datetime.date.today()


def month_length(d: datetime.date) -> int:
    if d.month == 12:
        nxt = datetime.date(d.year + 1, 1, 1)
    else:
        nxt = datetime.date(d.year, d.month + 1, 1)
    return (nxt - datetime.date(d.year, d.month, 1)).days


def peak_window(minutes: list[int]) -> str:
    if len(minutes) < 60:
        return "N/A"
    cur = sum(minutes[:60])
    best = None
    best_sum = 0
    if cur > 0:
        best = (0, 60)
        best_sum = cur
    for i in range(1, 1440 - 60):
        cur += minutes[i + 59] - minutes[i - 1]
        if cur > best_sum:
            best_sum = cur
            best = (i, i + 60)
    if best is None:
        return "N/A"
    start, end = best
    while start < end and minutes[start] == 0:
        start += 1
    last = end - 1
    while last > start and minutes[last] == 0:
        last -= 1
    return f"{start // 60:02d}:{start % 60:02d} - {last // 60:02d}:{last % 60:02d}"


def known_apps(conn: sqlite3.Connection) -> list[dict]:
    rows = conn.execute(
        "SELECT app_class, MAX(COALESCE(app_title, app_class)) FROM focus_log GROUP BY app_class"
    ).fetchall()
    return [{"class": r[0], "name": r[1] or r[0]} for r in rows]


def query_stats(
    conn: sqlite3.Connection,
    target: datetime.date,
    label: str,
    app: str | None = None,
    current: str = "History",
) -> dict:
    app_filter = " AND app_class = ?" if app is not None else ""
    extra = (app,) if app is not None else ()

    target_iso = target.isoformat()
    yesterday_iso = (target - datetime.timedelta(days=1)).isoformat()
    monday = target - datetime.timedelta(days=target.weekday())
    sunday = monday + datetime.timedelta(days=6)
    monday_iso = monday.isoformat()
    sunday_iso = sunday.isoformat()
    week_range = f"{MONTHS[monday.month - 1]} {monday.day} - {MONTHS[sunday.month - 1]} {sunday.day}"

    def query_sum(sql: str, params: tuple) -> int:
        row = conn.execute(sql + app_filter, params + extra).fetchone()
        return int(row[0] or 0) if row else 0

    yesterday = query_sum("SELECT SUM(seconds) FROM focus_log WHERE log_date = ?", (yesterday_iso,))
    row = conn.execute(
        f"SELECT COUNT(DISTINCT log_date), SUM(seconds) FROM focus_log WHERE log_date >= ? AND log_date <= ? AND seconds > 0{app_filter}",
        (monday_iso, sunday_iso) + extra,
    ).fetchone()
    days = int(row[0] or 0) if row else 0
    week_total = int(row[1] or 0) if row else 0
    average = week_total // days if days > 0 else 0
    total = query_sum("SELECT SUM(seconds) FROM focus_log WHERE log_date = ?", (target_iso,))

    app_rows = conn.execute(
        f"SELECT app_class, COALESCE(app_title, app_class), SUM(seconds) as secs FROM focus_log WHERE log_date = ?{app_filter} GROUP BY app_class ORDER BY secs DESC",
        (target_iso,) + extra,
    ).fetchall()
    apps = [
        {"class": r[0], "name": r[1] or r[0], "seconds": int(r[2]), "percent": pct(int(r[2]), total)}
        for r in app_rows
    ]

    week_app_rows = conn.execute(
        f"SELECT app_class, COALESCE(app_title, app_class), SUM(seconds) as secs FROM focus_log WHERE log_date >= ? AND log_date <= ?{app_filter} GROUP BY app_class ORDER BY secs DESC LIMIT 50",
        (monday_iso, sunday_iso) + extra,
    ).fetchall()
    week_apps_total = sum(int(r[2]) for r in week_app_rows)
    week_apps = [
        {"class": r[0], "name": r[1] or r[0], "seconds": int(r[2]), "percent": pct(int(r[2]), week_apps_total)}
        for r in week_app_rows
    ]

    def per_day(start_iso: str, end_iso: str) -> dict[str, int]:
        rows = conn.execute(
            f"SELECT log_date, SUM(seconds) FROM focus_log WHERE log_date >= ? AND log_date <= ?{app_filter} GROUP BY log_date",
            (start_iso, end_iso) + extra,
        ).fetchall()
        return {r[0]: int(r[1]) for r in rows}

    week_map = per_day(monday_iso, sunday_iso)
    week_data = []
    for i in range(7):
        d_iso = (monday + datetime.timedelta(days=i)).isoformat()
        week_data.append(
            {
                "date": d_iso,
                "day": WEEKDAYS[i],
                "total": week_map.get(d_iso, 0),
                "is_target": d_iso == label,
            }
        )

    first = datetime.date(target.year, target.month, 1)
    m_len = month_length(target)
    last_month_day = first + datetime.timedelta(days=m_len - 1)
    month_map = per_day(first.isoformat(), last_month_day.isoformat())
    month_data = [{"date": "", "total": -1, "is_target": False} for _ in range(first.weekday())]
    for i in range(m_len):
        d_iso = (first + datetime.timedelta(days=i)).isoformat()
        month_data.append({"date": d_iso, "total": month_map.get(d_iso, 0), "is_target": d_iso == label})

    hourly = [0] * 48
    interval_rows = conn.execute(
        f"SELECT interval_idx, SUM(seconds) FROM focus_intervals WHERE log_date = ?{app_filter} GROUP BY interval_idx",
        (target_iso,) + extra,
    ).fetchall()
    if interval_rows:
        for idx, secs in interval_rows:
            if 0 <= idx < 96:
                hourly[idx // 2] += int(secs)
    else:
        hour_rows = conn.execute(
            f"SELECT hour, SUM(seconds) FROM focus_hourly WHERE log_date = ?{app_filter} GROUP BY hour",
            (target_iso,) + extra,
        ).fetchall()
        for hr, secs in hour_rows:
            if 0 <= hr <= 23:
                hourly[hr * 2] += int(secs)

    heatmap = [[0] * 24 for _ in range(7)]
    for d_str, hr, secs in conn.execute(
        f"SELECT log_date, hour, SUM(seconds) FROM focus_hourly WHERE log_date >= ? AND log_date <= ?{app_filter} GROUP BY log_date, hour",
        (monday_iso, sunday_iso) + extra,
    ).fetchall():
        try:
            wd = datetime.date.fromisoformat(d_str).weekday()
            if 0 <= hr <= 23:
                heatmap[wd][hr] += int(secs)
        except ValueError:
            pass

    minutes = [0] * 1440
    for idx, secs in conn.execute(
        f"SELECT minute_idx, SUM(seconds) FROM focus_minutes WHERE log_date >= ? AND log_date <= ?{app_filter} GROUP BY minute_idx",
        (monday_iso, sunday_iso) + extra,
    ).fetchall():
        if 0 <= idx < 1440:
            minutes[idx] += int(secs)

    return {
        "selected_date": target_iso,
        "total": total,
        "average": average,
        "week_range": week_range,
        "yesterday": yesterday,
        "current": current,
        "apps": apps,
        "week_apps": week_apps,
        "week": week_data,
        "month": month_data,
        "hourly": hourly,
        "week_heatmap": heatmap,
        "peak_usage_str": peak_window(minutes),
        "all_known_apps": known_apps(conn),
    }


def empty_stats(target: datetime.date, current: str = "History") -> dict:
    monday = target - datetime.timedelta(days=target.weekday())
    sunday = monday + datetime.timedelta(days=6)
    week_range = f"{MONTHS[monday.month - 1]} {monday.day} - {MONTHS[sunday.month - 1]} {sunday.day}"
    return {
        "selected_date": target.isoformat(),
        "total": 0,
        "average": 0,
        "week_range": week_range,
        "yesterday": 0,
        "current": current,
        "apps": [],
        "week_apps": [],
        "week": [
            {
                "date": (monday + datetime.timedelta(days=i)).isoformat(),
                "day": WEEKDAYS[i],
                "total": 0,
                "is_target": (monday + datetime.timedelta(days=i)) == target,
            }
            for i in range(7)
        ],
        "month": [],
        "hourly": [0] * 48,
        "week_heatmap": [[0] * 24 for _ in range(7)],
        "peak_usage_str": "N/A",
        "all_known_apps": [],
    }


class HyprlandSocket:
    def __init__(self) -> None:
        self.sock_dir: Path | None = None
        self.event_sock: socket.socket | None = None
        self._buf = b""
        self.focus: tuple[str, str] | None = None

    def _find_dir(self) -> Path | None:
        sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")
        if not sig:
            return None
        xdg_rt = os.environ.get("XDG_RUNTIME_DIR", "/tmp")
        for base in (Path(xdg_rt) / "hypr" / sig, Path("/tmp/hypr") / sig):
            if (base / ".socket2.sock").exists():
                return base
        return None

    def connect(self) -> bool:
        self.close()
        d = self._find_dir()
        if d is None:
            return False
        try:
            s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
            s.connect(str(d / ".socket2.sock"))
            s.setblocking(False)
            self.sock_dir = d
            self.event_sock = s
            self._buf = b""
            self.focus = self.query_active_window()
            return True
        except OSError:
            self.close()
            return False

    def close(self) -> None:
        if self.event_sock is not None:
            try:
                self.event_sock.close()
            except OSError:
                pass
            self.event_sock = None
        self.sock_dir = None

    def query_active_window(self) -> tuple[str, str] | None:
        if self.sock_dir is None:
            return None
        try:
            with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as req:
                req.settimeout(1.0)
                req.connect(str(self.sock_dir / ".socket.sock"))
                req.sendall(b"j/activewindow")
                chunks = []
                while True:
                    chunk = req.recv(4096)
                    if not chunk:
                        break
                    chunks.append(chunk)
            raw = b"".join(chunks).decode("utf-8", errors="replace")
            win = json.loads(raw)
            if not isinstance(win, dict) or "address" not in win:
                return None
            cls = win.get("initialClass") or win.get("class") or ""
            title = win.get("initialTitle") or win.get("title") or ""
            return (str(cls), str(title))
        except (OSError, ValueError):
            return None

    def poll_events(self, timeout: float = 1.0) -> bool:
        if self.event_sock is None:
            time.sleep(timeout)
            self.connect()
            return False
        ready, _, _ = select.select([self.event_sock], [], [], timeout)
        if not ready:
            return False
        try:
            data = self.event_sock.recv(8192)
        except OSError:
            self.close()
            return False
        if not data:
            self.close()
            return False
        self._buf += data
        lines = self._buf.split(b"\n")
        self._buf = lines.pop()
        active_addr = None
        for raw_line in lines:
            line = raw_line.decode("utf-8", errors="replace")
            if line.startswith("activewindowv2>>"):
                active_addr = line[len("activewindowv2>>") :].strip()
        if active_addr is not None:
            self.focus = None if not active_addr else self.query_active_window()
            return True
        return False


class Tracker:
    def __init__(self, conn: sqlite3.Connection, state_file: Path) -> None:
        self.conn = conn
        self.state_file = state_file
        self.buffer: list[tuple[datetime.datetime, str, str, int]] = []
        self.cached: dict | None = None
        self.last_sync: float | None = None
        self.last_date: datetime.date | None = None
        self.known: set[str] = set()
        self.last_written: str | None = None

    def write_state(self) -> None:
        if self.cached is None:
            return
        text = json.dumps(self.cached, separators=(",", ":"))
        if self.last_written == text and self.state_file.exists():
            return
        self.state_file.parent.mkdir(parents=True, exist_ok=True)
        tmp = self.state_file.with_suffix(".json.tmp")
        try:
            tmp.write_text(text, encoding="utf-8")
            tmp.replace(self.state_file)
            self.last_written = text
        except OSError:
            pass

    def full_sync(self, today: datetime.date, current: str) -> None:
        data = query_stats(self.conn, today, today.isoformat(), None, current)
        self.known = {a["class"] for a in data.get("all_known_apps", []) if a.get("class")}
        self.cached = data
        self.last_sync = time.monotonic()
        self.last_date = today

    def tick(self, app_class: str, title: str, seconds: int, write: bool) -> None:
        now_dt = datetime.datetime.now()
        today = now_dt.date()
        if not app_class or app_class in SYSTEM_STATES or seconds <= 0:
            if self.cached is None or self.last_date != today:
                self.flush()
                self.full_sync(today, title)
            else:
                self.cached["current"] = title
            if write:
                self.write_state()
            return

        self.buffer.append((now_dt, app_class, title, seconds))
        stale = self.last_sync is None or (time.monotonic() - self.last_sync) > 60.0
        if self.cached is None or self.last_date != today or stale:
            self.flush()
            self.full_sync(today, title)
        else:
            d = self.cached
            d["total"] = int(d.get("total", 0)) + seconds
            d["current"] = title
            total = d["total"]
            apps = d["apps"]
            found = None
            for app in apps:
                if app["class"] == app_class:
                    found = app
                    break
            if found is not None:
                found["seconds"] = int(found["seconds"]) + seconds
                found["name"] = title
            else:
                apps.append({"class": app_class, "name": title, "seconds": seconds, "percent": 0.0})
            for app in apps:
                app["percent"] = pct(int(app["seconds"]), total)
            apps.sort(key=lambda a: int(a["seconds"]), reverse=True)
            for key in ("week", "month"):
                for item in d.get(key, []):
                    if item.get("is_target"):
                        item["total"] = int(item.get("total", 0)) + seconds
            half = now_dt.hour * 2 + (1 if now_dt.minute >= 30 else 0)
            if 0 <= half < len(d.get("hourly", [])):
                d["hourly"][half] = int(d["hourly"][half]) + seconds
            wd = today.weekday()
            if 0 <= wd < len(d.get("week_heatmap", [])) and 0 <= now_dt.hour < 24:
                d["week_heatmap"][wd][now_dt.hour] = int(d["week_heatmap"][wd][now_dt.hour]) + seconds

        if app_class not in self.known and self.cached is not None:
            self.known.add(app_class)
            self.cached["all_known_apps"].append({"class": app_class, "name": title})

        if write:
            self.write_state()
        if len(self.buffer) >= 15:
            self.flush()

    def flush(self) -> None:
        if not self.buffer:
            return
        logs: dict[tuple[str, str], int] = {}
        titles: dict[str, str] = {}
        hours: dict[tuple[str, int, str], int] = {}
        quarters: dict[tuple[str, int, str], int] = {}
        minutes: dict[tuple[str, int, str], int] = {}

        for dt, cls, title, secs in self.buffer:
            day = dt.date().isoformat()
            logs[(day, cls)] = logs.get((day, cls), 0) + secs
            titles[cls] = title
            minute = dt.hour * 60 + dt.minute
            hours[(day, dt.hour, cls)] = hours.get((day, dt.hour, cls), 0) + secs
            quarters[(day, minute // 15, cls)] = quarters.get((day, minute // 15, cls), 0) + secs
            minutes[(day, minute, cls)] = minutes.get((day, minute, cls), 0) + secs
        self.buffer.clear()

        try:
            with self.conn:
                for (day, cls), secs in logs.items():
                    self.conn.execute(
                        """
                        INSERT INTO focus_log (log_date, app_class, seconds, app_title)
                        VALUES (?, ?, ?, ?)
                        ON CONFLICT(log_date, app_class)
                        DO UPDATE SET seconds = seconds + excluded.seconds, app_title = excluded.app_title
                        """,
                        (day, cls, secs, titles[cls]),
                    )
                for table, col, rows in (
                    ("focus_hourly", "hour", hours),
                    ("focus_intervals", "interval_idx", quarters),
                    ("focus_minutes", "minute_idx", minutes),
                ):
                    for (day, idx, cls), secs in rows.items():
                        self.conn.execute(
                            f"""
                            INSERT INTO {table} (log_date, {col}, app_class, seconds)
                            VALUES (?, ?, ?, ?)
                            ON CONFLICT(log_date, {col}, app_class)
                            DO UPDATE SET seconds = seconds + excluded.seconds
                            """,
                            (day, idx, cls, secs),
                        )
        except sqlite3.Error as exc:
            print(f"screentime: cannot write screen time: {exc}", file=sys.stderr)


def load_notified(path: Path, today: datetime.date) -> tuple[bool, set[str]]:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
        if data.get("date") != today.isoformat():
            return (False, set())
        return (bool(data.get("overall", False)), set(data.get("apps", [])))
    except (OSError, ValueError):
        return (False, set())


def save_notified(path: Path, today: datetime.date, overall: bool, apps: set[str]) -> None:
    try:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(
            json.dumps({"date": today.isoformat(), "overall": overall, "apps": sorted(apps)}),
            encoding="utf-8",
        )
    except OSError:
        pass


def send_notify(title: str, body: str) -> None:
    try:
        subprocess.Popen(
            ["notify-send", "-u", "critical", "-a", "Screen Time", "-i", "preferences-system-time", title, body],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
    except OSError:
        pass


def emit_limit_event(path: Path, app_class: str, name: str, seconds: int, limit: int) -> None:
    try:
        path.parent.mkdir(parents=True, exist_ok=True)
        tmp = path.with_suffix(".json.tmp")
        tmp.write_text(
            json.dumps(
                {
                    "stamp": int(time.time() * 1e9),
                    "class": app_class,
                    "name": name,
                    "seconds": seconds,
                    "limit": limit,
                }
            ),
            encoding="utf-8",
        )
        tmp.replace(path)
    except OSError:
        pass


def load_config(path: Path, cached_mtime: list[float | None], cached_cfg: dict) -> dict:
    try:
        mtime = path.stat().st_mtime
        if cached_mtime[0] != mtime:
            cached_mtime[0] = mtime
            data = json.loads(path.read_text(encoding="utf-8"))
            if isinstance(data, dict):
                cached_cfg.clear()
                cached_cfg.update(data)
    except (OSError, ValueError):
        pass
    return cached_cfg


def _pid_is_tracker(pid: int) -> bool:
    try:
        cmdline = Path(f"/proc/{pid}/cmdline").read_bytes()
    except OSError:
        return False
    text = cmdline.decode("utf-8", "replace").replace("\0", " ")
    return "screentime.py" in text and "track" in text


def acquire_tracker_lock(run_dir: Path) -> IO[str] | None:
    """Single-instance guard for the tracker daemon.

    Quickshell does not kill Process children on reload, so every shell
    reload used to orphan the old tracker and start a duplicate writing
    to the same DB. The lock file holds the holder's PID; on conflict the
    previous tracker is SIGTERMed (its finally block flushes the buffer)
    and the lock is taken over. flock is released automatically when the
    holder dies, so stale locks are impossible.
    """
    run_dir.mkdir(parents=True, exist_ok=True)
    lock_file = run_dir / "tracker.lock"
    handle = open(lock_file, "a+")
    deadline = time.monotonic() + 10.0
    while True:
        try:
            fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
            break
        except OSError:
            handle.seek(0)
            content = handle.read().strip()
            holder_pid = int(content) if content.isdigit() else 0
            if holder_pid and holder_pid != os.getpid() and _pid_is_tracker(holder_pid):
                try:
                    os.kill(holder_pid, signal.SIGTERM)
                except OSError:
                    pass
            else:
                # Lock held by an unrecognized or recycled PID: never kill blindly.
                handle.close()
                return None
            if time.monotonic() >= deadline:
                if holder_pid and _pid_is_tracker(holder_pid):
                    try:
                        os.kill(holder_pid, signal.SIGKILL)
                    except OSError:
                        pass
                    time.sleep(0.2)
                    try:
                        fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
                        break
                    except OSError:
                        pass
                handle.close()
                return None
            time.sleep(0.25)
    handle.seek(0)
    handle.truncate()
    handle.write(str(os.getpid()))
    handle.flush()
    return handle


def cmd_track(state_dir: Path, run_dir: Path) -> int:
    lock_handle = acquire_tracker_lock(run_dir)
    if lock_handle is None:
        print("screentime: tracker lock unavailable, another instance owns it", file=sys.stderr)
        return 0
    migrate_legacy_db(state_dir)
    conn = open_db(state_dir / "focustime.db")
    state_file = run_dir / "focustime_state.json"
    lock_marker = run_dir / "locked"
    config_file = state_dir / "config.json"
    notified_file = state_dir / "limit_notified.json"
    limit_event_file = run_dir / "limit_event.json"

    tracker = Tracker(conn, state_file)
    hypr = HyprlandSocket()
    hypr.connect()

    running = True
    force_write = False

    def handle_stop(_signum, _frame) -> None:
        nonlocal running
        running = False

    def handle_sync(_signum, _frame) -> None:
        nonlocal force_write
        force_write = True

    signal.signal(signal.SIGTERM, handle_stop)
    signal.signal(signal.SIGINT, handle_stop)
    signal.signal(signal.SIGUSR1, handle_sync)

    today = datetime.date.today()
    notified_overall, notified_apps = load_notified(notified_file, today)
    cfg_mtime: list[float | None] = [None]
    cfg: dict = {}

    last = time.monotonic()
    accumulated = 0.0
    ticks = 0

    try:
        while running:
            changed = hypr.poll_events(1.0)
            if not running:
                break
            now_mono = time.monotonic()
            delta = now_mono - last
            last = now_mono
            accumulated += 1.0 if delta > 3.0 else delta
            secs = int(accumulated)
            if secs < 1 and not changed and not force_write:
                continue
            if secs >= 1:
                accumulated -= secs
                ticks += 1

            cur_date = datetime.date.today()
            if cur_date != today:
                today = cur_date
                notified_overall = False
                notified_apps = set()
                save_notified(notified_file, today, notified_overall, notified_apps)

            if ticks % 5 == 1 or force_write:
                load_config(config_file, cfg_mtime, cfg)

            excluded = {str(x).lower() for x in cfg.get("excludedApps", [])}
            overall_limit = int(cfg.get("overallDailyLimit", 0) or 0)
            app_limits = {str(k).lower(): int(v or 0) for k, v in (cfg.get("appLimits") or {}).items()}
            notify_enabled = bool(cfg.get("notifyOnLimit", True))

            if lock_marker.exists():
                app_class, app_title = ("Locked", "Locked")
            elif hypr.focus is not None:
                app_class, app_title = classify_window(hypr.focus[0], hypr.focus[1])
            else:
                app_class, app_title = ("Desktop", "Desktop")

            counted = (
                secs >= 1
                and app_class not in SYSTEM_STATES
                and app_class.lower() not in excluded
            )
            write = (ticks % 5 == 0) or force_write or ticks == 1
            force_write = False

            tracker.tick(app_class, app_title, secs if counted else 0, write)

            if counted and notify_enabled and tracker.cached is not None:
                total = int(tracker.cached.get("total", 0))
                if overall_limit > 0 and total >= overall_limit and not notified_overall:
                    send_notify("Screen Time", "Your daily screen time limit has been reached.")
                    notified_overall = True
                    save_notified(notified_file, today, notified_overall, notified_apps)

                key = app_class.lower()
                app_limit = app_limits.get(key, 0)
                if app_limit > 0 and key not in notified_apps:
                    app_entry = next(
                        (a for a in tracker.cached.get("apps", []) if a.get("class") == app_class),
                        None,
                    )
                    app_secs = int(app_entry.get("seconds", 0)) if app_entry else 0
                    app_name = (app_entry.get("name") if app_entry else None) or app_title
                    if app_secs >= app_limit:
                        send_notify("Screen Time", f"Your daily limit for {app_name} has been reached.")
                        emit_limit_event(limit_event_file, app_class, app_name, app_secs, app_limit)
                        notified_apps.add(key)
                        save_notified(notified_file, today, notified_overall, notified_apps)
    finally:
        tracker.flush()
        tracker.write_state()
        hypr.close()
        conn.close()
        lock_handle.close()
    return 0


def cmd_stats(state_dir: Path, date_str: str | None, app: str | None) -> int:
    migrate_legacy_db(state_dir)
    db_path = state_dir / "focustime.db"
    target = parse_date(date_str)
    label = date_str if date_str else target.isoformat()
    current = app if app else "History"
    if not db_path.exists():
        print(json.dumps(empty_stats(target, current), separators=(",", ":")))
        return 0
    conn = open_db(db_path, readonly=True)
    try:
        data = query_stats(conn, target, label, app, current)
        print(json.dumps(data, separators=(",", ":")))
    finally:
        conn.close()
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(prog="screentime.py")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_track = sub.add_parser("track")
    p_track.add_argument("--db-dir", type=Path, default=None)
    p_track.add_argument("--run-dir", type=Path, default=None)

    p_stats = sub.add_parser("stats")
    p_stats.add_argument("date", nargs="?", default=None)
    p_stats.add_argument("--app", default=None)
    p_stats.add_argument("--db-dir", type=Path, default=None)

    args = parser.parse_args()
    state_dir = args.db_dir if args.db_dir else default_state_dir()

    if args.cmd == "track":
        run_dir = args.run_dir if args.run_dir else default_run_dir()
        return cmd_track(state_dir, run_dir)
    if args.cmd == "stats":
        return cmd_stats(state_dir, args.date, args.app)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
