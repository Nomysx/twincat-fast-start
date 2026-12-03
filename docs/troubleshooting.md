# Troubleshooting

Problems most people hit in their first week with TwinCAT, and what usually fixes them.

## Runtime will not start (hypervisor detected)

Activation fails, or TwinCAT drops back to config mode, with a message about a hypervisor or virtualization. The runtime needs direct CPU access and on many builds cannot run while Windows itself runs on top of Hyper-V.

Check and turn off, in this order:

1. **Memory Integrity.** Windows Security > Device security > Core isolation details > Memory integrity: Off.
2. **Windows features.** Open "Turn Windows features on or off" and untick Hyper-V, Virtual Machine Platform and Windows Hypervisor Platform. Note that WSL2 and Docker Desktop depend on these.
3. **Hypervisor launch.** From an administrator prompt:

   ```powershell
   bcdedit /set hypervisorlaunchtype off
   ```

Reboot after each change. To undo the last one later, run `bcdedit /set hypervisorlaunchtype auto`.

If you need Hyper-V for other work, keep it and run the PLC on a separate target instead, either a Beckhoff IPC or a second PC.

## Activation asks for licenses every time

Trial licenses are valid for 7 days. Generate a new one under **SYSTEM > License** and activate again. If the prompt appears right after generating one, make sure you activated the configuration after creating the license, not before.

## "Could not find target" or login fails on the local runtime

- Check that the target dropdown in the toolbar says **<Local>**.
- Check that the TwinCAT tray icon is not red. Switch to config mode and activate again.
- If you have never run `win8settick.bat`, do that and reboot. See [01 Installation and licensing](01-install.md#3-prepare-windows-to-run-the-local-runtime).

## Timer or edge detector never fires

The function block instance is probably called inside an `IF` or a `CASE` branch that is not executed every cycle. Function blocks only update when called. Move the call outside the condition and drive the input instead:

```
// Wrong: the timer stops updating when bEnable is FALSE
IF bEnable THEN
    fbTimer(IN := bSensor, PT := T#1S);
END_IF

// Right: called every cycle
fbTimer(IN := bEnable AND bSensor, PT := T#1S);
```

## Inputs do not change when hardware is connected

The `AT %I*` variable exists but is not linked to a terminal. Build the PLC project, then in the I/O tree under the PLC instance, right click the variable and choose **Change Link**. Activate the configuration afterwards. Links only take effect after activation.

## Exceed counter keeps increasing

The task does not finish within its cycle time. See [04 Tasks, cycle time and the real-time core](04-tasks-and-realtime.md#checking-that-your-code-fits). On a development PC, also check the Windows power plan and whether something heavy is running on the shared core.

## Git shows every file as changed

Usually line endings or the product version written into each file. See [05 TwinCAT and Git](05-version-control.md). Commit the `.gitattributes` from this repository first, then renormalize once:

```powershell
git add --renormalize .
git commit -m "Normalize line endings"
```

## pyads raises ADSError 1808 (symbol not found)

The variable name is wrong or the PLC has not been downloaded since you added it. Names include the program or GVL, for example `MAIN.nCycleCount` or `GVL_IO.bStartButton`. They are not case sensitive.

## pyads raises ADSError 6 or 7 (target port or machine not found)

Wrong AMS Net ID or port, or the route is missing. For the local PLC use `127.0.0.1.1.1` and port 851. For remote PLCs, check the route on both sides as described in [06 ADS communication from Python](06-ads-python.md#connecting-to-a-remote-plc).
