// Debounces a digital input and provides one-cycle edge pulses.
// The output only changes after the input has been stable for tDelay.
FUNCTION_BLOCK FB_Debounce
VAR_INPUT
    bIn      : BOOL;
    tDelay   : TIME := T#20MS;
END_VAR
VAR_OUTPUT
    bOut     : BOOL;    // Debounced signal
    bRising  : BOOL;    // TRUE for one cycle when bOut goes TRUE
    bFalling : BOOL;    // TRUE for one cycle when bOut goes FALSE
END_VAR
VAR
    fbOnDelay  : TON;
    fbOffDelay : TON;
    bOutPrev   : BOOL;
END_VAR

// ---- Implementation ----

fbOnDelay(IN := bIn, PT := tDelay);
fbOffDelay(IN := NOT bIn, PT := tDelay);

IF fbOnDelay.Q THEN
    bOut := TRUE;
ELSIF fbOffDelay.Q THEN
    bOut := FALSE;
END_IF

bRising  := bOut AND NOT bOutPrev;
bFalling := bOutPrev AND NOT bOut;
bOutPrev := bOut;
