# 08 Camera calibration

A camera measures in pixels and sees the world through a lens that bends straight lines. Calibration gives you the numbers needed to undo both: it turns a pixel position into a position in millimeters on your machine, and it removes lens distortion so that measurements near the image border are as good as in the center.

You need it for any result that leaves the image as a real dimension or position: measuring parts in millimeters, sending pick positions to a robot or an axis, or comparing measurements from two cameras.

## What calibration produces

There are two sets of parameters. Keep them apart in your head, because they go stale for different reasons.

**Intrinsic parameters** describe the camera and lens alone.

| Parameter | PLC type | Meaning |
| --- | --- | --- |
| Camera matrix | `TcVnMatrix3x3_LREAL` | Focal lengths `fx`, `fy` and principal point `cx`, `cy`, all in pixels. The principal point is where the optical axis hits the sensor, normally close to the image center. |
| Distortion coefficients | `TcVnArray8_LREAL` | Radial coefficients `k1` to `k6` and tangential coefficients `p1`, `p2`. In the array the order is `[k1, k2, p1, p2, k3, k4, k5, k6]`. |

They change when you touch the optics: another lens, a new focus setting, a different aperture, or a different resolution or binning on the camera.

**Extrinsic parameters** describe where the measuring plane is relative to the camera.

| Parameter | PLC type | Meaning |
| --- | --- | --- |
| Rotation matrix | `TcVnMatrix3x3_LREAL` | Orientation between camera and world coordinate system |
| Translation vector | `TcVnVector3_LREAL` | Offset between the two origins |

They change whenever the camera or the measuring plane moves, even by a little. A bumped camera bracket means new extrinsics, but the intrinsics stay valid.

The **reprojection error** tells you how well the result fits the images: the average distance in pixels between where the pattern points were found and where the calibrated model says they should be.

| Reprojection error | Verdict |
| --- | --- |
| Below 1 | Good |
| 1 to 2 | Usable, worth improving |
| Above 2 | Inaccurate, do not measure with it |
| Negative | No result, see [error codes](#reprojection-error-codes) |

## Licenses

Most calibration functions need **TC3 Vision Metrology 2D**: the full calibration functions, pattern detection, lens distortion compensation and the transformations between image and world coordinates. Two things work with **TC3 Vision Base** alone:

- The simple planar calibration with four markers (`F_VN_CalibrateCameraPlanar` and `F_VN_TransformCoordinatesPlanar_Point` / `_Container`)
- Reading and writing calibration files (`FB_VN_ReadCalibrationResult`, `FB_VN_WriteCalibrationResult`, `FB_VN_ReadCalibrationPattern`)

The full list is in the [Calibration section of the reference](../reference/functions/geometric-and-coordinate-transformations.md#calibration).

## Choosing a method

| Method | Where | When to use it |
| --- | --- | --- |
| Calibration Assistant | XAE, on the camera object | The normal way for area scan cameras. Calibrate once during commissioning, then load the result in the PLC. |
| `F_VN_CalibrateCamera` / `F_VN_CalibrateCameraExp` | PLC | The machine has to recalibrate itself at runtime, for example after a format change or a lens swap by the operator. |
| `F_VN_CalibrateCameraManually` | PLC | You already have matching image and world points from your own detection and only want the math. |
| `F_VN_SolvePnP` | PLC | The intrinsics are known and only the pose changed. Computes rotation and translation from point pairs. |
| `F_VN_CalibrateCameraPlanar` | PLC | Quick 2D mapping of one plane from four circular markers at the corners of a rectangle. No lens correction, Base license only. |
| `F_VN_CalibrateLinescanCamera` | PLC | Line scan cameras. Needs a special line pattern, see [Line scan cameras](#line-scan-cameras). |

## Calibration patterns

The Calibration Assistant supports four pattern types. The PLC functions work with circle patterns: the `ETcVnCalibrationPattern` enum offers symmetric circles, asymmetric circles and asymmetric circles with the first row indented.

| Pattern | How Width and Height are counted | Distance X / Y means | Minimum |
| --- | --- | --- | --- |
| Chessboard | Inner intersections, not squares | Distance between two intersections | 16 fully visible squares forming at least 3 x 3 intersections. Each square at least 15 x 15 pixels in the image. |
| Symmetrical circles | Circles per row, circles per column | Distance between circle centers | 9 points |
| Asymmetrical circles | Circles per row, rows | X: to the nearest center in the next row. Y: between rows. | 9 points. Every second row is shifted by half a column, which packs more rows into the same area. |
| Individual circles | Defined in an XML file | Defined in the file | 9 points. Allows custom layouts and 3D patterns. |

What matters for all of them:

- **Flat and rigid.** Print or etch the pattern onto something that does not bend, ideally glass or a metal plate. A pattern on paper that waves by half a millimeter costs you that half millimeter in every result.
- **A quiet zone around it.** Leave plain background around the pattern so that nothing next to it is mistaken for a pattern point.
- **Even light and good contrast.** No hot spots, no overexposed areas. On a chessboard, overexposure makes the corners of neighboring black squares lose contact, and the intersections can no longer be found.
- **Circle size in the image.** By default a circle must cover between 25 and 15000 pixels. Smaller circles pick up noise from the background. Larger ones can be allowed through the Advanced Calibration Options.
- **Dark on light by default.** The detection expects black features on a white background. For white circles on black, tick **Color inverted** in the assistant.
- **Fully visible.** Every image used for the intrinsic calibration must show the whole pattern, with every point.

Symmetrical patterns have a catch: since they look the same after a 180 degree turn, the assignment of points can flip and the origin can end up in another corner. After calibrating, check that the world axes point where you expect. Asymmetric patterns do not have this problem.

**Individual circle patterns** are described in an XML file stored in `C:\Users\Public\TcVision\CalibrationPattern` on the engineering PC. The file must validate against `TcVnCalibrationPattern.xsd` in `%TwinCAT3DIR%\Components\Vision\TcVision` and must contain at least a `DisplayName`, an `Origin` and the 2D or 3D coordinates of the circle centers. For 2D patterns Z is taken as 0. Valid files show up by their display name in the pattern drop-down of the assistant. `FB_VN_ReadCalibrationPattern` reads such a file into a container in the PLC.

The [Chessboard](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/6206547979.html), [Symmetrical circles](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/6208066059.html), [Asymmetrical circles](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/6208067979.html) and [Individual circles](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/6208069899.html) pages have drawings of each layout.

## Image requirements

- The assistant accepts **Mono8, RGB24 and Bayer8** images. For Bayer images, set the matching **Encoding** in the assistant settings.
- In the PLC, convert Bayer and other encoded images with `F_VN_ConvertColorSpace` before any calibration function. Pattern detection on a raw Bayer image is unreliable, and functions that interpolate pixels will produce wrong results.
- For measurement work a monochrome camera is the better choice. Color sensors lose resolution in the Bayer interpolation.
- The PLC calibration functions expect single channel `USINT` images.

## Using the Calibration Assistant

Open the camera object in XAE and go to the **Calibration** tab. It is available for area scan cameras. The steps below follow the order of the buttons.

### 1. Collect images

Images can come from the camera or from disk.

- **Add current image** takes the image in the preview.
- **Start Adding / Stop Adding** collects images automatically, with an **Interval** between them and a target **Count**. Move the pattern around while it runs.
- **Load Images** and **Save Images** work with files, so a set of good calibration images can be kept with the project and reused.

For the intrinsic calibration, more variety gives better numbers. Cover the whole field of view including the corners, where distortion is strongest, and tilt the pattern a little in different directions in some of the images. Ten to twenty images is a reasonable start. Keep in mind that calibration time grows with the number of images and pattern points.

### 2. Define the pattern

Under **Pattern**, select the type and fill in **Width**, **Height**, **Distance X** and **Distance Y** as described in the [pattern table](#calibration-patterns). The distances are in world units; whatever unit you use here is the unit of all world coordinates later. Most people use millimeters.

For an asymmetric pattern, tick **Start Indent** if the first row is the indented one. Tick **Color inverted** for light features on a dark background.

The **Algorithm** setting selects how circle edges are located: plain pixel contours, subpixel interpolation, or subpixel Erf approximation. The subpixel options can improve accuracy on good images and take longer.

### 3. Set the intrinsic options

These options reduce the number of free parameters. With few or similar images, fixing parameters you know to be (nearly) zero makes the result more stable.

| Option | Assumes |
| --- | --- |
| Fix Center Point | The principal point is exactly in the image center |
| Fix Aspect Ratio | Square pixels, same focal length in x and y |
| p1=0, p2=0 | No tangential distortion (lens mounted square to the sensor) |
| k3=0 | No third order radial distortion |
| k4=0 | No fourth order radial term |
| k5=0, k6=0 | k5 and k6 are zero |

For a standard industrial C-mount lens, fixing p1, p2 and k4 to k6 is a sensible starting point. Leave more free if the reprojection error stays high.

### 4. Calibrate intrinsics

Click **Calibrate Intrinsics**. All images in the collection are used; the live image is not. The result shows the camera matrix, the distortion coefficients and the reprojection error.

The assistant writes result images to `C:\ProgramData\Beckhoff\Vision\_CalibrationAssistantOutput` (**Show Output** opens the folder). They show which points were found in which image and how they were assigned, which is the fastest way to find a bad image. The folder needs write access.

**Undistort Selected** applies the coefficients to the selected image and shows the result in a separate window. Straight edges in the scene should look straight.

### 5. Calibrate extrinsics

Select the one image in which the pattern lies exactly in the plane you will measure in later, for example placed on the conveyor or on the fixture. This image defines the world coordinate system.

- **Extrinsic Origin** sets which point of the pattern becomes the world origin. By default it is the pattern center.
- **World Coordinates** sets the direction of the world axes. By default they match the image axes (X to the right, Y down).

Click **Calibrate Extrinsics** to get the rotation matrix and translation vector.

### 6. Get the results into the PLC

There are two ways:

- **Write Results** stores everything in the Image Provider TcCOM object of the camera. Activate the configuration afterwards, or the PLC will not see the values. The values are then visible under the Image Provider's **Parameter (Init)** tab when **Show Hidden Parameters** is ticked. In the PLC, read them with the `FB_VN_GevCameraControl` methods `GetCameraMatrix`, `GetDistortionCoefficients`, `GetRotationMatrix` and `GetTranslationVector`. `GetCalibPatternRef` returns the pattern reference points, which are written even without a calibration.
- **Save To File** writes a JSON file. Copy it to the target and load it with `FB_VN_ReadCalibrationResult`. This route also works with `FB_VN_SimpleCameraControl` and with File Sources, and it makes it easy to keep one file per camera or per format.

### 7. Save the project

The assistant settings are only stored in the project after **Calibrate Intrinsics** or **Calibrate Extrinsics** has run and the project is saved. Otherwise the defaults come back the next time you open it.

### Reprojection error codes

| Value | Meaning | What to do |
| --- | --- | --- |
| -100 | No image in the collection | Add images below the preview. The live image does not count. |
| -200 | Pattern not found in at least one image | Check the output images, remove or retake the bad ones. Every image must show the complete pattern. |
| -300 | Pattern not found in any image | Usually a wrong pattern definition: Width and Height swapped, wrong type, Color inverted wrong. |
| -400 | Invalid individual pattern file | Validate the XML against the schema. |
| -500 | Other error | Check the Vision log. |

Results can differ slightly in the last decimals between two runs with the same images. That is a property of the algorithm, not a fault.

## Loading the results in the PLC

From the Image Provider, once at startup:

```iecst
VAR
    fbCamera                : FB_VN_GevCameraControl;
    aCameraMatrix           : TcVnMatrix3x3_LREAL;
    aDistortionCoefficients : TcVnArray8_LREAL;
    aRotationMatrix         : TcVnMatrix3x3_LREAL;
    aTranslationVector      : TcVnVector3_LREAL;
    bCalibLoaded            : BOOL;
    hr                      : HRESULT;
END_VAR

IF NOT bCalibLoaded THEN
    hr := fbCamera.GetCameraMatrix(aCameraMatrix);
    IF SUCCEEDED(hr) THEN
        hr := fbCamera.GetDistortionCoefficients(aDistortionCoefficients);
    END_IF
    IF SUCCEEDED(hr) THEN
        hr := fbCamera.GetRotationMatrix(aRotationMatrix);
    END_IF
    IF SUCCEEDED(hr) THEN
        hr := fbCamera.GetTranslationVector(aTranslationVector);
    END_IF
    bCalibLoaded := SUCCEEDED(hr);
END_IF
```

From a JSON file. Like all file function blocks it runs over several cycles. A relative path is resolved against the default calibration directory, `C:\Users\Public\TcVision\CalibrationResults`, unless that was changed in the Service Configuration.

```iecst
VAR
    fbReadCalib : FB_VN_ReadCalibrationResult;
    bLoadCalib  : BOOL := TRUE;
    bCalibOk    : BOOL;
    nCalibError : UDINT;
END_VAR

IF bLoadCalib THEN
    fbReadCalib(
        sFilePath               := 'Camera1.json',
        aCameraMatrix           := aCameraMatrix,
        aDistortionCoefficients := aDistortionCoefficients,
        aRotationMatrix         := aRotationMatrix,
        aTranslationVector      := aTranslationVector,
        bRead                   := TRUE,
        nTimeout                := T#2S);
    IF NOT fbReadCalib.bBusy THEN
        bCalibOk := NOT fbReadCalib.bError;
        nCalibError := fbReadCalib.nErrorId AND 16#FFF;
        fbReadCalib(sFilePath := '', bRead := FALSE);
        bLoadCalib := FALSE;
    END_IF
END_IF
```

`FB_VN_WriteCalibrationResult` writes the same file from the PLC, which is how a calibration done at runtime survives a restart. `FB_VN_GevCameraControl` also has `SetCameraMatrix`, `SetDistortionCoefficients`, `SetRotationMatrix` and `SetTranslationVector`, which put values computed in the PLC into the Image Provider, for example so that `GetCurrentImageUndistorted` uses them.

## Using the results

### Pixel to world

Detect your feature in the image as usual, then convert its position:

```iecst
VAR
    aPointImage : TcVnPoint2_LREAL;
    aPointWorld : TcVnPoint3_LREAL;
END_VAR

hr := F_VN_ContourCenterOfMass(ipContour, aPointImage, hr);
hr := F_VN_TransformCoordinatesImageToWorld_Point(
        aSrcPoint               := aPointImage,
        aDestPoint              := aPointWorld,
        aCameraMatrix           := aCameraMatrix,
        aDistortionCoefficients := aDistortionCoefficients,
        aRotationMatrix         := aRotationMatrix,
        aTranslationVector      := aTranslationVector,
        fZ                      := 0,
        hrPrev                  := hr);
// aPointWorld[0], aPointWorld[1] are X and Y in pattern units (usually mm)
```

`fZ` is the world Z of the points you convert. 0 is the plane the pattern lay in during the extrinsic calibration. If you calibrated on the conveyor and measure the top face of a 20 mm high part, pass its height in world Z, otherwise the perspective error grows toward the image border. Check the sign against your world axis orientation once with a known part.

The `_Container` variant converts a whole container of points in one call, for example a complete contour. `F_VN_ImagePointsWorldDistance` gives the real distance between two image points directly.

### World to pixel

`F_VN_TransformCoordinatesWorldToImage_Point` goes the other way. Use it to draw world features into the image: the world axes, a tolerance zone in millimeters, or where the robot is going to pick. The [CalibrationAsymCircle](../samples/Assistants/Calibration/CalibrationAsymCircle/MAIN.st) sample draws the world axes this way.

### Removing lens distortion

There are two approaches.

**Correct the points, not the image.** Find edges and contours in the original image and convert only the resulting points. `F_VN_TransformCoordinatesImageToWorld_*` already includes the distortion correction, and `F_VN_CompensateLensDistortionForPoints` corrects points in pixel space. This is faster and does not blur the image.

**Correct the image.** When later steps need geometrically true images, for example template matching across the whole field or a straight-line check, undistort the image first:

- `FB_VN_GevCameraControl.GetCurrentImageUndistorted()` delivers undistorted images directly, using the intrinsics stored in the Image Provider. It does not work with encoded pixel formats such as Bayer.
- `F_VN_CompensateLensDistortion` does it on any image. Note that the base variant takes only four coefficients (`TcVnArray4_LREAL`, `[k1, k2, p1, p2]`). Use `F_VN_CompensateLensDistortionExp2` to pass all eight coefficients plus a new camera matrix for scaling and shifting the result. Source and destination image must be different variables.

## Calibrating from the PLC

When the machine must recalibrate itself, the full calibration runs in the PLC:

1. Generate the reference points of the pattern with `F_VN_GenerateCalibrationPatternReferencePoints`, giving pattern type, origin, number of points and distances. Alternatively take them from the Image Provider with `GetCalibPatternRef`, or from a pattern file with `FB_VN_ReadCalibrationPattern`.
2. Grab one or more images of the pattern and convert them to single channel `USINT`.
3. Call `F_VN_CalibrateCamera` for one image, or `F_VN_CalibrateCameraExp` with an array of images. With several images the extrinsics are computed for the first image in the array, so put the image taken in the measuring plane first.
4. Check `fReprojError`, then store the result with `FB_VN_WriteCalibrationResult`.

```iecst
VAR
    ipRefPoints    : ITcVnContainer;
    aCalibImages   : ARRAY[0..9] OF ITcVnImage;
    nCalibImages   : UINT;
    fReprojError   : LREAL;
    stBlobParams   : TcVnParamsBlobDetection;
    stCalibOptions : TcVnCameraCalibrationOptions;
END_VAR

hr := F_VN_GenerateCalibrationPatternReferencePoints(
        ipReferencePoints := ipRefPoints,
        ePattern          := TCVN_CP_CIRCLES_ASYM,
        eOrigin           := TCVN_CPO_CENTER,
        nWidth            := 4,
        nHeight           := 11,
        fDistX            := 20,
        fDistY            := 10,
        hrPrev            := hr);

stCalibOptions.bZeroTangentDist := TRUE;

hr := F_VN_CalibrateCameraExp(
        pSrcImages              := ADR(aCalibImages),
        nSrcArraySize           := nCalibImages,
        ipReferencePoints       := ipRefPoints,
        aCameraMatrix           := aCameraMatrix,
        aDistortionCoefficients := aDistortionCoefficients,
        aRotationMatrix         := aRotationMatrix,
        aTranslationVector      := aTranslationVector,
        fReprojError            := fReprojError,
        stBlobDetectionParams   := stBlobParams,
        stCalibrationOptions    := stCalibOptions,
        hrPrev                  := hr);
```

`stBlobParams` controls how the circles are found (it is the parameter set of `F_VN_DetectBlobs`). Set at least the area filter to the circle size you expect. The pattern numbers above are placeholders; use your own pattern's values.

`TcVnCameraCalibrationOptions` holds the same choices as the intrinsic options in the assistant, plus a few more. All fields are of type `BIT`:

| Field | Effect |
| --- | --- |
| `bUseIntrinsicGuess` | The camera matrix and coefficients you pass in are a valid starting point and get refined, instead of being estimated from scratch |
| `bFixAspectRatio` | The ratio fx / fy stays as in the camera matrix you pass in |
| `bFixPrincipalPoint` | cx, cy stay at the image center, or at your values with `bUseIntrinsicGuess` |
| `bZeroTangentDist` | p1 and p2 are forced to 0 |
| `bFixFocalLength` | fx and fy stay as in the camera matrix you pass in |
| `bFixK1` to `bFixK6` | That radial coefficient is fixed to 0, or to your value with `bUseIntrinsicGuess` |
| `bRationalModel` | Enables k4, k5 and k6. Without it only k1 to k3 are used. |

A calibration can take much longer than one PLC cycle. Run it in its own task with a long cycle time, or in a machine state where an overrun does no harm. The function can use Vision job tasks to run faster, see [09](09-job-pool-and-job-tasks.md).

If you want to detect the points yourself, `F_VN_DetectPatternPoints` (and `F_VN_DetectPatternPoints2`) finds the pattern points and `F_VN_SortDetectedPatternPoints` or `F_VN_SortAxisAlignedPatternPoints` puts them into pattern order. `F_VN_CalibrateCameraManually` then calibrates from those image points and the reference points, and `F_VN_SolvePnP` computes only the pose when the intrinsics are already known.

### Camera matrix rules

If you build or edit a camera matrix yourself, it must satisfy what the functions check:

- `fx` and `fy` greater than 0
- `cx` between 0 and image width minus 1, `cy` between 0 and image height
- All other entries 0, except the bottom right entry, which is 1

## Planar calibration with four markers

`F_VN_CalibrateCameraPlanar` is the quick option for a single plane when you do not need lens correction: put four round markers on the corners of a rectangle with known size, give their world positions in `aMarkerPositions`, and pass a binary image (background 0, markers non-zero). The result is a 3x3 matrix that `F_VN_TransformCoordinatesPlanar_Point` and `_Container` use to map image points into that plane.

It needs only the Base license. The limits are that lens distortion is not corrected, so accuracy drops toward the image border with wide angle lenses, and the mapping is only valid in the marker plane.

## Line scan cameras

`F_VN_CalibrateLinescanCamera` uses a pattern of alternating vertical and diagonal lines, where all diagonals have the same slope. Pass the X positions of the line origins and the slope in radians (between 0 and PI/2, measured from the vertical).

The result is only valid for the X direction of the line image. For an exact X conversion to world coordinates, use a Y value of half the sensor width, which equals `cy` in the camera matrix; other Y values give approximations. Setting `bFixAspectRatio`, `bFixPrincipalPoint` and `bZeroTangentDist` is recommended for this function.

## Checklist

- Mono camera or Bayer converted before calibration
- Focus, aperture and lens fixed and locked before calibrating
- Pattern flat, fully visible, evenly lit, with a quiet zone
- Images cover the whole field of view including the corners
- Reprojection error below 1
- Extrinsic image taken with the pattern in the real measuring plane
- World axes checked with a known part, especially for symmetric patterns
- Results written to the Image Provider and the configuration activated, or saved to file and loaded in the PLC
- Project saved after calibrating
- Recalibrate extrinsics after any mechanical change, intrinsics after any optical change

## Related pages

| Source | Content |
| --- | --- |
| [CalibrationAsymCircle](../samples/Assistants/Calibration/CalibrationAsymCircle/MAIN.st) | Loads results from the Image Provider, draws world axes, converts blob centers to world coordinates |
| [Calibration reference](../reference/functions/geometric-and-coordinate-transformations.md#calibration) | All calibration functions with signatures and licenses |
| [File access reference](../reference/function-blocks/file-access.md) | `FB_VN_ReadCalibrationResult`, `FB_VN_WriteCalibrationResult`, `FB_VN_ReadCalibrationPattern` |
| [Camera Calibration](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/4334355595.html) | The Calibration tab, field by field |
| [Calibration Assistant sample](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/5277948555.html) | Step by step walk through with screenshots |

Next: [09 Vision Job Pool and job tasks](09-job-pool-and-job-tasks.md)
