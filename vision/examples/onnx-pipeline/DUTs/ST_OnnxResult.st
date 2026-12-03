// The result for one image.
TYPE ST_OnnxResult :
STRUCT
    nImageId        : UDINT;                                // Counts up with every image
    eVerdict        : E_OnnxVerdict;
    nClass          : DINT := -1;                           // Index of the winning class, -1 for none
    sClassName      : STRING(31);
    fConfidence     : LREAL;                                // Probability of the winning class, or the score of a binary model
    nScores         : UDINT;                                // Number of valid entries in aScores
    aScores         : ARRAY[0..GVL_OnnxParam.cMaxClasses - 1] OF REAL;  // All class probabilities, for example for a bar chart
    fProcessingMs   : LREAL;                                // Preprocessing, inference and postprocessing
    hrResult        : HRESULT;                              // S_OK, or the error of the chain
    tTimestamp      : T_DCTIME64;                           // Distributed clock time when processing started
END_STRUCT
END_TYPE
