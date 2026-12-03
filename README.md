# TwinCAT Fast Start

A practical starting point for Beckhoff TwinCAT 3. It covers getting the engineering environment running on a Windows PC, building a first PLC project, writing clean Structured Text, keeping projects in Git, and talking to the PLC from Python over ADS.

The goal is to get you from a fresh install to a running, version-controlled PLC program in an afternoon, without having to piece the steps together from forum posts.

## Who this is for

Engineers who know basic PLC concepts (inputs, outputs, scan cycle) and want a working TwinCAT setup quickly. If you come from Siemens TIA Portal or Rockwell Studio 5000, most of the ideas carry over. The main differences are that TwinCAT runs on a standard PC, lives inside Visual Studio, and is written mostly in IEC 61131-3 Structured Text.

## Quick start

1. Install TwinCAT 3 XAE and activate a trial license. See [docs/01-install.md](docs/01-install.md).
2. Create a new TwinCAT XAE project with a standard PLC project inside it. See [docs/02-first-project.md](docs/02-first-project.md).
3. Copy the files from [src/](src/) into the PLC project (enum, GVL, function blocks, MAIN).
4. Build, activate the configuration, log in and start the PLC.
5. Force a few inputs from the online view and watch the state machine move.
6. Optionally run the Python monitor in [tools/ads/](tools/ads/) to read and write variables over ADS.

## Repository layout

| Path | Contents |
| --- | --- |
| `docs/` | Step by step guides, numbered in the order you will need them |
| `src/` | Example PLC code in plain Structured Text (`.st`) so it is readable on GitHub and easy to paste |
| `tools/ads/` | Small Python script that reads and writes PLC variables with `pyads` |
| `vision/` | TwinCAT 3 Vision: guides, full PLC API reference, all official samples as plain Structured Text |
| `tools/vision/` | Scripts that regenerate the Vision reference, samples and manual map from Beckhoff's sources, and an ONNX model inspector |
| `.gitignore` | Ignore rules for TwinCAT build output and user files |
| `.gitattributes` | Line ending rules that match what TwinCAT writes |

## Guides

- [01 Installation and licensing](docs/01-install.md)
- [02 Your first PLC project](docs/02-first-project.md)
- [03 Structured Text conventions](docs/03-structured-text.md)
- [04 Tasks, cycle time and the real-time core](docs/04-tasks-and-realtime.md)
- [05 TwinCAT and Git](docs/05-version-control.md)
- [06 ADS communication from Python](docs/06-ads-python.md)
- [Troubleshooting](docs/troubleshooting.md)

## TwinCAT Vision

The [vision/](vision/README.md) folder collects everything needed to program TwinCAT 3 Vision (TF7xxx) in one readable place:

- [Eleven guides](vision/README.md#what-is-in-this-folder) from installation to troubleshooting, including a [cookbook](vision/guides/06-cookbook.md) that maps inspection tasks to functions and samples
- In-depth guides on [camera calibration](vision/guides/08-camera-calibration.md), the [Vision Job Pool](vision/guides/09-job-pool-and-job-tasks.md), [Beckhoff cameras](vision/guides/10-beckhoff-cameras.md) and [running ONNX neural networks from the PLC](vision/guides/11-machine-learning-and-neural-networks.md)
- A [step by step ONNX inspection example](vision/examples/onnx-pipeline/README.md): camera image, your own neural network in the PLC, result to the machine and an HMI, written for people who have never used TwinCAT
- A [complete PLC API reference](vision/reference/README.md) with signatures, required licenses and links to the samples that use each function, also as JSON
- All [47 official samples](vision/samples/README.md) converted from TwinCAT XML to plain `.st` files
- A [map of the Infosys manual](vision/manual-map.md), including pages the site menu does not show

## The example program

The code in `src/` controls a single motor through a contactor with start and stop buttons, an E-stop permissive and contactor feedback monitoring. It is small on purpose, but it shows the patterns you will reuse on real machines:

- I/O declared once in a global variable list with `AT %I*` and `AT %Q*` so it can be linked in the I/O tree
- A state machine driven by an enum with `CASE`
- Reusable function blocks with clear inputs, outputs and a fault code
- Edge detection and debouncing done with standard `R_TRIG` and `TON` blocks

No hardware is needed to try it. Run it on the local runtime and force the inputs from the online view.

## Requirements

- Windows 10 or 11, 64-bit
- TwinCAT 3.1 build 4024 or 4026 (XAE engineering)
- Python 3.9 or newer if you want to use the ADS tools

## License

MIT. See [LICENSE](LICENSE).
