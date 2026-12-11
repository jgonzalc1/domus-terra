"""Scan reachable Git blobs for selected credential formats. Never print values."""
import re
import subprocess
import sys

patterns = {
    "Recurrente key": re.compile(rb"\bsk_(?:live|test)_[A-Za-z0-9_-]{16,}"),
    "Webhook signing secret": re.compile(rb"\bwhsec_[A-Za-z0-9+/=_-]{16,}"),
    "Supabase secret key": re.compile(rb"\bsb_secret_[A-Za-z0-9_-]{16,}"),
    "Private key": re.compile(rb"-----BEGIN (?:RSA |EC |OPENSSH |ENCRYPTED )?PRIVATE KEY-----"),
    "GitHub token": re.compile(rb"\b(?:gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{40,})"),
}
objects = subprocess.check_output(["git", "rev-list", "--objects", "--all"]).splitlines()
scanned = 0
hits = 0
for obj in objects:
    sha = obj.split(b" ", 1)[0].decode("ascii")
    if subprocess.check_output(["git", "cat-file", "-t", sha]).strip() != b"blob":
        continue
    data = subprocess.check_output(["git", "cat-file", "blob", sha])
    scanned += 1
    for name, pattern in patterns.items():
        if pattern.search(data):
            print(f"Possible {name}; blob {sha}")
            hits += 1
print(f"Scanned {scanned} blobs; findings: {hits}")
sys.exit(bool(hits))
