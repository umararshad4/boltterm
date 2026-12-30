"""Exercise real BoltTerm zsh widgets with an isolated HOME and a private history."""
import fcntl
import os
from pathlib import Path
import pty
import re
import select
import sqlite3
import struct
import tempfile
import termios
import time

ROOT = Path(__file__).resolve().parents[1]
SHELL = Path(os.environ.get("BT_SHELL_ROOT", ROOT / "shell")).resolve()
BIN = (SHELL.parents[1] / "MacOS/bolt-history" if SHELL.parent.name == "Resources"
       else SHELL.parent / "build/bolt-history")
PROMPT = b"\x1b[?2004h"
CLOSED = b"\x1b[?1049l"


def environment(home, profile="fast", enabled=True):
    state = home / "Library/Application Support/BoltTerm"
    state.mkdir(mode=0o700, parents=True, exist_ok=True)
    return dict(LANG="en_US.UTF-8", HOME=str(home), PATH="/usr/bin:/bin", TERM="xterm-256color",
                TERM_PROGRAM="BoltTerm", BOLTTERM_PROFILE=profile, ZDOTDIR=str(SHELL),
                BOLTTERM_STATE=str(state), BOLTTERM_SMART_HISTORY=str(int(enabled)))


class Shell:
    def __init__(self, env):
        self.env = env

    def __enter__(self):
        start = time.perf_counter()
        self.pid, self.fd = pty.fork()
        if self.pid == 0:
            os.chdir(self.env["HOME"])
            fcntl.ioctl(1, termios.TIOCSWINSZ, struct.pack("HHHH", 30, 132, 0, 0))
            os.execve("/bin/zsh", ["zsh", "-di"], self.env)
        self.until(PROMPT)
        self.start_ms = (time.perf_counter() - start) * 1000
        return self

    def until(self, marker, send=b""):
        if send:
            os.write(self.fd, send)
        buf = b""
        deadline = time.monotonic() + 5
        while time.monotonic() < deadline:
            if not select.select([self.fd], [], [], .1)[0]:
                continue
            chunk = os.read(self.fd, 65536)
            if not chunk:
                break
            if b"\x1b[6n" in chunk:
                os.write(self.fd, b"\x1b[29;1R")
            buf += chunk
            if marker in re.sub(rb"\x1b\[[0-9;]*m", b"", buf):
                return buf
        raise AssertionError((marker, buf[-400:]))

    def __exit__(self, *exc):
        os.close(self.fd)
        os.waitpid(self.pid, 0)


def main():
    with tempfile.TemporaryDirectory() as tmp:
        home = Path(tmp).resolve()
        env = environment(home)
        state = Path(env["BOLTTERM_STATE"])
        (home / ".git").mkdir()
        (home / "sub").mkdir()
        with Shell(env) as sh:
            assert not (state / "commands.sqlite3").exists()
            for line in ["echo café-test", "echo café-test", "false", " echo private",
                         "echo --password demo", "cd sub"]:
                sh.until(PROMPT, line.encode() + b"\r")
            rows = sh.until(b"Esc Cancel", b"\x12")
            assert rows.count("café-test".encode()) == 1 and b"echo private" not in rows, rows
            assert b"false" in rows and b"password" not in rows
            assert b"No matches" in sh.until(b"Esc Cancel", b"\t")
            assert b"false" in sh.until(b"Esc Cancel", b"\t")
            assert b"Session" in sh.until(b"Esc Cancel", b"\t")
            failed = sh.until(b"Esc Cancel", b"\x06")
            assert b"false" in failed and b"Exit 1" in failed and b"cd sub" not in failed
            sh.until(CLOSED, b"\x1b")
            sh.until(b"Esc Cancel", b"\x1b[A")
            sh.until(b"2 runs", "café".encode())
            sh.until("café-test".encode(), b"\r")
            sh.until(PROMPT, b"\x15echo remaining\r")
            sh.until(b"No matches", b"echo unsent-draft\x12")
            sh.until(b"unsent-draft", b"\x1b")
            sh.until(PROMPT, b"\x15echo restored\r")
            sh.until(b"Esc Cancel", b"\x12")
            sh.until(b"> echo remaining", b"\x1b[200~echo\nremaining\x1b[201~")
            sh.until(CLOSED, b"\x1b")
        db = state / "commands.sqlite3"
        assert db.stat().st_mode & 0o077 == 0
        with sqlite3.connect(db) as conn:
            assert conn.execute("SELECT count(*) FROM runs WHERE cmd='echo café-test'").fetchone()[0] == 2
            assert conn.execute("SELECT count(*) FROM runs WHERE cmd LIKE '%private%' OR cmd LIKE '%password%'").fetchone()[0] == 0
        # Narrowing a complete result set must still see other shells' commits.
        with Shell(dict(env, BOLTTERM_HISTORY_VIEW="focus")) as sh:
            sh.until(b"BoltTermHistory;", b"\x12")
            sh.until(b"|Z|", b"Z")
            assert b"No matches" in sh.until(b"|ZQ|", b"Q")
            with sqlite3.connect(db) as writer:
                writer.execute("INSERT INTO runs(cmd,cwd,session,code,ms,stamp) VALUES(?,?,?,?,?,?)",
                               ("echo zqx café", str(home), "peer", 0, 1, 100))
            assert b"echo zqx" in sh.until(b"|ZQX|", b"X")
            sh.until(b"No matches", b"!")
            sh.until(b"echo zqx", b"\x7f")
            sh.until(CLOSED, b"\x1b")
        # The import reads a separate database without editing it. Duplicate IDs,
        # credentials, deleted commands and agent rows must not leak into search.
        source = home / "old history.db"
        with sqlite3.connect(source) as src:
            src.execute("CREATE TABLE history(id,command,cwd,session,exit,duration,timestamp,deleted_at,author)")
            src.executemany("INSERT INTO history VALUES(?,?,'/tmp','from-atuin',0,42000000,1000000000,?,?)", [
                ("a", "echo imported", None, "local"),
                ("b", "echo removed", 1, "local"),
                ("c", "echo agent", None, "codex"),
                ("d", "tool --token=redacted", None, "local"),
                ("e", "echo first\nsecond", None, "local"),
            ])
        snapshot = source.read_bytes()
        with Shell(environment(home, "personal")) as sh:
            for n in (1, 0):
                out = sh.until(PROMPT, b"smart-history import-atuin 'old history.db'\r")
                assert f"Imported {n} commands.".encode() in out, out
            sh.until(b"Esc Cancel", b"\x12")
            sh.until(b"echo imported", b"impor")
            sh.until(CLOSED, b"\x1b")
        assert source.read_bytes() == snapshot
        with sqlite3.connect(db) as conn:
            assert conn.execute("SELECT cmd,ms FROM runs WHERE source IS NOT NULL").fetchall() == [("echo imported",42)]
        with Shell(environment(home, "omz")) as sh:
            sh.until(b"Smart History", b"\x1b[A")
            sh.until(CLOSED, b"\x03")
        # Native windows send only a displayed index. Selecting a row must
        # restore the editable command without executing its contents.
        with Shell(dict(env, BOLTTERM_HISTORY_VIEW="focus")) as sh:
            sh.until(b"BoltTermHistory;", b"\x12")
            sh.until(b"|imported|", b"imported")
            # The first frame predates the query. A late click must not
            # accept a different command from the refreshed list.
            updated = sh.until(b"|imported|", b"\x1b[910;1~")
            versions = re.findall(rb"\|imported\|[^|]*\|(\d+)\|", updated)
            assert versions, updated
            sh.until(b"echo imported", b"\x1b[910;" + versions[-1] + b"~")
            sh.until(PROMPT, b"\x15echo done\r")
        with sqlite3.connect(db) as conn:
            assert conn.execute("SELECT count(*) FROM runs WHERE cmd='echo imported'").fetchone()[0] == 1
        with Shell(environment(home, enabled=False)) as sh:
            sh.until(b"history-incremental-search-backward", b"bindkey '^R'\r")
        print("Smart History PTY, selection, filters, privacy and opt-out passed.")


if __name__ == "__main__":
    main()
