// Machine states for MAIN. Values are spaced by 10 so new states can be
// inserted later without renumbering. FAULT is kept far away on purpose.
{attribute 'qualified_only'}
{attribute 'strict'}
TYPE E_MachineState :
(
    IDLE     := 0,
    STARTING := 10,
    RUNNING  := 20,
    STOPPING := 30,
    FAULT    := 900
) INT;
END_TYPE
