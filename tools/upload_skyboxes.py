"""Uploads assets/skyboxes/*.png once each and writes SkyboxIds.lua. Standard library only."""
import glob, gzip, hashlib, json, os, re, time, urllib.error, urllib.request, uuid

API = "https://apis.roblox.com"
IDS = "assets/skybox_ids.json"
OUT = "EditedScripts/ReplicatedStorage/Map/SkyboxIds.lua"

def http(url, data=None, headers=None, key=True):
    headers = dict(headers or {})
    if key:
        headers["x-api-key"] = os.environ["ROBLOX_API_KEY"]
    for attempt in range(6):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, data, headers), timeout=60) as res:
                body = res.read()
            return gzip.decompress(body) if body[:2] == b"\x1f\x8b" else body
        except urllib.error.HTTPError as e:
            if e.code != 429 and not (e.code >= 500 and data is None):
                raise SystemExit(f"HTTP {e.code} from {url}: {e.read()[:300]!r} (the API key needs asset read and write)")
            time.sleep(15 * (attempt + 1))
    raise SystemExit(f"Gave up on {url}")

def creator():
    """Upload as whoever owns the place (a user or a group)."""
    place = os.environ["PLACE_ID"]
    owner = json.loads(http(f"{API}/assets/v1/assets/{place}"))["creationContext"]["creator"]
    found = {k: str(v) for k, v in owner.items() if k in ("userId", "groupId") and str(v) not in ("", "0")}
    if not found:
        raise SystemExit(f"Could not read the owner of place {place}: {owner}")
    print(f"Uploading as {found}")
    return found


def start_upload(name, png, owner):
    mark = uuid.uuid4().hex
    meta = {"assetType": "Decal", "displayName": f"Slimy sky {name}", "description": "Biome skybox face",
            "creationContext": {"creator": owner}}
    body = (f'--{mark}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{json.dumps(meta)}\r\n'
            f'--{mark}\r\nContent-Disposition: form-data; name="fileContent"; filename="{name}.png"\r\n'
            "Content-Type: image/png\r\n\r\n").encode() + png + f"\r\n--{mark}--\r\n".encode()
    res = json.loads(http(f"{API}/assets/v1/assets", body, {"Content-Type": f"multipart/form-data; boundary={mark}"}))
    return res["path"]

def finish_upload(path):
    for _ in range(60):
        res = json.loads(http(f"{API}/assets/v1/{path}"))
        if res.get("done"):
            if "response" not in res:
                raise SystemExit(f"Upload failed: {res.get('error')}")
            return res["response"]["assetId"]
        time.sleep(3)
    raise SystemExit(f"Upload still pending: {path}. Run again to resume.")

def image_id(decal):
    """A Sky needs the image inside the decal, not the decal's own ID."""
    location = json.loads(http(f"{API}/asset-delivery-api/v1/assetId/{decal}"))["location"]
    model = http(location, key=False)
    found = re.search(rb"(?:rbxassetid://|/asset/?\?id=)(\d+)", model)
    if not found:
        raise SystemExit(f"No image ID inside decal {decal}")
    return found.group(1).decode()

def main():
    saved = json.load(open(IDS)) if os.path.exists(IDS) else {}
    def save():
        with open(IDS, "w") as f:
            json.dump(saved, f, indent=1, sort_keys=True)
    owner, uploaded = None, 0
    for file in sorted(glob.glob("assets/skyboxes/*.png")):
        name = os.path.basename(file)[:-4]
        png = open(file, "rb").read()
        digest = hashlib.sha256(png).hexdigest()
        entry = saved.get(name, {})
        if entry.get("sha256") != digest:
            entry = {"sha256": digest}
        if "image" not in entry:
            if "decal" not in entry:
                if "operation" not in entry:
                    owner = owner or creator()
                    entry["operation"] = start_upload(name, png, owner)
                    saved[name] = entry
                    save()
                    uploaded += 1
                entry["decal"] = finish_upload(entry["operation"])
                saved[name] = entry
                save()
            entry["image"] = image_id(entry["decal"])
            saved[name] = entry
            save()
    biomes = {}
    for name, entry in saved.items():
        biome, face = name.rsplit("_", 1)
        biomes.setdefault(biome, {})[face] = entry["image"]
    lines = [f"\t{b} = {{ " + ", ".join(f'{f} = "{i}"' for f, i in sorted(v.items())) + " }," for b, v in sorted(biomes.items())]
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w") as f:
        f.write("return {\n" + "\n".join(lines) + "\n}\n")
    print(f"Uploaded {uploaded} new image(s); {len(saved)} IDs stored")

if __name__ == "__main__":
    try:
        main()
    except SystemExit as e:
        print("::error::" + str(e).replace("\n", " "))
        raise
