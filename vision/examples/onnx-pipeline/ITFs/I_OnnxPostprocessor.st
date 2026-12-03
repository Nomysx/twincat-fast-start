// Turns the raw model output into a result. FB_ClassificationPost and
// FB_BinaryScorePost implement it. For any other kind of model (regression,
// several outputs, anomaly scores, ...) write your own function block that
// implements this interface and hand it to FB_OnnxInspection with
// ipCustomPostprocessor and stConfig.eOutputType := E_OnnxOutputType.CUSTOM.
//
// Fill in stResult.eVerdict, nClass, sClassName, fConfidence, nScores and
// aScores. Return S_OK, or an error HRESULT. Do not release ipOutput.
INTERFACE I_OnnxPostprocessor

// ---- Method Evaluate ----
METHOD Evaluate : HRESULT
VAR_INPUT
    ipOutput    : ITcVnImage;               // Output tensor of F_VN_ExecuteNeuralNetwork
END_VAR
VAR_IN_OUT CONSTANT
    stConfig    : ST_OnnxModelConfig;
END_VAR
VAR_IN_OUT
    stResult    : ST_OnnxResult;
END_VAR
