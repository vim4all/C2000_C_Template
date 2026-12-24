"""Debug adapter: lets VS Code debug a C28x core through TI's debug server.

VS Code speaks the Debug Adapter Protocol (JSON messages on stdin/stdout). This
script translates it to the Python scripting API that ships with Code Composer
Studio. Started by tools/c2000-dap; the settings come from .vscode/launch.json
and are described in .vscode/extensions/c2000-debug/package.json.

A reader thread queues the requests; the main thread serves them one by one and
watches a running target for a breakpoint while the queue is empty.
"""

import json
import os
import queue
import sys
import threading

# stdout belongs to the protocol: send stray prints of the libraries to stderr.
protocol_out = os.fdopen(os.dup(sys.stdout.fileno()), "wb")
os.dup2(sys.stderr.fileno(), sys.stdout.fileno())

from scripting import ScriptingTimeoutError, initScripting  # noqa: E402

THREAD = 1              # a C28x core has one thread of execution
WATCH_PERIOD_S = 0.25   # how often a running target is checked
STEP_LIMIT_MS = 4000    # a longer step continues as a normal run
MAX_ELEMENTS = 200      # array elements shown
CORE_REGISTERS = ("PC RPC SP DP ST0 ST1 ACC P XT XAR0 XAR1 XAR2 XAR3 XAR4 XAR5 XAR6 XAR7 "
                  "R0H R1H R2H R3H R4H R5H R6H R7H STF IER IFR").split()


class Channel:
    """Protocol messages: 'Content-Length: N', blank line, N bytes of JSON."""

    def __init__(self, source, sink):
        self.source, self.sink = source, sink
        self.requests = queue.Queue()
        self.count = 0
        threading.Thread(target=self._reader, daemon=True).start()

    def _reader(self):
        size = 0
        for line in iter(self.source.readline, b""):
            name, _, value = line.partition(b":")
            if name.strip().lower() == b"content-length":
                size = int(value)
            elif not line.strip() and size:
                self.requests.put(json.loads(self.source.read(size)))
                size = 0
        self.requests.put(None)     # VS Code is gone

    def _write(self, **message):
        self.count += 1
        data = json.dumps({"seq": self.count, **message}).encode()
        self.sink.write(b"Content-Length: %d\r\n\r\n%s" % (len(data), data))
        self.sink.flush()

    def reply(self, request, body=None, error=None):
        extra = {"message": error} if error else {}
        self._write(type="response", request_seq=request["seq"], command=request["command"],
                    success=error is None, body=body or {}, **extra)

    def event(self, name, **body):
        self._write(type="event", event=name, body=body)

    def log(self, text):
        self.event("output", category="console", output=text + "\n")


class Debugger:
    """One debug session. on_<request>() returns the body of the response."""

    def __init__(self, channel):
        self.channel = channel
        self.server = self.core = None
        self.config = {}
        self.launched = False
        self.running = False
        self.after = []             # to do once the response is sent
        self.breakpoints = {}       # source file, or None for functions -> ids
        self.stack = []
        self.expandable = []        # reference - 1 -> function that lists the children

    def serve(self):
        while True:
            try:
                request = self.channel.requests.get(timeout=WATCH_PERIOD_S if self.running else None)
            except queue.Empty:
                if self.core.target.isHalted():
                    self.stopped("breakpoint")
                continue
            if request is None:
                return self.close()
            handler = getattr(self, "on_" + request.get("command", ""), None)
            if handler is None:
                self.channel.reply(request, error="not supported")
                continue
            try:
                self.channel.reply(request, handler(request.get("arguments") or {}))
                while self.after:
                    self.after.pop(0)()
            except Exception as problem:
                self.after.clear()
                self.channel.reply(request, error=str(problem))
            if request["command"] == "disconnect":
                return

    # ── start and end ───────────────────────────────────────────────────────

    def on_initialize(self, _):
        return {"supportsConfigurationDoneRequest": True,
                "supportsFunctionBreakpoints": True,
                "supportsEvaluateForHovers": True}

    def on_launch(self, config):
        self.launched = True
        self.open(config)
        if config.get("flash", True):
            self.channel.log("Flashing " + config["program"])
            self.core.memory.loadProgram(config["program"])
        else:
            self.core.symbols.load(config["program"])
            self.core.target.reset()
        self.after.append(lambda: self.channel.event("initialized"))

    def on_attach(self, config):
        self.open(config)
        self.core.symbols.load(config["program"])
        if not self.core.target.isHalted():
            self.core.target.halt()
        self.after.append(lambda: self.channel.event("initialized"))

    def open(self, config):
        self.config = config
        self.channel.log("Starting TI's debug server. The first time ever this takes a few "
                         "minutes: do not stop it.")
        self.server = initScripting(exposeRaw=True, suppressMessages=True)
        self.server.configure(config["ccxml"])
        self.core = self.server.openSession(config.get("core", "C28xx_CPU1"))
        try:
            self.core.target.connect()
        except Exception as problem:
            raise RuntimeError(f"Can't connect: is the board plugged in and powered? {problem}")

    def on_configurationDone(self, _):
        # The breakpoints are set by now.
        self.after.append(self.first_stop)

    def first_stop(self):
        if self.launched and self.config.get("stopAtMain", True):
            entry = self.core.breakpoints.add("main")
            try:
                self.core.target.run()
            finally:
                self.core.breakpoints.remove(entry)
        self.stopped("entry")

    def on_disconnect(self, _):
        self.close()

    def close(self):
        """Leave the target running, without breakpoints."""
        if self.server is None:
            return
        try:
            if self.core and self.core.target.isConnected():
                if not self.core.target.isHalted():
                    self.core.target.halt()
                self.core.breakpoints.removeAll()
                self.core.target.run(False)
                self.core.target.disconnect()
        finally:
            self.server.shutdown()
            self.server = None

    # ── breakpoints ─────────────────────────────────────────────────────────

    def replace_breakpoints(self, key, locations):
        for old in self.breakpoints.pop(key, []):
            self.core.breakpoints.remove(old)
        ids, report = [], []
        for location in locations:
            try:
                ids.append(self.core.breakpoints.add(*location))
                report.append({"verified": True})
            except Exception as problem:
                report.append({"verified": False, "message": str(problem)})
        self.breakpoints[key] = ids
        return {"breakpoints": report}

    def on_setBreakpoints(self, args):
        path = args["source"]["path"]
        return self.replace_breakpoints(path, [(path, b["line"]) for b in args.get("breakpoints", [])])

    def on_setFunctionBreakpoints(self, args):
        return self.replace_breakpoints(None, [(b["name"],) for b in args["breakpoints"]])

    # ── running ─────────────────────────────────────────────────────────────

    def stopped(self, reason):
        self.running = False
        self.stack, self.expandable = [], []
        self.channel.event("stopped", reason=reason, threadId=THREAD, allThreadsStopped=True)

    def on_threads(self, _):
        return {"threads": [{"id": THREAD, "name": self.config.get("core", "C28xx_CPU1")}]}

    def on_continue(self, _):
        self.core.target.run(False)
        self.running = True
        return {"allThreadsContinued": True}

    def on_pause(self, _):
        self.core.target.halt()
        self.after.append(lambda: self.stopped("pause"))

    def on_next(self, _):
        self.after.append(lambda: self.step(self.core.target.stepOver))

    def on_stepIn(self, _):
        self.after.append(lambda: self.step(self.core.target.stepInto))

    def on_stepOut(self, _):
        self.after.append(lambda: self.step(self.core.target.stepOut))

    def step(self, action):
        usual = self.server.getScriptingTimeout()
        self.server.setScriptingTimeout(STEP_LIMIT_MS)
        try:
            action()
        except ScriptingTimeoutError:
            self.running = True     # e.g. over a long delay: serve() sees it halt
            self.channel.log("Still stepping: press Pause to stop here.")
        except Exception as problem:
            self.channel.log(f"Step failed: {problem}")
            self.stopped("step")
        else:
            self.stopped("step")
        finally:
            self.server.setScriptingTimeout(usual)

    # ── looking around ──────────────────────────────────────────────────────

    def on_stackTrace(self, _):
        if not self.stack:
            self.stack = self.core.callstack.fetch(40)["frames"]
        frames = []
        for number, frame in enumerate(self.stack):
            shown = {"id": number, "name": frame.get("functionName", frame["pc"]), "line": 0, "column": 0}
            where = frame.get("sourceLine")
            if where:
                path = os.path.normpath(os.path.join(self.config.get("cwd", ""), where["path"]))
                shown.update(line=where["line"], column=where.get("column", 0),
                             source={"name": os.path.basename(path), "path": path})
            frames.append(shown)
        return {"stackFrames": frames, "totalFrames": len(frames)}

    def on_scopes(self, args):
        number = args["frameId"]
        names = self.stack[number]["locals"]
        return {"scopes": [
            {"name": "Locals", "expensive": False,
             "variablesReference": self.expands(lambda: [self.value(n, n, number) for n in names])},
            {"name": "Registers", "expensive": True,
             "variablesReference": self.expands(self.registers)}]}

    def on_variables(self, args):
        return {"variables": self.expandable[args["variablesReference"] - 1]()}

    def on_evaluate(self, args):
        shown = self.value("", args["expression"], args.get("frameId", 0), strict=True)
        return {"result": shown["value"], "type": shown["type"],
                "variablesReference": shown["variablesReference"]}

    def expands(self, children):
        self.expandable.append(children)
        return len(self.expandable)

    def registers(self):
        found = []
        for name in CORE_REGISTERS:
            try:
                content = self.core.registers.read(name)
            except Exception:
                continue            # not on this core
            text = f"0x{content:X}" if isinstance(content, int) else str(content)
            found.append({"name": name, "value": text, "variablesReference": 0})
        return found

    def value(self, name, expression, frame, strict=False):
        # The documented evaluate() returns only numbers. The internal one also
        # takes a stack frame and describes structs and arrays.
        try:
            result = self.core._raw.expressions.evaluate(expression, frame)
        except Exception as problem:
            if strict:
                raise
            return {"name": name, "value": f"<{problem}>", "type": "", "variablesReference": 0}

        parts = [(m["name"], m["expression"]) for m in result.get("members") or []]
        array = result.get("arrayInfo")
        if array:
            parts = [(f"[{i}]", f"{array['expression']}[{i}]")
                     for i in range(min(array["size"], MAX_ELEMENTS))]
        reference = self.expands(lambda: [self.value(n, e, frame) for n, e in parts]) if parts else 0
        return {"name": name, "value": result["value"], "type": result.get("type", ""),
                "evaluateName": expression, "variablesReference": reference}


if __name__ == "__main__":
    Debugger(Channel(sys.stdin.buffer, protocol_out)).serve()
