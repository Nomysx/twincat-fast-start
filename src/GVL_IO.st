// All physical I/O for the machine. Link these in the I/O tree under the
// PLC instance. Application code only ever uses these names.
{attribute 'qualified_only'}
VAR_GLOBAL
    // Inputs
    bStartButton    AT %I* : BOOL;    // NO contact, TRUE while pressed
    bStopButton     AT %I* : BOOL;    // NC contact, TRUE when not pressed
    bEStopOk        AT %I* : BOOL;    // From the safety relay, TRUE when the circuit is healthy
    bMotorRunning   AT %I* : BOOL;    // Auxiliary contact of the motor contactor

    // Outputs
    bMotorContactor AT %Q* : BOOL;    // Coil of the motor contactor
    bLampRunning    AT %Q* : BOOL;    // Green pilot lamp
    bLampFault      AT %Q* : BOOL;    // Red pilot lamp
    bHornStarting   AT %Q* : BOOL;    // Warning horn before the motor starts
END_VAR
