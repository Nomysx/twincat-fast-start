// Anything that wants to know about each result: a reject gate, an image
// logger, a counter per shift, a database writer, a second camera that waits
// for the first one, ... Register a sink with FB_OnnxInspection.AddSink().
// The inspection calls OnResult once per image and Cyclic once per PLC cycle.
INTERFACE I_OnnxResultSink

// ---- Method OnResult ----
// Called right after an image was processed. ipImage is the original camera
// image. It is only valid during this call: copy it with F_VN_CopyImage if
// you need it later, and do not release it.
METHOD OnResult : HRESULT
VAR_INPUT
    ipImage     : ITcVnImage;
END_VAR
VAR_IN_OUT CONSTANT
    stResult    : ST_OnnxResult;
END_VAR

// ---- Method Cyclic ----
// Called every PLC cycle, for timers and function blocks that work over
// several cycles.
METHOD Cyclic : HRESULT
