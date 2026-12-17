#!/usr/bin/env python3
"""Check what wallpaper-workshop keeps out, without touching the network.

Three things in that script stand between the Workshop and the desktop, and
each of them fails quietly if it breaks:

- THE FILTER. The search asks Steam for Video items and no Mature or
  Questionable ones, and then checks every result again. Broken, a scene shows
  up and is refused after a download of hundreds of megabytes, or a Mature
  item lands in a carousel somebody else is looking at.
- THE PAGE READER. Results come out of JSON the Workshop page embeds in a
  script tag. Broken, the search returns nothing, which reads as "nothing
  found" rather than as an error.
- THE VIDEO PATH. An item's project.json names the file to play. A name that
  climbs out of the item's folder must not become a link in the collection.

The page is a trimmed copy of the real one's shape, served by replacing the
script's fetch(); every assertion counts what it kept, so an empty result is a
failure and not a pass.

Run it from anywhere:  tests/wallpaper-workshop.py
"""

import importlib.machinery
import importlib.util
import io
import json
import sys
import tempfile
from contextlib import redirect_stdout
from pathlib import Path
from types import SimpleNamespace

REPO = Path(__file__).resolve().parent.parent
SCRIPT = REPO / "bin/.local/bin/wallpaper-workshop"

failures = []


def check(ok, what):
    print(("ok   " if ok else "FAIL ") + what)
    if not ok:
        failures.append(what)


def load():
    loader = importlib.machinery.SourceFileLoader("wallpaper_workshop", str(SCRIPT))
    spec = importlib.util.spec_from_loader(loader.name, loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


def item(fid, *tags, title="t"):
    return {"publishedfileid": fid, "title": title, "preview_url": f"https://x/{fid}",
            "file_size": "1048576", "subscriptions": 5, "star_rating": 4, "total_votes": 10,
            "tags": [{"tag": t, "display_name": t} for t in tags]}


def page(items, total_pages=3):
    queries = [
        {"queryKey": ["workshop_about_numbers", "v4", 431960, 1], "state": {"data": {"total": 9}}},
        {"queryKey": ["workshop_browse", {"appid": 431960}],
         "state": {"data": {"total_pages": total_pages, "total_count": 70, "results": items}}},
    ]
    ssr = {"renderContext": {"queryData": json.dumps({"queries": queries})}}
    return f'<html><script type="application/json" id="valve-ssr-data" nonce="n">{json.dumps(ssr)}</script></html>'


def search(ww, html, **overrides):
    requested = []

    def fake_fetch(url, data=None, timeout=20):
        requested.append(url)
        return html

    ww.fetch = fake_fetch
    ww.api_key = lambda: ""
    args = SimpleNamespace(text="", sort="trend", days=7, tag=[], mature=False, page=1, json=True)
    vars(args).update(overrides)
    out = io.StringIO()
    with redirect_stdout(out):
        ww.cmd_search(args)
    return json.loads(out.getvalue()), requested


def main():
    ww = load()
    with tempfile.TemporaryDirectory() as tmp:
        ww.CONTENT = Path(tmp) / "content"

        items = [
            item("1000001", "Video", "Everyone", title="kept"),
            item("1000002", "Video", "Mature"),
            item("1000003", "Video", "Questionable"),
            item("1000004", "Scene", "Everyone"),
            item("1000005", "Video", "Anime", "Everyone", title="kept too"),
            item("0", "Video", "Everyone"),
        ]
        result, urls = search(ww, page(items))
        ids = [r["id"] for r in result["results"]]
        check(ids == ["1000001", "1000005"], f"only Everyone-rated videos are kept (got {ids})")
        check(result["pages"] == 3 and result["source"] == "web", "the page count is read from the page")
        check("requiredtags%5B%5D=Video" in urls[0], "the Video tag is asked of the server")
        check("excludedtags%5B%5D=Mature" in urls[0], "Mature is excluded on the server too")
        first = result["results"][0]
        check(first["size"] == 1048576 and first["rating"] == 4 and first["preview"],
              "size, rating and preview come through")

        result, urls = search(ww, page(items), mature=True)
        check(len(result["results"]) == 4, "--mature keeps the Mature and Questionable videos, still no scene")
        check("excludedtags" not in urls[0], "--mature asks the server for them as well")

        _, urls = search(ww, page(items), text="rain", tag=["3840 x 2160"])
        check("searchtext=rain" in urls[0] and "browsesort=textsearch" in urls[0],
              "search text sorts by the text")
        check("3840+x+2160" in urls[0], "--tag is passed on")

        # A page without the embedded data is an error, not an empty result.
        try:
            with redirect_stdout(io.StringIO()):
                search(ww, "<html>no data</html>")
            check(False, "a page without its data stops the search")
        except SystemExit as stop:
            check("has changed" in str(stop.code), "a page without its data stops the search")

        # The video path.
        root = Path(tmp) / "item"
        root.mkdir()
        (root / "clip.mp4").write_bytes(b"x")
        (root / "clip.gif").write_bytes(b"x")
        (Path(tmp) / "outside.mp4").write_bytes(b"x")
        video, _ = ww.video_of(root, {"type": "Video", "file": "clip.mp4"})
        check(video == (root / "clip.mp4").resolve(), "a video item gives its file")
        for project, what in [
            ({"type": "scene", "file": "scene.pkg"}, "a scene"),
            ({"type": "video", "file": "../outside.mp4"}, "a file outside the item"),
            ({"type": "video", "file": "/etc/passwd"}, "an absolute path"),
            ({"type": "video", "file": "missing.mp4"}, "a file that is not there"),
            ({"type": "video", "file": "clip.gif"}, "a format wallpaper-switch does not play as video"),
            ({"type": "video"}, "no file at all"),
        ]:
            video, reason = ww.video_of(root, project)
            check(video is None and reason, f"refused: {what}")

        check(ww.slug("Cyberpunk Rain 冷雨夜 [4K]!") == "cyberpunk-rain-4k", "titles become file names")
        check(ww.slug("流萤终末") == "workshop", "a title with no latin letters still gets a name")

    if failures:
        sys.exit(f"wallpaper-workshop: {len(failures)} check(s) failed")
    print("wallpaper-workshop: every check passed")


if __name__ == "__main__":
    main()
