"""Paired PTY benchmark using the same generated commands. No user data."""
from pathlib import Path
import os
import runpy
import shutil
import sqlite3
import statistics
import subprocess
import tempfile
import time

api = runpy.run_path(str(Path(__file__).resolve().parents[1] / "tests/history.py"))
Shell, environment, BIN = (api[k] for k in ("Shell", "environment", "BIN"))
COUNT = 35000
ROUNDS = 20


def seed(home):
    env = environment(home, "personal")
    atuin = shutil.which("atuin")
    assert atuin, "Atuin must be installed to run the comparison"
    config = home / ".config/atuin"
    config.mkdir(parents=True)
    (config / "config.toml").write_text(
        'auto_sync=false\nupdate_check=false\nsearch_mode="daemon-fuzzy"\n'
        '[daemon]\nenabled=false\nautostart=false\n')
    (home / ".atuin/bin").mkdir(parents=True)
    (home / ".atuin/bin/atuin").symlink_to(atuin)
    (home / ".zshrc").write_text('eval "$(atuin init zsh)"\nPROMPT="bench-ready> "\n')
    subprocess.run([atuin, "history", "list"], env=dict(env, ATUIN_SESSION="0"*32),
                   cwd=home, stdout=subprocess.DEVNULL, check=True)
    source = home / ".local/share/atuin/history.db"
    with sqlite3.connect(source) as db:
        stamp = time.time_ns()
        db.executemany("INSERT INTO history(id,timestamp,duration,exit,command,cwd,session,hostname,author,shell) VALUES(?,?,?,?,?,?,?,?,?,?)",
                       ((f"{i:032x}", stamp-(COUNT-i)*10**9, 10000000, 0, f"echo sample{i%7000:05}",
                         str(home), "1"*32, "test:local", "local", "zsh") for i in range(COUNT)))
        # Match the two local optimizations on this Mac, even for the isolated fixture.
        user = """deleted_at IS NULL AND (CASE WHEN author IS NULL OR trim(author) = ''
            THEN CASE WHEN instr(hostname, ':') > 0 THEN substr(hostname, instr(hostname, ':') + 1)
            ELSE hostname END ELSE author END NOT IN ('claude-code','codex','copilot','opencode','pi'))"""
        db.execute(f"CREATE INDEX recent_user ON history(timestamp) WHERE {user}")
        db.execute(f"CREATE INDEX user_lookup ON history(command,timestamp,id,shell,author,hostname,deleted_at) WHERE {user}")
        db.execute("ANALYZE")
    for count in [COUNT, 0]:
        result = subprocess.check_output([BIN, "import-atuin", source], env=env)
        assert result == f"Imported {count} commands.\n".encode(), result
    return env


def trial(shell, key):
    start = time.perf_counter()
    shell.until(b"sample06999", key)
    elapsed = (time.perf_counter()-start)*1000
    shell.until(b"bench-ready>", b"\x1b")
    time.sleep(.03)
    return elapsed


with tempfile.TemporaryDirectory() as tmp:
    home = Path(tmp).resolve()
    env = seed(home)
    with Shell(dict(env, BOLTTERM_SMART_HISTORY="0")) as old, Shell(env) as new:
        pairs = []
        for i in range(ROUNDS+1):
            key = b"\x12" if i%4 < 2 else b"\x1b[A"
            order = [old,new] if i%2 else [new,old]
            values = {s:trial(s,key) for s in order}
            if i:
                pairs.append((values[old],values[new]))
            else:
                print("First open in ms",round(values[old],2),round(values[new],2),flush=True)
        for name, times in zip(["Atuin","Smart History"],zip(*pairs)):
            print(name,"median ms",round(statistics.median(times),2),"p95 ms",round(sorted(times)[18],2))
        print("Smart History wins",sum(b<a for a,b in pairs),"of",ROUNDS)
