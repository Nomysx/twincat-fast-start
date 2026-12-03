{attribute 'qualified_only'}
{attribute 'strict'}
TYPE E_OnnxPipelineState :
(
    DISABLED        := 0,   // bEnable is FALSE
    LOADING_MODEL   := 1,   // FB_VN_ReadNeuralNetwork is running
    READY           := 2,   // Model loaded, images are processed
    MODEL_ERROR     := 3    // Model could not be loaded, see nModelErrorId
) INT;
END_TYPE
