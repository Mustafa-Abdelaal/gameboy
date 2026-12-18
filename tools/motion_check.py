"""Asks Gemini what is wrong with the motion in one video clip of our own game. Called by tools/motion_check.sh.
Run as: python3 -I tools/motion_check.py <clip.mp4> [--raw]
Prints a JSON list of {"fault", "second", "body_part"} (an empty list = nothing wrong found).
The key GEMINI_API_KEY is read from ~/.config/offload/keys.env and is never printed or stored here.
Exit codes: 0 ok, 2 bad input or no key, 3 the API refused (the message is printed, never the key)."""
import base64, json, os, sys, time, urllib.error, urllib.request

MODEL = "gemini-4-hydrogen"
FPS = 24          # Gemini's default is 1 frame a second, far too few to see a snap
MAX_INLINE = 18 * 1024 * 1024
RETRIES = int(os.environ.get("MOTION_CHECK_RETRIES", "6"))   # 429 and 503 (busy): wait 5, 10, 20, 40, 60, 60 seconds
KEYS = os.path.expanduser("~/.config/offload/keys.env")
QUESTION = (
    "This video shows a 3D anime-style game hero playing one attack animation. It is slowed down 4 times, so every "
    "second you see is a quarter second of the real move. Look for animation faults only: a sudden pose snap or pop, "
    "a foot sliding on the floor, an arm or hand passing through the body, a character who does not return to where "
    "he started, cloth or a coat that stops moving, a hand or wrist twisted unnaturally. "
    "What is wrong with this animation, where, and at what second of the video? "
    "If the animation looks fine, return an empty list. Do not invent faults. "
    "Answer only as a JSON list of objects with exactly these keys: "
    '"fault" (short description), "second" (number, seconds from the start of the video), "body_part".'
)


def stop(code, message):
    print("motion_check: " + message, file=sys.stderr)
    sys.exit(code)


def read_key():
    try:
        for line in open(KEYS, encoding="utf-8"):
            line = line.strip()
            if line.startswith("export "):
                line = line[7:]
            if line.startswith("GEMINI_API_KEY="):
                return line.split("=", 1)[1].strip().strip("\"'")
    except OSError:
        pass
    return ""


def ask(path, key):
    with open(path, "rb") as f:
        data = f.read()
    if len(data) > MAX_INLINE:
        stop(2, "%s is %.1f MB, over the inline limit (make the clip smaller)" % (path, len(data) / 1e6))
    mime = {"mov": "video/mov", "avi": "video/avi", "webm": "video/webm"}.get(path.rsplit(".", 1)[-1].lower(), "video/mp4")
    body = {
        "contents": [{"parts": [
            {"inlineData": {"mimeType": mime, "data": base64.b64encode(data).decode()}, "videoMetadata": {"fps": FPS}},
            {"text": QUESTION}]}],
        "generationConfig": {"responseMimeType": "application/json", "temperature": 0.2},
    }
    url = "https://generativelanguage.googleapis.com/v1beta/models/%s:generateContent" % MODEL
    req_data = json.dumps(body).encode()
    wait = 5
    for attempt in range(RETRIES + 1):
        req = urllib.request.Request(url, req_data, {"Content-Type": "application/json", "x-goog-api-key": key})
        try:
            with urllib.request.urlopen(req, timeout=600) as r:
                return json.load(r)
        except urllib.error.HTTPError as e:
            msg = e.read().decode("utf-8", "replace").replace(key, "***")[:600]
            if e.code in (429, 503) and attempt < RETRIES:
                print("motion_check: HTTP %d, waiting %d s (try %d of %d): %s" % (e.code, wait, attempt + 1, RETRIES, " ".join(msg.split())[:200]), file=sys.stderr)
                time.sleep(wait)
                wait = min(wait * 2, 60)
                continue
            stop(3, "HTTP %d: %s" % (e.code, msg))
        except (urllib.error.URLError, TimeoutError) as e:
            stop(3, "network error: %s" % e)


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if len(args) != 1 or not os.path.isfile(args[0]):
        stop(2, "usage: motion_check.sh <clip.mp4> [--raw]   (a video made from our own game)")
    key = read_key()
    if not key:
        stop(2, "no GEMINI_API_KEY in %s" % KEYS)
    resp = ask(args[0], key)
    try:
        text = "".join(p.get("text", "") for p in resp["candidates"][0]["content"]["parts"] if not p.get("thought"))
    except (KeyError, IndexError):
        stop(3, "no answer: %s" % json.dumps(resp).replace(key, "***")[:600])
    if "--raw" in sys.argv:
        print(text)
        return
    try:
        out = json.loads(text)
        if isinstance(out, dict):
            out = next((v for v in out.values() if isinstance(v, list)), [out])
        print(json.dumps(out, indent=2))
    except ValueError:
        print(text)


main()
