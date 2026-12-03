# 06 Cookbook

Common inspection tasks, the functions that solve them, and the official sample to start from. Function names link to nothing here on purpose: search for them in the [reference](../reference/README.md) to get the signature, license and every sample that uses them.

Almost every recipe starts the same way: get the image, convert it to gray if it has three channels, and reduce it to a region of interest if only part of it matters. The [part counter](../examples/part-counter/MAIN.st) shows that skeleton.

## Preparing the image

| Task | Functions | Sample |
| --- | --- | --- |
| Color to gray, Bayer to RGB | `F_VN_ConvertColorSpace` | [BlobDetection_Watchdog](../samples/Functions/ImageAnalysis/ObjectDetection/BlobDetection_Watchdog/MAIN.st) |
| Work on part of the image only | `F_VN_SetRoi`, `F_VN_ResetRoi`, `F_VN_CopyImageRegion` | [CopyImageRegion](../samples/Functions/BasicImageOperations/CopyImageRegion/MAIN.st) |
| Remove noise | `F_VN_GaussianFilter`, `F_VN_MedianFilter`, `F_VN_BilateralFilter` (keeps edges) | [SmoothingFilter](../samples/Functions/ImageFiltering/SmoothingFilter/MAIN.st) |
| Fix uneven contrast | `F_VN_Clahe`, `F_VN_HistogramEqualization`, `F_VN_NormalizeImage` | |
| Close gaps, remove specks | `F_VN_CreateStructuringElement`, `F_VN_MorphologicalOperator`, `F_VN_FillHoles` | [MorphologicalOperators](../samples/Functions/ImageFiltering/MorphologicalOperators/MAIN.st) |
| Combine several images into one | `F_VN_FuseImagesArray` | [FuseImagesArray](../samples/Functions/BasicImageOperations/FuseImagesArray/MAIN.st) |

Set the ROI before processing rather than cropping afterwards. Most functions then only touch the ROI, which is often the biggest single speed gain.

## Separating object from background

| Task | Functions | Sample |
| --- | --- | --- |
| Fixed gray level | `F_VN_Threshold` with `TCVN_TT_BINARY` or `TCVN_TT_BINARY_INV` | [part counter](../examples/part-counter/MAIN.st) |
| Automatic level per image | `F_VN_Threshold` with `TCVN_TT_OTSU_BINARY` | |
| Uneven lighting | `F_VN_AdaptiveThreshold`, `F_VN_SauvolaThreshold` | |
| By color | `F_VN_CheckColorRange` | [CheckColorRange](../samples/Functions/ImageSegmentation/CheckColorRange/MAIN.st) |
| Touching objects | `F_VN_WatershedSegmentationExp`, `F_VN_DistanceTransformation` | [DistanceTransformation](../samples/Functions/ImageAnalysis/DistanceTransformation/MAIN.st) |

## Finding and counting objects

| Task | Functions | Sample |
| --- | --- | --- |
| Outlines of all objects | `F_VN_FindContours`, `F_VN_FindContoursExp` | [FindContoursInsteadBlobDetec](../samples/Functions/ImageAnalysis/ObjectDetection/FindContoursInsteadBlobDetec/MAIN.st) |
| Objects filtered by size, shape, circularity | `F_VN_DetectBlobs` with `TcVnParamsBlobDetection` | [BlobDetection_Watchdog](../samples/Functions/ImageAnalysis/ObjectDetection/BlobDetection_Watchdog/MAIN.st) |
| Holes inside objects | `F_VN_FindContoursExp` with a hierarchy retrieval mode | [FindContoursByHierarchy](../samples/Functions/ImageAnalysis/ObjectDetection/FindContoursByHierarchy/MAIN.st) |
| Labeled regions with area and bounding box | `F_VN_ConnectedComponentsWithStats` | |
| Area, center, orientation of one contour | `F_VN_ContourArea`, `F_VN_ContourCenterOfMass`, other `F_VN_Contour...` functions in contour analysis | [FindContoursApproxMethod](../samples/Functions/ImageAnalysis/ObjectDetection/FindContoursApproxMethod/MAIN.st) |

Blob detection is convenient but does more work than a threshold plus contour search. When you only need area and position, the contour route is usually faster.

## Finding a known pattern or part

| Task | Functions | License | Sample |
| --- | --- | --- | --- |
| Fixed pattern, no rotation | `F_VN_MatchTemplate`, `F_VN_MatchTemplateAndEvaluate` | Matching | [MatchTemplateAndEvaluate](../samples/Functions/ImageAnalysis/ObjectDetection/MatchTemplateAndEvaluate/MAIN.st) |
| Pattern with rotation, fast | `F_VN_FindTemplateWalsh`, `F_VN_MatchTemplateWalsh` | Matching | [FindTemplateWalsh](../samples/Functions/ImageAnalysis/ObjectDetection/FindTemplateWalsh/MAIN.st) |
| Compare shapes by outline | `F_VN_MatchContours`, `F_VN_MatchContours1vsN` | Matching | [MatchContours](../samples/Functions/ContourAnalysis/MatchContours/MAIN.st), [MatchContoursManualShape](../samples/Functions/ContourAnalysis/MatchContoursManualShape/MAIN.st) |
| Textured parts at any angle and scale | `F_VN_KeyPointsAndDescriptorsORB` or `...AKAZE`, `F_VN_MatchDescriptorsBF`, `F_VN_FindReferenceKeyPointsInImage` | Matching | [KeyPointMatching](../samples/Functions/KeypointFeatures/KeyPointMatching/MAIN.st) |
| Arbitrary shape, robust to occlusion | `FB_VN_GeneralizedHoughBallard` | Matching | |

## Measuring

All of these need the Metrology 2D license.

| Task | Functions | Sample |
| --- | --- | --- |
| Position of a straight edge | `F_VN_LocateEdge`, `F_VN_LocateEdges`, `F_VN_LocateAxisAlignedEdges` | [LocateEdge](../samples/Functions/Measurement/LocateEdge/MAIN.st) |
| Hole or round part | `F_VN_LocateCircularArc`, `F_VN_LocateEllipse` | [LocateCircularArc](../samples/Functions/Measurement/LocateCircularArc/MAIN.st), [LocateEllipse](../samples/Functions/Measurement/LocateEllipse/MAIN.st) |
| Distance between two edges | `F_VN_MeasureEdgeDistance`, `F_VN_MeasureMinEdgeDistance` | |
| Angle between two edges | `F_VN_MeasureAngleBetweenEdges` | [MeasureAngleBetweenEdges](../samples/Functions/Measurement/MeasureAngleBetweenEdges/MAIN.st) |

Results are in pixels. To get millimeters, calibrate the camera.

## Real-world coordinates

Calibrate the camera with a pattern (chessboard or circle grid) using the Calibration Assistant on the camera object, or from the PLC. Then convert image points to world points with `F_VN_TransformCoordinatesImageToWorld_Point` or `..._Container`. The [CalibrationAsymCircle](../samples/Assistants/Calibration/CalibrationAsymCircle/MAIN.st) sample does both. Guide [08](08-camera-calibration.md) covers patterns, the assistant, PLC calibration and lens distortion in detail.

## Reading codes and text

| Task | Functions | License | Sample |
| --- | --- | --- | --- |
| Data Matrix | `F_VN_ReadDataMatrixCode`, `F_VN_ReadDataMatrixCodeRoi` | Code Reading | [DMC_Reading](../samples/Functions/CodeReading/DMC_Reading/MAIN.st) |
| QR code | `F_VN_ReadQRCode` | Code Reading | [QR_Reading](../samples/Functions/CodeReading/QR_Reading/MAIN.st) |
| 1D barcodes (EAN, Code 128 ...) | `F_VN_ReadBarcode`, `F_VN_ReadBarcodeRoi` | Code Reading | [HandleCodeReadingResults](../samples/Functions/CodeReading/HandleCodeReadingResults/MAIN.st) |
| Pharmacode | `F_VN_ReadPharmaCode` | Code Reading | [PharmaCodeReading](../samples/Functions/CodeReading/PharmaCodeReading/MAIN.st) |
| DotCode | `F_VN_ReadDotCodeRoi` | Code Reading | [DotCode_Reading](../samples/Functions/CodeReading/DotCode_Reading/MAIN.st) |
| Find codes first, then read | `F_VN_DetectCodesNeuralNetwork`, `F_VN_DetectBarcodesWalsh` | Code Reading | [CodeDetection](../samples/Functions/CodeReading/CodeDetection/MAIN.st) |
| Print quality grade | `F_VN_GradeDataMatrixCode`, `F_VN_GradeQRCode`, `F_VN_GradeBarcode` | Code Quality | [CodeQuality](../samples/Functions/CodeQuality/CodeQuality/MAIN.st) |
| Plain text | `F_VN_OCR`, `F_VN_OCRExp` | OCR | [OCR](../samples/Functions/OCR/OCR/MAIN.st) |

Code reading returns `S_FALSE` when no code was found. That is a valid result, not an error, so test for `hr = S_OK` when you need a code. Reading inside a known ROI (`...Roi` variants) is much faster than searching the whole image.

## Checking color and brightness

| Task | Functions | Sample |
| --- | --- | --- |
| Mean brightness or variation | `F_VN_ImageAverage`, `F_VN_ImageAverageStdDev`, `F_VN_ImageMedian` | [ImageStatistics](../samples/Functions/ImageAnalysis/ImageStatistics/MAIN.st) |
| The same inside a shape | `F_VN_ImageAverageExp` with a mask image | [ImageAverageWithMask](../samples/Functions/ImageAnalysis/ImageAverageWithMask/MAIN.st) |
| Similarity to a reference color | `F_VN_ReferenceColorSimilarity_TcVnVector3_LREAL` and its variants | [ColorSimilarityRefColor](../samples/Functions/ImageColorAndContrastProcessing/ColorSimilarityRefColor/MAIN.st) |
| Learn colors from example images | `F_VN_TrainImageColor` | |
| Correct color cast | `F_VN_WhiteBalance` | |
| False color display of gray images | `F_VN_ApplyColorMap` | [ColorMaps](../samples/Functions/ImageColorAndContrastProcessing/ColorMaps/MAIN.st) |

## Machine learning and neural networks

Classic machine learning (classification, clustering, regression, novelty detection) works on feature values you extract from the image yourself, such as contour area, average brightness or color values. The samples show the full workflow, including collecting training data in the PLC: [ML_Classification](../samples/Functions/MachineLearning/ML_Classification/MAIN.st), [ML_Clustering](../samples/Functions/MachineLearning/ML_Clustering/MAIN.st), [ML_Regression](../samples/Functions/MachineLearning/ML_Regression/MAIN.st), [ML_NoveltyDetection](../samples/Functions/MachineLearning/ML_NoveltyDetection/MAIN.st) and [ML_FeaturePreprocessing](../samples/Functions/MachineLearning/ML_FeaturePreprocessing/MAIN.st). Function list: [machine learning reference](../reference/functions/machine-learning.md).

Neural networks trained elsewhere (for example exported to ONNX) are loaded with `FB_VN_ReadNeuralNetwork` and run with `F_VN_ExecuteNeuralNetwork` and its variants. See the [NeuralNetwork](../samples/Functions/NeuralNetwork/NeuralNetwork/MAIN.st) sample, the [onnx-classifier](../examples/onnx-classifier/MAIN.st) example, and guide [11](11-machine-learning-and-neural-networks.md) for the full path from training to PLC, including export, the compatibility check and preprocessing.

## Showing and saving results

| Task | Functions | Sample |
| --- | --- | --- |
| Draw contours, shapes, text | `F_VN_DrawContours`, `F_VN_DrawRectangle`, `F_VN_DrawCircle`, `F_VN_DrawLine`, `F_VN_PutText`, `F_VN_PutLabel` | most samples |
| Show in ADS Image Watch | `F_VN_TransformIntoDisplayableImage`, `F_VN_CopyIntoDisplayableImage` | [FirstSteps](../samples/FirstSteps/FirstSteps/MAIN.st) |
| Save an image to disk | `FB_VN_WriteImage` | [WriteImageToFile](../samples/FunctionBlocks/FileAccess/WriteImageToFile/MAIN.st) |
| Show in a TwinCAT HMI | Image Watch, Color and Histogram HMI controls | [manual map](../manual-map.md) under TwinCAT HMI packages |

Drawing needs a color image if you want colored overlays. Convert the gray image with `TCVN_CST_GRAY_TO_RGB` first.

## Writing your own functions

Wrapping a sequence of Vision calls in your own function or function block keeps `MAIN` readable. Mind the interface pointer rules for inputs and local variables ([04](04-programming-model.md#interface-pointers)). The [SelfWrittenFunctionBasics](../samples/Functions/SelfWrittenFunctions/SelfWrittenFunctionBasics/MAIN.st) sample shows a correct pattern.

Next: [07 Troubleshooting](07-troubleshooting.md)
