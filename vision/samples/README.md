# TwinCAT Vision samples as plain Structured Text

Converted by `tools/vision/extract_samples.py` from [Beckhoff/TF7xxx_Samples](https://github.com/Beckhoff/TF7xxx_Samples) at commit `be2d043285`. The original projects are published by Beckhoff Automation under the BSD Zero Clause license, see [LICENSE](LICENSE).

Each folder holds the PLC objects of one sample. In POUs, everything above the `// ---- Implementation ----` line belongs in the declaration pane and everything below it in the implementation pane. Methods, properties and actions follow, each with its own header.

To run a sample you still need the original project from GitHub and the sample images (see the repository README). These files are for reading, searching and copying code.

The standard Beckhoff disclaimer at the top of each MAIN has been removed for readability. The code is provided as is, without warranty, as stated in the license.

## Assistants / Calibration

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| CalibrationAsymCircle | Camera Calibration & Coordinate Transformation | [MAIN](Assistants/Calibration/CalibrationAsymCircle/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Assistants/Calibration/TF7xxx_CalibrationAsymCircle/Sample_CalibrationAsymCircle/PLC_CalibrationAsymCircle) |

## FirstSteps

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| FirstSteps | First Steps | [MAIN](FirstSteps/FirstSteps/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/FirstSteps/TF7xxx_FirstSteps/Sample_FirstSteps/PLC_FirstSteps) |

## FunctionBlocks / CameraRegisterAccess

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| ReadWriteRegister | Read/Write Camera Register | [MAIN](FunctionBlocks/CameraRegisterAccess/ReadWriteRegister/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/FunctionBlocks/CameraRegisterAccess/TF7xxx_ReadWriteRegister/Sample_ReadWriteRegister/PLC_ReadWriteRegister) |

## FunctionBlocks / FileAccess

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| RepeatedImageLoading | Repeated Image Loading | [MAIN](FunctionBlocks/FileAccess/RepeatedImageLoading/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/FunctionBlocks/FileAccess/TF7xxx_RepeatedImageLoading/Sample_RepeatedImageLoading/PLC_RepeatedImageLoading) |
| WriteImageToFile | Write Image to File | [MAIN](FunctionBlocks/FileAccess/WriteImageToFile/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/FunctionBlocks/FileAccess/TF7xxx_WriteImageToFile/Sample_WriteImageToFile/PLC_WriteImageToFile) |

## FunctionBlocks / ImageAcquisition

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| TriggerByName | Trigger Image By Name | [MAIN](FunctionBlocks/ImageAcquisition/TriggerByName/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/FunctionBlocks/ImageAcquisition/TF7xxx_TriggerByName/Sample_TriggerByName/PLC_TriggerByName) |

## Functions / BasicContainerOperations

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| CopyElementsConditional | Copy elements conditionally | [MAIN](Functions/BasicContainerOperations/CopyElementsConditional/MAIN.st), [FB_ConditionMoreThanFive](Functions/BasicContainerOperations/CopyElementsConditional/FB_ConditionMoreThanFive.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/BasicContainerOperations/TF7xxx_CopyElementsConditional/Sample_CopyElementsConditional/PLC_CopyElementsConditional) |

## Functions / BasicImageOperations

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| CopyImageRegion | Copy Image Region | [MAIN](Functions/BasicImageOperations/CopyImageRegion/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/BasicImageOperations/TF7xxx_CopyImageRegion/Sample_CopyImageRegion/PLC_CopyImageRegion) |
| FuseImagesArray | Fuse Images Array | [MAIN](Functions/BasicImageOperations/FuseImagesArray/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/BasicImageOperations/TF7xxx_FuseImagesArray/Sample_FuseImagesArray/PLC_FuseImagesArray) |

## Functions / CodeQuality

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| CodeQuality | Code Quality | [MAIN](Functions/CodeQuality/CodeQuality/MAIN.st), [F_CountBadModules](Functions/CodeQuality/CodeQuality/F_CountBadModules.st), [F_CreateGradeDisplayImage](Functions/CodeQuality/CodeQuality/F_CreateGradeDisplayImage.st), [F_GetGradeColor](Functions/CodeQuality/CodeQuality/F_GetGradeColor.st), [F_VisualizeDetailedGradingResults](Functions/CodeQuality/CodeQuality/F_VisualizeDetailedGradingResults.st), [F_VisualizeGradingResult](Functions/CodeQuality/CodeQuality/F_VisualizeGradingResult.st), [F_VisualizeMarginGrades](Functions/CodeQuality/CodeQuality/F_VisualizeMarginGrades.st), [F_VisualizeScanLineIntensityProfile](Functions/CodeQuality/CodeQuality/F_VisualizeScanLineIntensityProfile.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/CodeQuality/TF7xxx_CodeQuality/Sample_CodeQuality/PLC_CodeQuality) |

## Functions / CodeReading

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| CodeDetection | Neural Network Code Detection | [MAIN](Functions/CodeReading/CodeDetection/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/CodeReading/TF7xxx_CodeDetection/Sample_CodeDetection/PLC_CodeDetection) |
| DMC_Reading | DMC Reading | [MAIN](Functions/CodeReading/DMC_Reading/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/CodeReading/TF7xxx_DMC_Reading/Sample_DMC_Reading/PLC_DMC_Reading) |
| DotCode_Reading | Dot Code Reading | [MAIN](Functions/CodeReading/DotCode_Reading/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/CodeReading/TF7xxx_DotCode_Reading/Sample_DotCode_Reading/PLC_DotCode_Reading) |
| EAN13_Reading | EAN13 Reading | [MAIN](Functions/CodeReading/EAN13_Reading/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/CodeReading/TF7xxx_EAN13_Reading/Sample_EAN13_Reading/PLC_EAN13_Reading) |
| HandleCodeReadingResults | Handle Code Reading Results | [MAIN](Functions/CodeReading/HandleCodeReadingResults/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/CodeReading/TF7xxx_HandleCodeReadingResults/Sample_HandleCodeReadingResults/PLC_HandleCodeReadingResults) |
| PharmaCodeReading | Pharma Code Reading | [MAIN](Functions/CodeReading/PharmaCodeReading/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/CodeReading/TF7xxx_PharmaCodeReading/Sample_PharmaCodeReading/PLC_PharmaCodeReading) |
| QR_Reading | QR Reading | [MAIN](Functions/CodeReading/QR_Reading/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/CodeReading/TF7xxx_QR_Reading/Sample_QR_Reading/PLC_QR_Reading) |

## Functions / ContourAnalysis

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| MatchContours | Match Contours (Reference Contours) | [MAIN](Functions/ContourAnalysis/MatchContours/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/ContourAnalysis/TF7xxx_MatchContours/Sample_MatchContours/PLC_MatchContours) |
| MatchContoursManualShape | Match Contours (Manual Shape) | [MAIN](Functions/ContourAnalysis/MatchContoursManualShape/MAIN.st), [CustomTcVnArray4_Point2_DINT](Functions/ContourAnalysis/MatchContoursManualShape/CustomTcVnArray4_Point2_DINT.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/ContourAnalysis/TF7xxx__MatchContoursManualShape/Sample__MatchContoursManualShape/PLC_MatchContoursManualShape) |

## Functions / ImageAnalysis

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| DistanceTransformation | Finding center point via distance transformation | [MAIN](Functions/ImageAnalysis/DistanceTransformation/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/ImageAnalysis/TF7xxx_DistanceTransformation/Sample_DistanceTransformation/PLC_DistanceTransformation) |
| ImageAverageWithMask | Image Statistics in Shape | [MAIN](Functions/ImageAnalysis/ImageAverageWithMask/MAIN.st), [F_VNx_EnsureGray](Functions/ImageAnalysis/ImageAverageWithMask/F_VNx_EnsureGray.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/ImageAnalysis/TF7xxx_ImageAverageWithMask/Sample_ImageAverageWithMask/PLC_ImageAverageWithMask) |
| ImageStatistics | Image Statistics | [MAIN](Functions/ImageAnalysis/ImageStatistics/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/ImageAnalysis/TF7xxx_ImageStatistics/Sample_ImageStatistics/PLC_ImageStatistics) |

## Functions / ImageAnalysis / ObjectDetection

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| BlobDetection_Watchdog | Blob Detection Watchdog | [MAIN](Functions/ImageAnalysis/ObjectDetection/BlobDetection_Watchdog/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/ImageAnalysis/ObjectDetection/TF7xxx_BlobDetection_Watchdog/Sample_BlobDetection_Watchdog/PLC_BlobDetection_Watchdog) |
| FindContoursApproxMethod | Find Contours Approx Method | [MAIN](Functions/ImageAnalysis/ObjectDetection/FindContoursApproxMethod/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/ImageAnalysis/ObjectDetection/TF7xxx_FindContoursApproxMethod/Sample_FindContoursApproxMethod/PLC_FindContoursApproxMethod) |
| FindContoursByHierarchy | Find Contours By Hierarchy | [MAIN](Functions/ImageAnalysis/ObjectDetection/FindContoursByHierarchy/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/ImageAnalysis/ObjectDetection/TF7xxx_FindContoursByHierarchy/Sample_FindContoursByHierarchy/PLC_FindContoursByHierarchy) |
| FindContoursInsteadBlobDetec | Find Contours Instead Blob Detec | [MAIN](Functions/ImageAnalysis/ObjectDetection/FindContoursInsteadBlobDetec/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/ImageAnalysis/ObjectDetection/TF7xxx_FindContoursInsteadBlobDetec/Sample_FindContoursInsteadBlobDetec/PLC_FindContoursInsteadBlobDetec) |
| FindTemplateWalsh | Walsh Match Template | [MAIN](Functions/ImageAnalysis/ObjectDetection/FindTemplateWalsh/MAIN.st), [F_DrawMatchResult](Functions/ImageAnalysis/ObjectDetection/FindTemplateWalsh/F_DrawMatchResult.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/ImageAnalysis/ObjectDetection/TF7xxx_FindTemplateWalsh/Sample_FindTemplateWalsh/PLC_FindTemplateWalsh) |
| MatchTemplateAndEvaluate | Match Template (incl. evaluation) | [MAIN](Functions/ImageAnalysis/ObjectDetection/MatchTemplateAndEvaluate/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/ImageAnalysis/ObjectDetection/TF7xxx_MatchTemplateAndEvaluate/Sample_MatchTemplateAndEvaluate/PLC_MatchTemplateAndEvaluate) |

## Functions / ImageColorAndContrastProcessing

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| ColorMaps | Use color maps | [MAIN](Functions/ImageColorAndContrastProcessing/ColorMaps/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/ImageColorAndContrastProcessing/TF7xxx_ColorMaps/Sample_ColorMaps/PLC_ColorMaps) |
| ColorSimilarityRefColor | Color Similarity Ref Color | [MAIN](Functions/ImageColorAndContrastProcessing/ColorSimilarityRefColor/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/ImageColorAndContrastProcessing/TF7xxx_ColorSimilarityRefColor/Sample_ColorSimilarityRefColor/PLC_ColorSimilarity_RefColor) |

## Functions / ImageFiltering

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| EdgeDetectionFilter | Edge Detection Filter | [MAIN](Functions/ImageFiltering/EdgeDetectionFilter/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/ImageFiltering/TF7xxx_EdgeDetectionFilter/Sample_EdgeDetectionFilter/PLC_EdgeDetectionFilter) |
| MorphologicalOperators | Morphological Operators | [MAIN](Functions/ImageFiltering/MorphologicalOperators/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/ImageFiltering/TF7xxx_MorphologicalOperators/Sample_MorphologicalOperators/PLC_MorphologicalOperators) |
| SmoothingFilter | Smoothing Filter | [MAIN](Functions/ImageFiltering/SmoothingFilter/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/ImageFiltering/TF7xxx_SmoothingFilter/Sample_SmoothingFilter/PLC_SmoothingFilter) |

## Functions / ImageSegmentation

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| CheckColorRange | Check Color Range | [MAIN](Functions/ImageSegmentation/CheckColorRange/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/ImageSegmentation/TF7xxx_CheckColorRange/Sample_CheckColorRange/PLC_CheckColorRange) |

## Functions / KeypointFeatures

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| KeyPointMatching | KeyPoint Matching | [MAIN](Functions/KeypointFeatures/KeyPointMatching/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/KeypointFeatures/TF7xxx_KeyPointMatching/Sample_KeyPointMatching/PLC_KeyPointMatching) |

## Functions / MachineLearning

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| ML_Classification | Machine Learning Classification | [MAIN](Functions/MachineLearning/ML_Classification/MAIN.st), [ESvmClassifierType](Functions/MachineLearning/ML_Classification/ESvmClassifierType.st), [E_ClassifierType](Functions/MachineLearning/ML_Classification/E_ClassifierType.st), [FB_TrainingDataHandler](Functions/MachineLearning/ML_Classification/FB_TrainingDataHandler.st), [F_ExtractFeatures](Functions/MachineLearning/ML_Classification/F_ExtractFeatures.st), [ST_ClassifierParams](Functions/MachineLearning/ML_Classification/ST_ClassifierParams.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/MachineLearning/TF7xxx_ML_Classification/Sample_Classification/PLC_Classification) |
| ML_Clustering | Machine Learning Clustering | [MAIN](Functions/MachineLearning/ML_Clustering/MAIN.st), [E_ClusteringType](Functions/MachineLearning/ML_Clustering/E_ClusteringType.st), [FB_TrainingDataHandler](Functions/MachineLearning/ML_Clustering/FB_TrainingDataHandler.st), [F_ExtractFeatures](Functions/MachineLearning/ML_Clustering/F_ExtractFeatures.st), [ST_ClusteringParams](Functions/MachineLearning/ML_Clustering/ST_ClusteringParams.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/MachineLearning/TF7xxx_ML_Clustering/Sample_Clustering/PLC_Clustering) |
| ML_FeaturePreprocessing | Machine Learning Feature Preprocessing | [MAIN](Functions/MachineLearning/ML_FeaturePreprocessing/MAIN.st), [E_FeatureScalingType](Functions/MachineLearning/ML_FeaturePreprocessing/E_FeatureScalingType.st), [E_TransformationType](Functions/MachineLearning/ML_FeaturePreprocessing/E_TransformationType.st), [FB_TrainingDataHandler](Functions/MachineLearning/ML_FeaturePreprocessing/FB_TrainingDataHandler.st), [F_ExtractFeatures](Functions/MachineLearning/ML_FeaturePreprocessing/F_ExtractFeatures.st), [F_GetNumberOfFeatures](Functions/MachineLearning/ML_FeaturePreprocessing/F_GetNumberOfFeatures.st), [F_VisualizeFeatures](Functions/MachineLearning/ML_FeaturePreprocessing/F_VisualizeFeatures.st), [ST_ExtractionParams](Functions/MachineLearning/ML_FeaturePreprocessing/ST_ExtractionParams.st), [ST_ScalingParams](Functions/MachineLearning/ML_FeaturePreprocessing/ST_ScalingParams.st), [ST_TransformationParams](Functions/MachineLearning/ML_FeaturePreprocessing/ST_TransformationParams.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/MachineLearning/TF7xxx_ML_FeaturePreprocessing/Sample_FeaturePreprocessing/PLC_FeaturePreprocessing) |
| ML_NoveltyDetection | Machine Learning Novelty (Anomaly) Detection | [MAIN](Functions/MachineLearning/ML_NoveltyDetection/MAIN.st), [E_NoveltyDetectorType](Functions/MachineLearning/ML_NoveltyDetection/E_NoveltyDetectorType.st), [FB_TrainingDataHandler](Functions/MachineLearning/ML_NoveltyDetection/FB_TrainingDataHandler.st), [F_ExtractFeatures](Functions/MachineLearning/ML_NoveltyDetection/F_ExtractFeatures.st), [ST_NoveltyDetectorParams](Functions/MachineLearning/ML_NoveltyDetection/ST_NoveltyDetectorParams.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/MachineLearning/TF7xxx_ML_NoveltyDetection/Sample_NoveltyDetection/PLC_NoveltyDetection) |
| ML_Regression | Machine Learning Regression | [MAIN](Functions/MachineLearning/ML_Regression/MAIN.st), [ESvmRegressorType](Functions/MachineLearning/ML_Regression/ESvmRegressorType.st), [E_RegressorType](Functions/MachineLearning/ML_Regression/E_RegressorType.st), [FB_TrainingDataHandler](Functions/MachineLearning/ML_Regression/FB_TrainingDataHandler.st), [F_ExtractFeatures](Functions/MachineLearning/ML_Regression/F_ExtractFeatures.st), [ST_RegressorParams](Functions/MachineLearning/ML_Regression/ST_RegressorParams.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/MachineLearning/TF7xxx_ML_Regression/Sample_Regression/PLC_Regression) |

## Functions / Measurement

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| LocateCircularArc | Locate Circular Arc | [MAIN](Functions/Measurement/LocateCircularArc/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/Measurement/TF7xxx_LocateCircularArc/Sample_LocateCircularArc/PLC_LocateCircularArc) |
| LocateEdge | Locate Edge | [MAIN](Functions/Measurement/LocateEdge/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/Measurement/TF7xxx_LocateEdge/Sample_LocateEdge/PLC_LocateEdge) |
| LocateEllipse | Locate Ellipse | [MAIN](Functions/Measurement/LocateEllipse/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/Measurement/TF7xxx_LocateEllipse/Sample_LocateEllipse/PLC_LocateEllipse) |
| MeasureAngleBetweenEdges | Measure Angle Between Edges | [MAIN](Functions/Measurement/MeasureAngleBetweenEdges/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/Measurement/TF7xxx_MeasureAngleBetweenEdges/Sample_MeasureAngleBetweenEdges/PLC_MeasureAngleBetweenEdges) |

## Functions / NeuralNetwork

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| NeuralNetwork | Neural Network | [MAIN](Functions/NeuralNetwork/NeuralNetwork/MAIN.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/NeuralNetwork/TF7xxx_NeuralNetwork/Sample_NeuralNetwork/PLC_NeuralNetwork) |

## Functions / OCR

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| OCR | OCR (Optical Character Recognition) | [MAIN](Functions/OCR/OCR/MAIN.st), [F_GetROI](Functions/OCR/OCR/F_GetROI.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/OCR/TF7xxx_OCR/Sample_OCR/PLC_OCR) |

## Functions / SelfWrittenFunctions

| Sample | Title | Files | Original |
| --- | --- | --- | --- |
| SelfWrittenFunctionBasics | Self Written Functions | [MAIN](Functions/SelfWrittenFunctions/SelfWrittenFunctionBasics/MAIN.st), [F_CountAndDrawObjects](Functions/SelfWrittenFunctions/SelfWrittenFunctionBasics/F_CountAndDrawObjects.st) | [GitHub](https://github.com/Beckhoff/TF7xxx_Samples/tree/be2d0432858658de0b1ca4ebe5d27e0559e9c525/PLC/Functions/SelfWrittenFunctions/TF7xxx_SelfWrittenFunctionBasics/Sample_SelfWrittenFunctionBasics/PLC_SelfWrittenFunctionBasics) |
