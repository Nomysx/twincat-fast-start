// Direct-on-line motor through a contactor, with feedback monitoring.
//
// Start and stop react to rising edges, so the caller can hold them TRUE
// without side effects. The run command and the contactor feedback must agree
// within tFeedbackTimeout, otherwise the block trips and stays tripped until
// a reset edge arrives while the motor is stopped.
//
// Fault codes
//   0  No fault
//   1  Commanded to run, but no feedback (contactor did not pull in or dropped out)
//   2  Feedback present without a run command (contactor welded or wiring fault)
FUNCTION_BLOCK FB_Motor
VAR_INPUT
    bEnable          : BOOL;              // Permissive, e.g. E-stop circuit healthy
    bStart           : BOOL;              // Rising edge starts the motor
    bStop            : BOOL;              // Rising edge stops the motor
    bReset           : BOOL;              // Rising edge clears a fault
    bFeedback        : BOOL;              // Contactor auxiliary contact
    tFeedbackTimeout : TIME := T#2S;
END_VAR
VAR_OUTPUT
    bRunCmd    : BOOL;                    // Drive the contactor coil with this
    bRunning   : BOOL;                    // Commanded and confirmed by feedback
    bFault     : BOOL;
    nFaultCode : UDINT;
END_VAR
VAR
    rtStart         : R_TRIG;
    rtStop          : R_TRIG;
    rtReset         : R_TRIG;
    fbFeedbackCheck : TON;
END_VAR

// ---- Implementation ----

rtStart(CLK := bStart);
rtStop(CLK := bStop);
rtReset(CLK := bReset);

// A fault can only be cleared while the motor is not commanded to run
IF rtReset.Q AND NOT bRunCmd THEN
    bFault     := FALSE;
    nFaultCode := 0;
END_IF

// Stop has priority over start
IF NOT bEnable OR rtStop.Q OR bFault THEN
    bRunCmd := FALSE;
ELSIF rtStart.Q THEN
    bRunCmd := TRUE;
END_IF

// Command and feedback must agree within the timeout
fbFeedbackCheck(IN := bRunCmd XOR bFeedback, PT := tFeedbackTimeout);

IF fbFeedbackCheck.Q AND NOT bFault THEN
    bFault := TRUE;
    IF bRunCmd THEN
        nFaultCode := 1;
    ELSE
        nFaultCode := 2;
    END_IF
    bRunCmd := FALSE;
END_IF

bRunning := bRunCmd AND bFeedback;
