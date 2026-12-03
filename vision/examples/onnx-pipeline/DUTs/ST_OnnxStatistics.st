TYPE ST_OnnxStatistics :
STRUCT
    nImages         : UDINT;                                // All images, including skipped ones
    nInferences     : UDINT;                                // Images that went through the model
    nOk             : UDINT;
    nNok            : UDINT;
    nNoPart         : UDINT;
    nUnsure         : UDINT;
    nErrors         : UDINT;
    nSkipped        : UDINT;
    aClassCount     : ARRAY[0..GVL_OnnxParam.cMaxClasses - 1] OF UDINT;
    fLastMs         : LREAL;
    fAverageMs      : LREAL;
    fMaxMs          : LREAL;                                // Size the task cycle time by this value
END_STRUCT
END_TYPE
