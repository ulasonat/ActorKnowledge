#!/usr/bin/env python3
"""
build_actor_map_tmdb_full.py

• 1-2 API calls per title, 1 per actor profile
• Retries ALL RequestException (timeouts, TLS, 429) with exponential back-off
• /configuration fetched once and reused
• Auto-checkpoint every 1 000 new profiles
• Keeps every field you requested (popularity, tv “type”, writers, etc.)
"""

from __future__ import annotations
import csv, datetime as dt, json, os, sys, time, random
from collections import defaultdict
from pathlib import Path
from typing import Any, Dict, List, Tuple, Set

import requests
from requests.exceptions import RequestException
from tqdm import tqdm

API = "https://api.themoviedb.org/3"
TODAY = dt.date.today()

# ── auth ────────────────────────────────────────────────────────────────────
KEY  = os.getenv("TMDB_API_KEY")
TOK  = os.getenv("TMDB_ACCESS_TOKEN")
if not (KEY or TOK):
    sys.exit("Set TMDB_API_KEY (v3) or TMDB_ACCESS_TOKEN (v4) first.")
USE_V3 = bool(KEY)
HEAD  = {} if USE_V3 else {"Authorization": f"Bearer {TOK}"}

SESSION = requests.Session()          # keep-alive sockets

# ── resilient GET ───────────────────────────────────────────────────────────
def tmdb_get(path: str, params: Dict[str, Any] | None = None,
             max_retry: int = 8) -> Dict[str, Any]:
    params = params or {}
    if USE_V3:
        params["api_key"] = KEY
    url = f"{API}{path}"
    back = 1
    for _ in range(max_retry):
        try:
            r = SESSION.get(url, headers=HEAD, params=params, timeout=15)
            if r.status_code == 429:
                wait = int(r.headers.get("Retry-After", back))
                time.sleep(wait)
                back = min(back * 2, 32)
                continue
            r.raise_for_status()
            return r.json()
        except RequestException:
            time.sleep(back + random.uniform(0, 0.5))
            back = min(back * 2, 32)
    raise RuntimeError(f"TMDB request failed after {max_retry} retries: {path}")

# ── helpers ────────────────────────────────────────────────────────────────
def imdb_to_tmdb(imdb: str) -> Tuple[str | None, str | None]:
    d = tmdb_get("/find/" + imdb,
                 {"external_source": "imdb_id", "language": "en-US"})
    if d["movie_results"]:
        return str(d["movie_results"][0]["id"]), "movie"
    if d["tv_results"]:
        return str(d["tv_results"][0]["id"]), "tv"
    return None, None

def movie_block(mid: str) -> Tuple[Dict[str, Any], List[Dict[str, Any]]]:
    d = tmdb_get(f"/movie/{mid}", {"append_to_response": "credits"})
    dirs = [c["name"] for c in d["credits"]["crew"] if c["job"] == "Director"]
    wrts = [c["name"] for c in d["credits"]["crew"]
            if c["job"] in {"Writer", "Screenplay", "Author", "Story"}]
    info = dict(
        overview=d["overview"], genres=[g["name"] for g in d["genres"]],
        runtime=d["runtime"], release_date=d["release_date"],
        budget=d["budget"],  revenue=d["revenue"],
        vote_average=d["vote_average"], vote_count=d["vote_count"],
        popularity=d["popularity"],
        poster_path=d["poster_path"], backdrop_path=d["backdrop_path"],
        directors=dirs, writers=wrts,
    )
    return info, d["credits"]["cast"]

def tv_block(tid: str) -> Tuple[Dict[str, Any], List[Dict[str, Any]]]:
    d = tmdb_get(f"/tv/{tid}",
                 {"append_to_response": "aggregate_credits,external_ids"})
    info = dict(
        overview=d["overview"], genres=[g["name"] for g in d["genres"]],
        number_of_seasons=d["number_of_seasons"], episodes_total=d["number_of_episodes"],
        first_air_date=d["first_air_date"], last_air_date=d["last_air_date"],
        vote_average=d["vote_average"], vote_count=d["vote_count"],
        popularity=d["popularity"], type=d["type"],
        created_by=[c["name"] for c in d["created_by"]],
        poster_path=d["poster_path"], backdrop_path=d["backdrop_path"],
        imdb_id=d["external_ids"]["imdb_id"],
    )
    cast = [{
        "id": p["id"], "name": p["name"],
        "character": ", ".join({r["character"] for r in p["roles"]}),
        "episodes": sum(r.get("episode_count", 0) for r in p["roles"])
    } for p in d["aggregate_credits"]["cast"]]
    return info, cast

def person_block(pid: int, img_base: str) -> Dict[str, Any]:
    d = tmdb_get(f"/person/{pid}",
                 {"append_to_response":
                  "external_ids,images,tagged_images,combined_credits"})
    prof, full = "w185", "original"
    bday, dday = d.get("birthday"), d.get("deathday")

    def age(b, dd):
        if not b: return None
        b = dt.date.fromisoformat(b); end = dt.date.fromisoformat(dd) if dd else TODAY
        return end.year - b.year - ((end.month, end.day) < (b.month, b.day))

    return dict(
        tmdb_id=pid, imdb_id=d["external_ids"]["imdb_id"], name=d["name"],
        also_known_as=d["also_known_as"], gender=d["gender"],
        known_for_department=d["known_for_department"], homepage=d["homepage"],
        birthday=bday, deathday=dday, place_of_birth=d["place_of_birth"],
        age=age(bday, dday), biography=d["biography"], popularity=d["popularity"],
        profile_url=img_base + prof + d["profile_path"] if d["profile_path"] else None,
        adult=d["adult"],
        external_ids={k: v for k, v in d["external_ids"].items() if v},
        images=dict(
            profiles=[img_base + prof + i["file_path"] for i in d["images"]["profiles"]],
            tagged=[img_base + full + i["file_path"] for i in d["tagged_images"]["results"]],
        ),
        total_movie_credits=sum(1 for c in d["combined_credits"]["cast"]
                                if c["media_type"] == "movie"),
        total_tv_credits=sum(1 for c in d["combined_credits"]["cast"]
                             if c["media_type"] == "tv"),
    )

# ── main ────────────────────────────────────────────────────────────────────
def run(csv_file: str, json_file: str):
    out = Path(json_file)
    if out.exists():
        actors = json.loads(out.read_text())
        print(f"⏪  Loaded {len(actors)} actors.")
    else:
        actors = defaultdict(lambda: {"profile": None, "movies": [], "tv": []})

    done: Set[str] = {it.get("imdb_id")
                      for a in actors.values()
                      for bucket in ("movies", "tv")
                      for it in a[bucket] if it.get("imdb_id")}

    cfg = tmdb_get("/configuration")
    img_base = cfg["images"]["secure_base_url"]

    new_people: Dict[int, str] = {}
    missing: List[str] = []

    rows = list(csv.DictReader(open(csv_file, encoding="utf-8")))

    # -------- titles pass
    for r in tqdm(rows, desc="Titles", unit="title"):
        imdb = r["Const"]
        if imdb in done: continue
        title, yr = r["Title"], int(r["Year"]) if r["Year"] else None
        mid, kind = imdb_to_tmdb(imdb)
        if not mid:
            print(f"❓  Not found: {title} [{r['Title Type']}]")
            missing.append(f"{title} [{r['Title Type']}]");  continue

        if kind == "movie":
            info, cast = movie_block(mid)
            for c in cast:
                new_people[c["id"]] = c["name"]
                actors.setdefault(c["name"], {"profile": None, "movies": [], "tv": []})
                actors[c["name"]]["movies"].append(
                    {"title": title, "year": yr, "imdb_id": imdb,
                     "tmdb_id": int(mid), "character": c.get("character", ""), **info}
                )
        else:
            info, cast = tv_block(mid)
            for c in cast:
                new_people[c["id"]] = c["name"]
                actors.setdefault(c["name"], {"profile": None, "movies": [], "tv": []})
                actors[c["name"]]["tv"].append(
                    {"title": title, "year": yr, "imdb_id": imdb, "tmdb_id": int(mid),
                     "character": c["character"], "episodes": c["episodes"], **info}
                )
        done.add(imdb)

    # -------- profile pass with checkpoints
    count = 0
    for pid, name in tqdm(new_people.items(), desc="Profiles", unit="actor"):
        if actors[name]["profile"]: continue
        actors[name]["profile"] = person_block(pid, img_base)
        count += 1
        if count % 1000 == 0:
            out.write_text(json.dumps(actors, indent=2, ensure_ascii=False))
            print(f"\n💾  Checkpoint saved ({count} new profiles).")

    out.write_text(json.dumps(actors, indent=2, ensure_ascii=False))
    print(f"\n✅  {len(actors)} actors saved → {out}")

    if missing:
        print("\n⚠️  Not on TMDB:")
        for m in missing: print(" •", m)

# ── entry - point ───────────────────────────────────────────────────────────
if __name__ == "__main__":
    if len(sys.argv) != 3:
        print("Usage: python build_actor_map_tmdb_full_v7.py watched.csv actor_map.json")
        sys.exit(1)
    run(sys.argv[1], sys.argv[2])
