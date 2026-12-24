"""Command-line debugger for a C28x core, on TI's debug server.

Started by run_debug.sh:  c2000_console.py <program.out> <target.ccxml> <load|symbols>
Type help for the commands. An empty line repeats the last one.
"""

import cmd
import sys
import time

from scripting import initScripting


class Console(cmd.Cmd):
    prompt = "(c28x) "

    def __init__(self, core):
        super().__init__()
        self.core = core

    def onecmd(self, line):
        try:
            return super().onecmd(line)
        except Exception as problem:
            print("Error:", problem)

    def where(self, depth):
        for number, frame in enumerate(self.core.callstack.fetch(depth)["frames"]):
            source = frame.get("sourceLine")
            place = f"{source['path']}:{source['line']}" if source else ""
            print(f"#{number}  {frame['pc']}  {frame.get('functionName', '?')}  {place}")

    def do_break(self, args):
        """break <function> | <file>:<line>    set a breakpoint, prints its number"""
        source, colon, line = args.rpartition(":")
        number = self.core.breakpoints.add(source, int(line)) if colon else self.core.breakpoints.add(args)
        print("Breakpoint", number)

    def do_delete(self, args):
        """delete [number]    remove a breakpoint, or all of them"""
        self.core.breakpoints.remove(int(args)) if args else self.core.breakpoints.removeAll()

    def do_run(self, _):
        """run    continue until a breakpoint, or Ctrl-C"""
        self.core.target.run(False)
        try:
            while not self.core.target.isHalted():
                time.sleep(0.2)
        except KeyboardInterrupt:
            print()
            self.core.target.halt()
        self.where(1)

    def do_next(self, _):
        """next    step over"""
        self.core.target.stepOver()
        self.where(1)

    def do_step(self, _):
        """step    step into"""
        self.core.target.stepInto()
        self.where(1)

    def do_finish(self, _):
        """finish    step out of the function"""
        self.core.target.stepOut()
        self.where(1)

    def do_print(self, args):
        """print <expression>    value of a variable or C expression"""
        result = self.core._raw.expressions.evaluate(args)
        print(f"({result.get('type', '')}) {result['value']}")
        for member in result.get("members") or []:
            print(f"  {member['name']} = {self.core._raw.expressions.evaluate(member['expression'])['value']}")

    def do_reg(self, args):
        """reg <name>    value of a CPU register, e.g. PC, ACC, XAR4"""
        content = self.core.registers.read(args)
        print(hex(content) if isinstance(content, int) else content)

    def do_where(self, _):
        """where    call stack"""
        self.where(30)

    def do_reset(self, _):
        """reset    reset the CPU"""
        self.core.target.reset()
        self.where(1)

    def do_quit(self, _):
        """quit    leave the target running and exit (also Ctrl-D)"""
        return True

    def do_EOF(self, _):
        """Ctrl-D    same as quit"""
        print()
        return True


def main():
    program, ccxml, mode = sys.argv[1:4]
    server = initScripting(exposeRaw=True)
    try:
        server.configure(ccxml)
        core = server.openSession("C28xx_CPU1")
        core.target.connect()
        if mode == "load":
            core.memory.loadProgram(program)
        else:
            core.symbols.load(program)
            if not core.target.isHalted():
                core.target.halt()
        console = Console(core)
        console.where(1)
        while True:
            try:
                console.cmdloop()
                break
            except KeyboardInterrupt:
                print()
        core.breakpoints.removeAll()
        core.target.run(False)
        core.target.disconnect()
    finally:
        server.shutdown()


if __name__ == "__main__":
    main()
