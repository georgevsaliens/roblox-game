# /// script
# requires-python = ">=3.11"
# dependencies = []
# ///
"""Play the robot through a build of Ravenhold in the open Studio, and save what it measured.

Not part of the game. Only the agent that is playtesting runs it, in the Studio
window of this game's place, with the build under test synced by Rojo:

    uv run run-bots.py <prefix> [scene] [1 2 3 novice expert] [long long-novice long-expert]

It talks to Studio's own MCP server, so every run starts at the same moment of
its session. Files go to docs/measurements/raw/<prefix>-bot-<run>.json and .txt,
<prefix>-server.json and <prefix>-scene.json. `scene` counts parts and lights
25 s after the client starts, in two sessions of their own. The long runs last
until the siege is lost or won, an hour at most, and are only played when named.
"""

import json
import pathlib
import queue
import subprocess
import sys
import threading
import time

GAME = pathlib.Path(__file__).resolve().parent.parent
RAW = GAME / "docs/measurements/raw"
PLACES = json.loads((GAME / "default.project.json").read_text())["servePlaceIds"]
SERVER = "/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP"
SKILL = {"1": 0.5, "2": 0.5, "3": 0.5, "novice": 0.15, "expert": 0.95}
LONG = {"long": 0.5, "long-novice": 0.15, "long-expert": 0.95}
BOT_SECONDS, LONG_SECONDS = 600, 3600
STARTS_AT = 29.9  # seconds into the session, for every run
SERVER_SAMPLE_AT = 318  # seconds after the bot starts

HEARTBEAT = """
local H = game:GetService("HttpService")
local S = game:GetService("Stats")
local sum, n, from = 0, 0, os.clock()
while os.clock() - from < 5 do sum += S.HeartbeatTimeMs n += 1 task.wait() end
local f = workspace:FindFirstChild("Invaders")
return H:JSONEncode({ heartbeatMs = math.floor(sum / n * 1000 + 0.5) / 1000,
	invaders = f and #f:GetChildren() or 0, memoryMb = math.floor(S:GetTotalMemoryUsageMb()),
	sessionSeconds = math.floor(workspace.DistributedGameTime) })
"""
SCENE = """
local H = game:GetService("HttpService")
local skip = { workspace:FindFirstChild("Invaders") }
for _, p in game.Players:GetPlayers() do if p.Character then table.insert(skip, p.Character) end end
local count = { parts = 0, meshParts = 0, lights = 0, shadowLights = 0, emitters = 0, instances = 0 }
for _, d in workspace:GetDescendants() do
	local out = false
	for _, s in skip do if d:IsDescendantOf(s) then out = true break end end
	if not out then
		count.instances += 1
		if d:IsA("BasePart") then
			count.parts += 1
			if d:IsA("MeshPart") then count.meshParts += 1 end
		elseif d:IsA("Light") then
			count.lights += 1
			if d.Shadows then count.shadowLights += 1 end
		elseif d:IsA("ParticleEmitter") then
			count.emitters += 1
		end
	end
end
return H:JSONEncode(count)
"""


class Studio:
    def __init__(self) -> None:
        self.process = subprocess.Popen(
            [SERVER], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, bufsize=1
        )
        self.lines: queue.Queue[str] = queue.Queue()
        threading.Thread(target=self._read, daemon=True).start()
        self.last = 0
        info = {"name": "ravenhold-bots", "version": "1"}
        self._ask("initialize", {"protocolVersion": "2024-11-05", "capabilities": {}, "clientInfo": info})
        self._send({"jsonrpc": "2.0", "method": "notifications/initialized", "params": {}})
        self.id = self._find()

    def _read(self) -> None:
        for line in self.process.stdout or []:
            self.lines.put(line)

    def _send(self, message: dict) -> None:
        self.process.stdin.write(json.dumps(message) + "\n")  # type: ignore[union-attr]
        self.process.stdin.flush()  # type: ignore[union-attr]

    def _ask(self, method: str, params: dict, timeout: float = 800) -> dict:
        self.last += 1
        self._send({"jsonrpc": "2.0", "id": self.last, "method": method, "params": params})
        end = time.time() + timeout
        while True:
            answer = json.loads(self.lines.get(timeout=max(1, end - time.time())))
            if answer.get("id") == self.last:
                if "error" in answer:
                    raise RuntimeError(answer["error"])
                return answer["result"]

    def _find(self) -> str:
        for _ in range(30):
            text = self.tool("list_roblox_studios")
            start = text.find("{")
            for studio in json.loads(text[start:]).get("studios", []) if start >= 0 else []:
                if studio.get("placeId") in PLACES:
                    return studio["id"]
            time.sleep(1)
        raise RuntimeError("this game's place is not open in Studio")

    def tool(self, name: str, **arguments: object) -> str:
        result = self._ask("tools/call", {"name": name, "arguments": arguments})
        text = "\n".join(part.get("text", "") for part in result.get("content", []))
        if result.get("isError"):
            raise RuntimeError(f"{name}: {text}")
        return text

    def lua(self, code: str, side: str = "Client", timeout: int = 300) -> str:
        return self.tool("execute_luau", code=code, datamodel_type=side, studio_id=self.id, timeout=timeout)

    def play(self) -> None:
        self.tool("start_stop_play", is_start=True, studio_id=self.id)
        for _ in range(180):
            try:
                if "[client] started" in self.console():
                    return
            except RuntimeError as problem:
                print("console:", problem)
            time.sleep(0.5)
        raise RuntimeError("the client never started")

    def stop(self) -> None:
        self.tool("start_stop_play", is_start=False, studio_id=self.id)
        time.sleep(5)

    def console(self) -> str:
        return self.tool("get_console_output", studio_id=self.id)


def jsonOf(text: str) -> dict:
    return json.loads(text[text.index("{") : text.rindex("}") + 1])


def play(studio: Studio, prefix: str, run: str) -> dict:
    skill, seconds = (LONG[run], LONG_SECONDS) if run in LONG else (SKILL[run], BOT_SECONDS)
    print(f"\n=== {prefix} {run}, skill {skill}, {seconds} s", flush=True)
    studio.play()
    studio.lua(
        f'workspace:SetAttribute("BotSeconds", {seconds}) workspace:SetAttribute("BotSkill", {skill}) '
        f'workspace:SetAttribute("BotOneSiege", {str(run in LONG).lower()}) '
        f"while workspace.DistributedGameTime < {STARTS_AT} do task.wait() end"
    )
    studio.lua((GAME / "tools/playtest-bot.luau").read_text())
    began = time.time()
    sample = None
    while True:
        since = time.time() - began
        if since > seconds + 100:
            raise RuntimeError("the bot never finished")
        if sample is None and since >= SERVER_SAMPLE_AT:
            sample = jsonOf(studio.lua(HEARTBEAT, "Server"))
            continue
        wait = 20 if sample else max(1, min(20, int(SERVER_SAMPLE_AT - since)))
        done = studio.lua(
            f"local r = game.Players.LocalPlayer.BotReport for _ = 1, {wait} do "
            'if r:GetAttribute("Done") then break end task.wait(1) end return tostring(r:GetAttribute("Done"))'
        )
        if "true" in done:
            break
    for value, extension in (("BotReport", "json"), ("BotTimeline", "txt")):
        text = studio.lua(f"return game.Players.LocalPlayer.{value}.Value")
        (RAW / f"{prefix}-bot-{run}.{extension}").write_text(text)
    report = json.loads((RAW / f"{prefix}-bot-{run}.json").read_text())
    print(json.dumps({key: value for key, value in report.items() if key != "phases"}), flush=True)
    print("CONSOLE\n" + studio.console(), flush=True)
    studio.stop()
    return sample or {}


def main() -> None:
    prefix, wanted = sys.argv[1], sys.argv[2:]
    runs = [run for run in (wanted or ["scene", *SKILL])]
    studio = Studio()
    if "scene" in runs:
        scenes = []
        for _ in range(2):
            studio.play()
            time.sleep(25)
            scenes.append(jsonOf(studio.lua(SCENE)))
            studio.stop()
        (RAW / f"{prefix}-scene.json").write_text(json.dumps(scenes, indent=1) + "\n")
        print("SCENE", scenes, flush=True)
    path = RAW / f"{prefix}-server.json"
    samples = json.loads(path.read_text()) if path.exists() else {}
    for run in runs:
        if run in SKILL or run in LONG:
            samples[run] = play(studio, prefix, run)
            path.write_text(json.dumps(samples, indent=1) + "\n")
    print("\nALL DONE")


main()
