#!/usr/bin/env python3
"""Read-only RevenueCat check: list projects, print resume/ats matches
and their apps (package/bundle). Never prints the key."""
import json, os, urllib.request

key = os.environ.get("REVENUECAT_DEV_KEY", "")
if not key:
    print("REVENUECAT_DEV_KEY missing")
    raise SystemExit(0)

def get(path):
    req = urllib.request.Request(
        "https://api.revenuecat.com" + path,
        headers={"Authorization": f"Bearer {key}", "Accept": "application/json"},
    )
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read().decode())

data = get("/v2/projects?limit=100")
items = data.get("items", [])
print(f"projects={len(items)} next={bool(data.get('next_page'))}")
for p in items:
    name = (p.get("name") or "").lower()
    if "resume" in name or "ats" in name or "cv" in name:
        print("MATCH", p.get("id"), p.get("name"))
        apps = get(f"/v2/projects/{p['id']}/apps?limit=20")
        for a in apps.get("items", []):
            print(" APP", a.get("id"), a.get("name"), a.get("type"),
                  (a.get("play_store") or {}).get("package_name"),
                  (a.get("app_store") or {}).get("bundle_id"))
print("done")
