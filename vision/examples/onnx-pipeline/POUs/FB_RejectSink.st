// Gives a timed pulse for a reject gate, a pusher or an air nozzle when a
// part should be rejected.
//
// This simple version fires right after the result. On a conveyor where the
// reject point is further down the line, put the result into a shift register
// that moves with the encoder or the part tracking, and fire when the part
// reaches the gate.
FUNCTION_BLOCK FB_RejectSink IMPLEMENTS I_OnnxResultSink
VAR_INPUT
    tPulse          : TIME := T#200MS;
    bRejectUnsure   : BOOL := TRUE;     // Safer default: when in doubt, take it out
    bRejectError    : BOOL := TRUE;
    bRejectNoPart   : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    bReject         : BOOL;             // Link this, or copy it to an output
    nRejected       : UDINT;
END_VAR
VAR
    fbPulse         : TP;
    bFire           : BOOL;
END_VAR

// ---- Implementation ----
// Nothing here. FB_OnnxInspection calls OnResult and Cyclic.

// ---- Method OnResult ----
METHOD OnResult : HRESULT
VAR_INPUT
    ipImage     : ITcVnImage;
END_VAR
VAR_IN_OUT CONSTANT
    stResult    : ST_OnnxResult;
END_VAR

CASE stResult.eVerdict OF
    E_OnnxVerdict.NOK:      bFire := TRUE;
    E_OnnxVerdict.UNSURE:   bFire := bRejectUnsure;
    E_OnnxVerdict.ERROR:    bFire := bRejectError;
    E_OnnxVerdict.NO_PART:  bFire := bRejectNoPart;
ELSE
    bFire := FALSE;
END_CASE

IF bFire THEN
    nRejected := nRejected + 1;
END_IF
OnResult := S_OK;

// ---- Method Cyclic ----
METHOD Cyclic : HRESULT

fbPulse(IN := bFire, PT := tPulse);
bReject := fbPulse.Q;
bFire := FALSE;
Cyclic := S_OK;
