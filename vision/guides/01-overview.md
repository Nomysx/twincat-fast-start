# 01 Overview, products and licenses

## How TwinCAT Vision is put together

A Vision system has five parts, and it helps to know which one you are dealing with when something does not work.

**The camera driver.** TwinCAT ships its own real-time GigE Vision driver. It talks UDP to the camera over a network port that runs the TwinCAT real-time Ethernet driver, not the Windows network stack. Beckhoff's own cameras use the same path.

**Vision devices in the project.** Under the VISION node in the solution you create an application, and inside it one object per image source: a GigE Vision camera, a Beckhoff camera, or a File Source that feeds images from disk. Each device gets an Image Provider, which is what the PLC connects to.

**The Tc3_Vision PLC library.** Function blocks to control the devices (`FB_VN_SimpleCameraControl` and friends) and several hundred `F_VN_` functions for the actual image processing. Everything runs in the PLC task that calls it.

**The Vision Service.** A Windows service for anything that has to touch the file system at runtime: loading File Source images, saving images, reading and writing models and calibration data. If it is offline, those features stop working while the rest keeps running.

**Debug tools in XAE.** ADS Image Watch shows any `ITcVnDisplayableImage` variable live. The camera object has configuration and calibration assistants. All normal PLC debugging (breakpoints, online values) works as usual.

## Products

Vision is sold as a set of TwinCAT 3 functions. The sample repository lists these:

| Product | Name |
| --- | --- |
| TF700x | TwinCAT 3 GigE Vision Connector |
| TF7020 | TwinCAT 3 Beckhoff Camera Connector |
| TF7100 | TwinCAT 3 Vision Base |
| TF7200 | TwinCAT 3 Vision Matching 2D |
| TF7250 | TwinCAT 3 Vision Code Reading |
| TF7255 | TwinCAT 3 Vision Code Quality |
| TF7260 | TwinCAT 3 Vision OCR |
| TF7300 | TwinCAT 3 Vision Metrology 2D |
| TF7800 | TwinCAT 3 Vision Machine Learning |
| TF7810 | TwinCAT 3 Vision Neural Network |

## Which license each function group needs

Every function page on Infosys names the license it requires. Counted over the whole [reference](../reference/README.md):

| License named on the function page | Function groups |
| --- | --- |
| TC3 Vision Base | Basic and algebraic image operations, containers, color and contrast, filtering, segmentation, most of image analysis and contour analysis, drawing, Fourier analysis, geometric transformations (except calibration based ones), control functions, miscellaneous, polarized images, and all camera and file function blocks |
| TC3 Vision Matching | Keypoint features, template matching, contour matching and the related drawing functions |
| TC3 Vision Metrology 2D | Measurement (edge and arc location, distances, angles) and the calibration based coordinate transformations |
| TC3 Vision Code Reading | Barcode, QR, Data Matrix, DotCode and similar readers |
| TC3 Vision Code Quality | Code grading |
| TC3 Vision OCR | Text recognition |
| TC3 Machine Learning Realtime Inference | Classic machine learning (classification, clustering, regression, novelty detection) and texture analysis |
| TC3 Neural Network Realtime Inference | Running neural network models (part of the neural network group, the rest only needs Base) |

Each entry in the reference shows its license, so you can check a design against your license list before writing code.

For development, a 7 day trial license can be generated for each of these as often as needed, the same way as for any other TwinCAT function (see [02 Installation and system setup](02-installation-and-setup.md#licenses)). Trial licenses do not work on a license dongle.

## Hardware and software requirements

| Item | Requirement |
| --- | --- |
| TwinCAT | 3.1.4024.59 or newer, or 3.1.4026.11 or newer |
| Windows | 10 64-bit, or 11 from build 4026 |
| CPU | At least platform level P50 (for example a 4-core Intel Atom) |
| RAM | 8 GB for development systems, 4 GB minimum for pure runtime systems |
| Network | A TwinCAT real-time Ethernet compatible Gigabit adapter, ideally one port per camera |
| Camera | Must support the GigE Vision standard |
| Disk | SSD recommended if you save or load many images |

The full table, including supported Visual Studio versions, is on the [System requirements](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/4331589643.html) page.

## Versions

All Vision components on a system have to be the same version: the engineering extension, the Vision Service, the TcCOM objects in the project and the PLC library. Mixing versions is not supported and can cause odd failures. The library always defaults to the newest installed version, so when you open an older project after an upgrade, update its TcCOM objects as well. The [Version overview](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/10684347915.html) page lists which Vision version belongs to which TwinCAT build.

The sample repository includes `SetVisionVersion.ps1`, which sets the TcCOM module version in all sample projects at once. It is a useful pattern for your own projects too.

Next: [02 Installation and system setup](02-installation-and-setup.md)
