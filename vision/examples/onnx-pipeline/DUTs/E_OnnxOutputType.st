// How the raw model output is turned into a result.
{attribute 'qualified_only'}
{attribute 'strict'}
TYPE E_OnnxOutputType :
(
    CLASSIFICATION  := 0,   // One score per class: FB_ClassificationPost
    BINARY_SCORE    := 1,   // One value, for example a defect probability or anomaly score: FB_BinaryScorePost
    CUSTOM          := 2    // Your own FB that implements I_OnnxPostprocessor
) INT;
END_TYPE
