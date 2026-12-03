// Everything an operator panel, OPC UA client or ADS client needs.
// Commands are written TRUE by the client and reset by the PLC.
TYPE ST_OnnxHmi :
STRUCT
    // ---- Commands ----
    bTrigger            : BOOL;                     // Software trigger, used when bTriggerMode is TRUE
    bReloadModel        : BOOL;                     // Load stConfig.sModelFile again, for example after copying a new model
    bResetStatistics    : BOOL;

    // ---- Operation ----
    bEnable             : BOOL := TRUE;
    bTriggerMode        : BOOL := FALSE;            // FALSE: process every image the camera delivers
    bRejectUnsure       : BOOL := TRUE;             // Send UNSURE parts to the reject output as well
    bSaveOkImages       : BOOL := FALSE;            // Image logger: which images to keep for retraining
    bSaveNokImages      : BOOL := TRUE;
    bSaveUnsureImages   : BOOL := TRUE;
    stConfig            : ST_OnnxModelConfig;       // Model and processing settings, can be changed online

    // ---- Status, read only ----
    eState              : E_OnnxPipelineState;
    eCameraState        : ETcVnCameraState;
    bReady              : BOOL;                     // Model loaded and camera delivering images
    bModelReady         : BOOL;
    nModelErrorId       : UDINT;                    // nErrorId AND 16#FFF of the last load, see guide 11
    sLoadedModel        : STRING(255);
    sModelInputs        : STRING(255);              // Layer names read back from the model
    sModelOutputs       : STRING(255);
    bTriggerTimeout     : BOOL;                     // No image arrived after the last trigger
    nSavedImages        : UDINT;
    stResult            : ST_OnnxResult;            // Last result
    stStatistics        : ST_OnnxStatistics;
END_STRUCT
END_TYPE
