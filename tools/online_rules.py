"""Tries online/firestore.rules on Google's emulators: what a player may do, and
what nobody may. Start them first: see docs/ACCOUNTS.md.

    python tools/online_rules.py
"""
import base64, json, sys, time, urllib.error, urllib.request

AUTH = "http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=none"
STORE = "http://127.0.0.1:8085/v1/projects/demo-stick/databases/(default)/documents"
failed = 0


def ask(method, url, body=None, token=None):
    head = {"Content-Type": "application/json"}
    if token:
        head["Authorization"] = "Bearer " + token
    req = urllib.request.Request(url, None if body is None else json.dumps(body).encode(), head, method=method)
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, {}


def join(name):
    code, got = ask("POST", AUTH, {"email": f"{name}{time.time_ns()}@example.com", "password": "made-up-one", "returnSecureToken": True})
    assert code == 200, code
    return got["localId"], got["idToken"]


def save(size=1000, **other):
    fields = {"erased": {"booleanValue": False}, "build": {"integerValue": "10500"}, "play": {"doubleValue": 12.5},
              "saved": {"integerValue": "1"}, "level": {"integerValue": "3"}, "world": {"integerValue": "1"},
              "stage": {"integerValue": "2"}, "gold": {"stringValue": "12"},
              "data": {"bytesValue": base64.b64encode(b"x" * size).decode()}}
    fields.update(other)
    return {"fields": {k: v for k, v in fields.items() if v is not None}}


def check(what, code, allowed):
    global failed
    good = (code == 200) if allowed else (code in (401, 403))
    failed += not good
    print(f"  [{'ok' if good else 'FAIL'}] {'may' if allowed else 'may not'}: {what} ({code})")


ann, ann_key = join("ann")
bob, bob_key = join("bob")
hers = f"{STORE}/players/{ann}/saves"
check("write her own", ask("PATCH", hers + "/0", save(), ann_key)[0], True)
check("read her own", ask("GET", hers + "/0", None, ann_key)[0], True)
check("list her own", ask("GET", hers, None, ann_key)[0], True)
check("note one as erased", ask("PATCH", hers + "/1", save(erased={"booleanValue": True}, data=None, level=None), ann_key)[0], True)
check("delete her own", ask("DELETE", hers + "/1", None, ann_key)[0], True)
check("a stranger read hers", ask("GET", hers + "/0")[0], False)
check("another player read hers", ask("GET", hers + "/0", None, bob_key)[0], False)
check("another player list hers", ask("GET", hers, None, bob_key)[0], False)
check("another player write hers", ask("PATCH", hers + "/0", save(), bob_key)[0], False)
check("another player delete hers", ask("DELETE", hers + "/0", None, bob_key)[0], False)
check("a stranger write hers", ask("PATCH", hers + "/0", save())[0], False)
check("a forged login", ask("GET", hers + "/0", None, "eyJhbGciOiJub25lIn0.e30.")[0], False)
check("a sixth save", ask("PATCH", hers + "/5", save(), ann_key)[0], False)
check("a save of another name", ask("PATCH", hers + "/films", save(), ann_key)[0], False)
check("a huge one", ask("PATCH", hers + "/2", save(size=400000), ann_key)[0], False)
check("other things in it", ask("PATCH", hers + "/2", save(film={"stringValue": "x"}), ann_key)[0], False)
check("one without the save", ask("PATCH", hers + "/2", save(data=None), ann_key)[0], False)
check("text for a save", ask("PATCH", hers + "/2", save(data={"stringValue": "x"}), ann_key)[0], False)
check("anything beside the saves", ask("PATCH", f"{STORE}/players/{ann}", {"fields": {}}, ann_key)[0], False)
check("anything elsewhere", ask("PATCH", f"{STORE}/public/page", {"fields": {}}, ann_key)[0], False)
name = hers.split("/v1/")[1]
code, got = ask("GET", hers + "/0", None, ann_key)
commit = lambda stamp, key: ask("POST", STORE + ":commit", {"writes": [{"update": {"name": name + "/0", **save()}, "currentDocument": {"updateTime": stamp}}]}, key)[0]
check("another player write hers the way the game does", commit(got["updateTime"], bob_key), False)
check("write over what she has seen", commit(got["updateTime"], ann_key), True)
stale = commit("2020-01-01T00:00:00Z", ann_key)
failed += stale != 400
print(f"  [{'ok' if stale == 400 else 'FAIL'}] may not: write over what she has not seen ({stale})")
check("everybody's list", ask("GET", f"{STORE}/players", None, ann_key)[0], False)
print(f"--- {failed} failed ---")
sys.exit(failed > 0)
