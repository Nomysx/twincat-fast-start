"""Monitor the example PLC program over ADS.

Prints the machine state, motor status and cycle counter until you press
Ctrl+C. Optionally sends a fault reset request first.

Examples:
    python monitor.py
    python monitor.py --reset
    python monitor.py --netid 5.12.34.56.1.1 --ip 192.168.1.50
"""

import argparse
import sys
import time

import pyads

STATE_NAMES = {
    0: "IDLE",
    10: "STARTING",
    20: "RUNNING",
    30: "STOPPING",
    900: "FAULT",
}

FAULT_TEXT = {
    0: "",
    1: "no feedback from contactor",
    2: "feedback without run command",
}

SYMBOLS = {
    "MAIN.eState": pyads.PLCTYPE_INT,
    "MAIN.nCycleCount": pyads.PLCTYPE_UDINT,
    "MAIN.fbMotor.bRunning": pyads.PLCTYPE_BOOL,
    "MAIN.fbMotor.nFaultCode": pyads.PLCTYPE_UDINT,
}


def parse_args():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--netid", default="127.0.0.1.1.1",
                        help="AMS Net ID of the target (default: local runtime)")
    parser.add_argument("--ip", default=None,
                        help="IP address of the target, needed for remote PLCs")
    parser.add_argument("--port", type=int, default=pyads.PORT_TC3PLC1,
                        help="AMS port of the PLC runtime (default: 851)")
    parser.add_argument("--interval", type=float, default=0.5,
                        help="Seconds between reads (default: 0.5)")
    parser.add_argument("--reset", action="store_true",
                        help="Send a fault reset request before monitoring")
    return parser.parse_args()


def main():
    args = parse_args()
    plc = pyads.Connection(args.netid, args.port, args.ip)

    try:
        plc.open()
        state = plc.read_state()
        print(f"Connected to {args.netid}:{args.port}, ADS state {state[0]}")

        if args.reset:
            plc.write_by_name("MAIN.bResetRequest", True, pyads.PLCTYPE_BOOL)
            print("Reset request sent")

        while True:
            values = {name: plc.read_by_name(name, plc_type)
                      for name, plc_type in SYMBOLS.items()}

            state_name = STATE_NAMES.get(values["MAIN.eState"], str(values["MAIN.eState"]))
            fault = values["MAIN.fbMotor.nFaultCode"]
            fault_info = f"  fault {fault} ({FAULT_TEXT.get(fault, 'unknown')})" if fault else ""

            print(f"cycle {values['MAIN.nCycleCount']:>10}  "
                  f"state {state_name:<9}  "
                  f"motor {'ON ' if values['MAIN.fbMotor.bRunning'] else 'OFF'}"
                  f"{fault_info}")
            time.sleep(args.interval)

    except KeyboardInterrupt:
        pass
    except pyads.ADSError as err:
        print(f"ADS error: {err}", file=sys.stderr)
        return 1
    finally:
        plc.close()

    return 0


if __name__ == "__main__":
    sys.exit(main())
