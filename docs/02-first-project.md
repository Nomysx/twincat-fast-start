# 02 Your first PLC project

This guide builds the example program from `src/` and runs it on the local runtime. No hardware is required.

## Create the solution

1. Open TwinCAT XAE (or Visual Studio with TwinCAT integrated).
2. **File > New > Project**, choose **TwinCAT XAE Project (XML format)** and give it a name.
3. In Solution Explorer, right click **PLC** and choose **Add New Item > Standard PLC Project**. Name it something meaningful, for example `MotorDemo`.

TwinCAT creates a PLC project with a `MAIN` program, a `PlcTask` running every 10 ms, and folders for DUTs (data types), GVLs (global variable lists) and POUs (programs, function blocks and functions).

## Add the example code

The files in `src/` are plain Structured Text. TwinCAT stores each object in its own XML file (`.TcPOU`, `.TcDUT`, `.TcGVL`), so you create the object in XAE and paste the text in. Each POU editor has two panes: the declaration at the top and the implementation at the bottom. The `.st` files mark where one ends and the other begins with this line:

```
// ---- Implementation ----
```

Everything above that line goes into the declaration pane, everything below it into the implementation pane. Do not paste the marker itself.

Create the objects in this order so the build never complains about missing types:

| File | Create it as | Location |
| --- | --- | --- |
| `E_MachineState.st` | Right click DUTs > **Add > DUT**, type **Enumeration** | DUTs |
| `GVL_IO.st` | Right click GVLs > **Add > Global Variable List** | GVLs |
| `FB_Debounce.st` | Right click POUs > **Add > POU**, type **Function Block**, language **ST** | POUs |
| `FB_Motor.st` | Same as above | POUs |
| `MAIN.st` | Replace the contents of the existing `MAIN` | POUs |

For DUTs and GVLs there is only one editor pane, so paste the whole file.

## Build

Choose **Build > Build Solution**. The error list should be empty. Warnings about unused variables are fine at this stage.

## Run on the local runtime

1. Check that the target dropdown in the TwinCAT toolbar says **<Local>**.
2. Click **Activate Configuration** (the icon with the small staircase). Confirm the prompt to restart TwinCAT in run mode.
3. If you get a license prompt, generate a trial license as described in [01 Installation and licensing](01-install.md#4-activate-a-trial-license), then activate again.
4. Click **Login** (or **PLC > Login**) and download the code when asked.
5. Press **F5** or click **Start** to run the PLC.

## Try it out

Open `MAIN` while logged in. You will see live values next to each variable. Because nothing is linked to real I/O yet, drive the inputs by hand:

1. In `GVL_IO`, set the prepared value of `bEStopOk` to TRUE and `bStopButton` to TRUE (it is a normally closed contact, so TRUE means not pressed).
2. Press **F7** to force the prepared values.
3. Prepare `bStartButton` as TRUE, force it, then set it back to FALSE and force again. This simulates pressing the start button.
4. Watch `MAIN.eState` go from `IDLE` to `STARTING` and, after three seconds, to `RUNNING`.
5. The motor block now expects contactor feedback. If you do not force `bMotorRunning` to TRUE within two seconds, it trips with fault code 1 and the state machine moves to `FAULT`. That is the feedback monitoring doing its job.
6. To clear the fault, write `MAIN.bResetRequest` to TRUE with **Ctrl+F7**.

**Alt+F7** removes all forces when you are done.

## Linking to real I/O

When you have hardware attached:

1. Switch TwinCAT to config mode.
2. Right click **I/O > Devices** and choose **Scan**. TwinCAT finds the EtherCAT master and the terminals behind it.
3. Build the PLC project so the `AT %I*` and `AT %Q*` variables show up under the PLC instance in the I/O tree.
4. Right click each variable there and choose **Change Link** to connect it to a terminal channel.
5. Activate the configuration.

Next: [03 Structured Text conventions](03-structured-text.md)
