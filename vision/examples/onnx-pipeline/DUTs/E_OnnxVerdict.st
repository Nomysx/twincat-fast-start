// What one inspected image means for the machine.
{attribute 'qualified_only'}
{attribute 'strict'}
TYPE E_OnnxVerdict :
(
    NONE        := 0,   // No result yet
    OK          := 1,   // Good part
    NOK         := 2,   // Bad part
    NO_PART     := 3,   // The model sees no part, for example an empty background class
    UNSURE      := 4,   // Below the minimum confidence: let a person look at it
    ERROR       := 5,   // The processing chain failed, see hrResult
    SKIPPED     := 6    // An image arrived while the inspection was disabled or had no model
) INT;
END_TYPE
