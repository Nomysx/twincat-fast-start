// Short text for a verdict, for the overlay, file names and log messages.
FUNCTION F_OnnxVerdictText : STRING(15)
VAR_INPUT
    eVerdict    : E_OnnxVerdict;
END_VAR

// ---- Implementation ----
CASE eVerdict OF
    E_OnnxVerdict.OK:       F_OnnxVerdictText := 'OK';
    E_OnnxVerdict.NOK:      F_OnnxVerdictText := 'NOK';
    E_OnnxVerdict.NO_PART:  F_OnnxVerdictText := 'NO PART';
    E_OnnxVerdict.UNSURE:   F_OnnxVerdictText := 'UNSURE';
    E_OnnxVerdict.ERROR:    F_OnnxVerdictText := 'ERROR';
    E_OnnxVerdict.SKIPPED:  F_OnnxVerdictText := 'SKIPPED';
ELSE
    F_OnnxVerdictText := 'NONE';
END_CASE
