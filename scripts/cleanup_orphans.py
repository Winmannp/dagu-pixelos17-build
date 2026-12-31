#!/usr/bin/env python3
"""Kill leftover repo-sync git fetches except the intentional --depth=1 shallow fetches."""
import os, signal, glob, time

KEEP_MARKERS = ["--depth=1", "fetch-themepicker", "fetch-chromium", "CHROMIUM_FETCH_DONE", "THEMEPICKER_FETCH_DONE"]

def cmdline(pid):
    try:
        with open(f"/proc/{pid}/cmdline", "rb") as f:
            return f.read().replace(b"\0", b" ").decode("utf-8", "replace").strip()
    except Exception:
        return ""

def ppid(pid):
    try:
        with open(f"/proc/{pid}/stat") as f:
            s = f.read()
        return int(s.rsplit(")", 1)[1].split()[1])
    except Exception:
        return 0

def ancestor_chain(pid):
    seen = set()
    p = pid
    while p and p not in seen and p != 1:
        seen.add(p)
        p = ppid(p)
        yield p

def keep(pid):
    for q in [pid, *list(ancestor_chain(pid))]:
        c = cmdline(q)
        if any(m in c for m in KEEP_MARKERS):
            return True
    return False

suspects = []
for p in os.listdir("/proc"):
    if not p.isdigit():
        continue
    c = cmdline(int(p))
    if not c:
        continue
    if any(k in c for k in ["git fetch", "git-remote-https", "git index-pack", "git remote-https", "bin/repo sync", "git-upload-pack"]) or ("git" in c and "fetch" in c):
        suspects.append(int(p))

killed, kept = [], []
for pid in sorted(suspects):
    c = cmdline(pid)
    if keep(pid):
        kept.append((pid, c[:100]))
    else:
        try:
            os.kill(pid, signal.SIGKILL)
            killed.append((pid, c[:100]))
        except ProcessLookupError:
            pass
        except Exception as e:
            print("kill err", pid, e)

print("KEPT:")
for pid, c in kept:
    print(" ", pid, c)
print("KILLED:", len(killed))
for pid, c in killed[:30]:
    print(" ", pid, c)

# clean tmp packs not belonging to kept shallow fetches
removed = 0
for path in glob.glob("/home/ubuntu/pixelos/.repo/project-objects/**/objects/pack/tmp_pack_*", recursive=True):
    if "chromium-webview" in path or "themepicker" in path:
        continue
    try:
        os.remove(path); removed += 1
    except Exception as e:
        print("rm err", path, e)
print("removed tmp packs:", removed)
