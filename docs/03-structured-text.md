# 03 Structured Text conventions

TwinCAT does not force a naming style, but a consistent one makes code much easier to read online, where you often only see a variable name and a value. The conventions below follow Beckhoff's own recommendations closely, so they also match most TwinCAT libraries and examples you will find.

## Object names

| Object | Prefix | Example |
| --- | --- | --- |
| Program | none, or `PRG_` | `MAIN`, `PRG_Conveyor` |
| Function block | `FB_` | `FB_Motor` |
| Function | `F_` | `F_Scale` |
| Interface | `I_` | `I_Drive` |
| Structure | `ST_` | `ST_AlarmInfo` |
| Enumeration | `E_` | `E_MachineState` |
| Global variable list | `GVL_` | `GVL_IO` |
| Parameter list | `Param_` | `Param_Machine` |

## Variable prefixes

Prefix each variable with a short hint of its type. It costs a character or two and saves a lot of guessing during commissioning.

| Type | Prefix | Example |
| --- | --- | --- |
| BOOL | `b` | `bStartButton` |
| Integer types (BYTE, INT, DINT, UDINT ...) | `n` | `nFaultCode` |
| REAL, LREAL | `f` | `fSpeed` |
| STRING | `s` | `sMessage` |
| TIME | `t` | `tTimeout` |
| Enum instance | `e` | `eState` |
| Structure instance | `st` | `stAlarm` |
| Function block instance | `fb` | `fbMotor` |
| Array | `a` | `aTemperatures` |
| Pointer / reference | `p` / `ref` | `pBuffer`, `refAxis` |

## Habits worth adopting early

**Declare I/O in one place.** Put every physical input and output in a GVL using `AT %I*` and `AT %Q*`. Application code reads and writes those variables, never terminal channels directly. When the wiring changes, you relink in the I/O tree and the code stays the same.

**Use `{attribute 'qualified_only'}` on GVLs and enums.** It forces you to write `GVL_IO.bStartButton` and `E_MachineState.RUNNING`, which makes it obvious where a name comes from and avoids clashes.

**Use `{attribute 'strict'}` on enums.** The compiler then rejects assigning plain integers to an enum variable, which catches a whole class of mistakes.

**Call every function block instance once per cycle.** Timers and edge detectors only update when called. Calling a `TON` inside an `IF` that is not always true is one of the most common beginner bugs. Call it unconditionally and drive its `IN` input instead.

**Write state machines with `CASE` and an enum.** Number the enum values in steps of 10 so you can add states later without renumbering. Keep conditions that apply in every state (E-stop, faults) outside the `CASE`, so they cannot be forgotten in a new state.

**Give function blocks a fault output and a code.** A single `bFault` plus `nFaultCode` makes the block easy to integrate into an HMI and an alarm system later.

**Keep scan time in mind.** Code runs top to bottom every cycle. There is no waiting. Anything that takes time is a timer or a state, never a loop.

## Comments

Comment the why, not the what. `// NC contact, TRUE when not pressed` is useful. `// set bMotor to TRUE` is not. A comment on the same line as a declaration shows up as a tooltip in the editor and in the online view, so put the units and the meaning there.

Next: [04 Tasks, cycle time and the real-time core](04-tasks-and-realtime.md)
