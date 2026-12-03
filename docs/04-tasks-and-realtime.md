# 04 Tasks, cycle time and the real-time core

TwinCAT runs on Windows, but the PLC does not run as a normal Windows program. The TwinCAT kernel takes CPU time away from Windows at a fixed interval and runs your tasks deterministically. Understanding the few settings that control this saves a lot of confusion later.

## Real-time settings

Open **SYSTEM > Real-Time** in Solution Explorer. Click **Read from Target** to see the cores of the target PC.

**Base time** is the tick of the real-time scheduler, 1 ms by default. Task cycle times are whole multiples of this tick.

**Shared cores** run Windows and TwinCAT together. TwinCAT gets up to the **CPU limit** you set (80% by default) and Windows gets the rest. This is fine for a development PC and for most small machines.

**Isolated cores** are taken away from Windows completely and only run TwinCAT. They give the best jitter and are the normal choice for motion control and fast cycles on a production IPC. Changing the core split requires a reboot of the target.

On a laptop used for development, a single shared core is usually enough. Leave the CPU limit at the default unless Windows becomes sluggish.

## Tasks

A task is a cyclic thread with a cycle time and a priority. The standard PLC project creates `PlcTask` with a 10 ms cycle. Each PLC program you want to run is assigned to a task by adding a call to it under the task in the PLC project.

| Setting | What it does |
| --- | --- |
| Cycle ticks | Cycle time as a multiple of the base time |
| Priority | Lower number means higher priority. A higher priority task interrupts a lower one. |

Start with one task. Add a second, faster task only when something actually needs it, such as a measurement that must be sampled every 1 ms. Data shared between tasks needs care, because one task can interrupt the other in the middle of an update. Keep the interface between tasks small and write each shared variable from only one task.

## Checking that your code fits

While the PLC is running, open the task under **SYSTEM > Tasks** and look at the **Online** tab. It shows execution time and the **Exceed Counter**. If the exceed counter climbs, the task did not finish within its cycle. Either the code is too heavy for the cycle time, or the core is overloaded.

A rough rule: keep the execution time of each task well below half its cycle time. That leaves room for the code to grow during commissioning.

## Common sources of jitter on a development PC

- Power saving and CPU frequency scaling. Use the high performance power plan while testing.
- Running TwinCAT inside a virtual machine. It works for logic testing but timing will not be representative.
- Heavy Windows load on a shared core, such as a large build or a virus scan.

Next: [05 TwinCAT and Git](05-version-control.md)
