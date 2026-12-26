import json, os, time

from upload_skyboxes import API, creator, http

SAVED = "assets/mesh_ids.json"
SOURCE = "tools/bake_meshes.luau"
OUT = "baked/ReplicatedStorage/Meshes/MeshIds.lua"
LAYOUT = "tools/bake_layout.luau"
WORLD = "baked/world.json"
CHUNKS_PER_TASK = 8
LIMIT = 45 * 60

def run_task(script):
    universe, place, version = (os.environ[k] for k in ("UNIVERSE_ID", "PLACE_ID", "PLACE_VERSION"))
    url = f"{API}/cloud/v2/universes/{universe}/places/{place}/versions/{version}/luau-execution-session-tasks"
    body = json.dumps({"script": script, "timeout": "300s"}).encode()
    path = json.loads(http(url, body, {"Content-Type": "application/json"}))["path"]
    for _ in range(90):
        time.sleep(5)
        task = json.loads(http(f"{API}/cloud/v2/{path}"))
        if task.get("state") == "COMPLETE":
            return task["output"]["results"][0]
        if task.get("state") in ("FAILED", "CANCELLED"):
            raise SystemExit(f"Bake task {task['state']}: {task.get('error')}")
    raise SystemExit("Bake task did not finish")

def write(saved):
    with open(SAVED, "w") as f:
        json.dump(saved, f, indent=1, sort_keys=True)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    lines = [f'\t[{json.dumps(name)}] = {{ "{int(e["id"])}", {int(e["count"])} }},' for name, e in sorted(saved.items())]
    with open(OUT, "w") as f:
        f.write("return {\n" + "".join(line + "\n" for line in lines) + "}\n")

def layout(saved):
    template = open(LAYOUT).read().replace("__SAVED__", json.dumps(saved, separators=(",", ":")))
    chunks, first, total = [], 0, 1
    while first < total:
        script = template.replace("__FIRST__", str(first)).replace("__COUNT__", str(CHUNKS_PER_TASK))
        for attempt in range(4):
            try:
                result = run_task(script)
                break
            except SystemExit as error:
                if attempt == 3:
                    raise
                print(f"Layout failed, retrying: {error}", flush=True)
                time.sleep(30)
        total = int(result["total"])
        chunks += result.get("chunks") or []
        first += CHUNKS_PER_TASK
        print(f"Laid out {len(chunks)} of {total} chunks", flush=True)
    with open(WORLD, "w") as f:
        json.dump({"chunks": chunks}, f, separators=(",", ":"))

def main():
    saved = json.load(open(SAVED)) if os.path.exists(SAVED) else {}
    owner = creator()
    kind, ident = ("Group", owner["groupId"]) if "groupId" in owner else ("User", owner["userId"])
    template = open(SOURCE).read().replace("__CREATOR_ID__", ident).replace("__CREATOR_TYPE__", kind)
    start, stalls = time.time(), 0
    write(saved)
    while time.time() - start < LIMIT:
        try:
            result = run_task(template.replace("__SAVED__", json.dumps(saved, separators=(",", ":"))))
        except SystemExit as error:
            print(f"Bake round failed, retrying: {error}", flush=True)
            stalls += 1
            if stalls >= 4:
                break
            time.sleep(60)
            continue
        added = result.get("meshes") or {}
        saved.update(added)
        if result.get("done"):
            keys = set(result.get("keys") or [])
            saved = {name: entry for name, entry in saved.items() if name in keys}
            write(saved)
            print(f"All {len(saved)} meshes are uploaded")
            layout(saved)
            return
        write(saved)
        print(f"Uploaded {len(added)} this round, {len(saved)} total. {result.get('failure') or ''}", flush=True)
        stalls = 0 if added else stalls + 1
        if stalls >= 4:
            break
        if result.get("failure"):
            time.sleep(60)
    layout(saved)
    print("::warning::Not every mesh is uploaded yet. Run this workflow again to continue; the rest are built in game meanwhile.")

if __name__ == "__main__":
    main()
