# 06 ADS communication from Python

ADS (Automation Device Specification) is the protocol TwinCAT uses internally and the easiest way to get data in and out of the PLC from other software. Every TwinCAT runtime is an ADS server, and you can read and write PLC variables by their symbol name, such as `MAIN.nCycleCount`.

This guide uses [pyads](https://github.com/stlehmann/pyads), an open source Python wrapper around the ADS library.

## Addressing

An ADS connection needs two things:

**AMS Net ID.** Looks like an IP address with two extra numbers, for example `5.12.34.56.1.1`. Every TwinCAT system has one. You can see it in the **Choose Target System** dialog in XAE. For the local runtime on the same PC, `127.0.0.1.1.1` works.

**AMS port.** Identifies the service inside that system. The first PLC runtime listens on port 851, the second on 852, and so on.

## Install

```powershell
cd tools\ads
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

On Windows with TwinCAT installed, pyads uses the ADS DLL that comes with TwinCAT, so there is nothing else to set up for a local connection.

## Run the monitor

With the example program from `src/` running on the local runtime:

```powershell
python monitor.py
```

The script prints the machine state, the motor status and the cycle counter twice a second. Stop it with Ctrl+C.

To send a fault reset request, which writes `MAIN.bResetRequest`:

```powershell
python monitor.py --reset
```

To connect to a remote PLC, pass its Net ID and IP address:

```powershell
python monitor.py --netid 5.12.34.56.1.1 --ip 192.168.1.50
```

## Connecting to a remote PLC

ADS connections need a route on both ends. Each side must know the other's Net ID and IP address.

From a Windows PC with TwinCAT installed, the simplest way is in XAE: **SYSTEM > Routes > Add Route**, search for the target, and add the route. This creates the entry on both sides at once.

From a PC without TwinCAT, such as a Linux machine, pyads uses its own built in router. You need to add a static route on the PLC that points to your PC's Net ID and IP address. pyads has a helper for this (`pyads.add_route_to_plc`), or you can add it in the PLC's route table using XAE from another machine. Then call `pyads.set_local_address()` in your script with the Net ID you chose for your PC.

Port 48898 (TCP) must be open between the two machines.

## Reading and writing variables

The core calls are short:

```python
import pyads

plc = pyads.Connection("127.0.0.1.1.1", pyads.PORT_TC3PLC1)
with plc:
    count = plc.read_by_name("MAIN.nCycleCount", pyads.PLCTYPE_UDINT)
    plc.write_by_name("MAIN.bResetRequest", True, pyads.PLCTYPE_BOOL)
```

The type you pass has to match the PLC declaration. An enum is read as its base type, which is `INT` for `E_MachineState`.

Reading many variables one call at a time is slow because each call is a round trip. For more than a handful of values, use `read_list_by_name`, or set up device notifications so the PLC pushes values to you when they change.

## Things to keep in mind

Writing to a PLC from outside bypasses the logic in your program. Only write to variables that are designed to be written, such as command bits and setpoints, and validate them in the PLC before using them. Never write directly to outputs from an external application.
