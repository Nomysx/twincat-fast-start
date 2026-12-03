# TwinCAT 3 Vision

TwinCAT Vision (TF7xxx) runs image processing inside the TwinCAT real-time, in the same PLC program and the same cycle as the machine logic. You grab an image, call a chain of `F_VN_` functions on it and use the result in the next line of code, with no separate vision PC or fieldbus handshake in between.

Beckhoff's information on it is spread over three places, and none of them is easy to read front to back. This folder pulls it together.

| Where | What is there | Here |
| --- | --- | --- |
| [Infosys TF7xxx manual](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/index.html) | Setup, concepts, full API reference. About 160 guide pages, many not in the site menu, plus roughly 2000 API pages. | [guides/](guides/), [reference/](reference/README.md), [manual-map.md](manual-map.md) |
| [Beckhoff/TF7xxx_Samples](https://github.com/Beckhoff/TF7xxx_Samples) on GitHub | 47 sample projects as TwinCAT XML, BSD Zero Clause license | [samples/](samples/README.md) as plain Structured Text |
| [beckhoff.com/twincat-vision](https://www.beckhoff.com/twincat-vision) | Product overview and ordering information | Not mirrored |

## What is in this folder

**[guides/](guides/)** Eleven guides written for this repository. The first seven are the basics in the order you need them, the last four go deeper into specific topics:

1. [Overview, products and licenses](guides/01-overview.md)
2. [Installation and system setup](guides/02-installation-and-setup.md)
3. [Your first Vision application](guides/03-first-application.md)
4. [Programming model: HRESULT, interface pointers, containers, watchdogs](guides/04-programming-model.md)
5. [Image acquisition and triggering](guides/05-image-acquisition.md)
6. [Cookbook: which functions and samples for which task](guides/06-cookbook.md)
7. [Troubleshooting](guides/07-troubleshooting.md)
8. [Camera calibration: from pixels to millimeters](guides/08-camera-calibration.md)
9. [Vision Job Pool and job tasks: using more CPU cores](guides/09-job-pool-and-job-tasks.md)
10. [Beckhoff cameras: licenses, configuration, Initialization Commands, diagnostics](guides/10-beckhoff-cameras.md)
11. [Machine learning and neural networks: running ONNX models from the PLC](guides/11-machine-learning-and-neural-networks.md)

**[reference/](reference/README.md)** The complete PLC API, generated from Infosys: about 690 functions in 24 groups, 25 function blocks with their methods, 95 enums, 32 structs and 118 interfaces. Each entry has its signature, the license it needs, a link to the original page and links to the samples that use it. Also available as [api.json](reference/api.json) for scripts and search tools.

**[samples/](samples/README.md)** All official samples converted to `.st` files you can read on GitHub, search with grep and paste into XAE.

**[examples/](examples/)** Example programs written for this repository. [part-counter](examples/part-counter/MAIN.st) is a complete small application used in the guides. [onnx-classifier](examples/onnx-classifier/MAIN.st) loads an ONNX model and classifies every camera image, as described in guide 11. [onnx-pipeline](examples/onnx-pipeline/README.md) is the full version for a machine: camera, your own ONNX model, results to I/O and HMI, with a step by step walkthrough for people new to TwinCAT.

**[manual-map.md](manual-map.md)** Every guide page of the Infosys manual in one tree, including the pages the site menu hides.

## Keeping it up to date

The reference, samples and map are generated. To refresh them after a new TwinCAT Vision release:

```powershell
cd tools\vision
pip install -r requirements.txt
python extract_samples.py
python extract_reference.py
python map_manual.py
```

Run the samples step first, because the reference links each function to the samples that call it.

`tools/vision/onnx_inspect.py` is a separate helper for neural network work. It reads an ONNX file and prints its inputs, outputs and operators together with the matching PLC constants (it needs `pip install onnx`). Page downloads are cached in `tools/vision/.cache` (ignored by Git). Use `--no-cache` on `extract_reference.py` to force a fresh download.

## Copyright

Function names, signatures and the structure of the API belong to Beckhoff Automation. The reference keeps only names, signatures and license names, and links to Infosys for descriptions. The samples are Beckhoff's code under the BSD Zero Clause license (see [samples/LICENSE](samples/LICENSE)). The guides and examples are original to this repository.
