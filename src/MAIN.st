// Example machine: one motor with a start warning, stop button, E-stop
// permissive and contactor feedback monitoring.
//
// Order of execution each cycle:
//   1. Read and condition inputs
//   2. Call the motor block (uses the state from the previous cycle)
//   3. Run the sequence
//   4. Apply conditions that override every state
//   5. Write outputs
//
// The motor block runs before the sequence so that a reset clears its fault
// in the same cycle the FAULT state checks for it.
PROGRAM MAIN
VAR
    eState         : E_MachineState := E_MachineState.IDLE;

    fbStartButton  : FB_Debounce;
    fbStopButton   : FB_Debounce;
    fbMotor        : FB_Motor;
    fbStartWarning : TON;            // Horn sounds for this long before the motor starts

    bResetRequest  : BOOL;           // Set by an HMI or over ADS, cleared by the PLC
    nCycleCount    : UDINT;          // Handy for checking that ADS communication works
END_VAR

// ---- Implementation ----

nCycleCount := nCycleCount + 1;

// 1. Inputs
fbStartButton(bIn := GVL_IO.bStartButton);
fbStopButton(bIn := NOT GVL_IO.bStopButton);    // NC contact, invert so TRUE means pressed

// 2. Motor
fbMotor(
    bEnable   := GVL_IO.bEStopOk,
    bStart    := (eState = E_MachineState.RUNNING),
    bStop     := (eState <> E_MachineState.RUNNING),
    bReset    := bResetRequest,
    bFeedback := GVL_IO.bMotorRunning);

// Timers are called every cycle and driven by the state
fbStartWarning(IN := (eState = E_MachineState.STARTING), PT := T#3S);

// 3. Sequence
CASE eState OF
    E_MachineState.IDLE:
        IF fbStartButton.bRising AND GVL_IO.bEStopOk THEN
            eState := E_MachineState.STARTING;
        END_IF

    E_MachineState.STARTING:
        IF fbStopButton.bRising THEN
            eState := E_MachineState.IDLE;
        ELSIF fbStartWarning.Q THEN
            eState := E_MachineState.RUNNING;
        END_IF

    E_MachineState.RUNNING:
        IF fbStopButton.bRising THEN
            eState := E_MachineState.STOPPING;
        END_IF

    E_MachineState.STOPPING:
        // Wait for the contactor to drop out. If it never does, the motor
        // block trips with fault code 2 and step 4 takes us to FAULT.
        IF NOT GVL_IO.bMotorRunning THEN
            eState := E_MachineState.IDLE;
        END_IF

    E_MachineState.FAULT:
        IF bResetRequest AND GVL_IO.bEStopOk AND NOT fbMotor.bFault THEN
            eState := E_MachineState.IDLE;
        END_IF
END_CASE

// 4. Conditions that apply in every state
IF NOT GVL_IO.bEStopOk OR fbMotor.bFault THEN
    eState := E_MachineState.FAULT;
END_IF

// 5. Outputs
GVL_IO.bMotorContactor := fbMotor.bRunCmd;
GVL_IO.bHornStarting   := (eState = E_MachineState.STARTING);
GVL_IO.bLampRunning    := fbMotor.bRunning;
GVL_IO.bLampFault      := (eState = E_MachineState.FAULT);

// The reset request is a one-shot
bResetRequest := FALSE;
