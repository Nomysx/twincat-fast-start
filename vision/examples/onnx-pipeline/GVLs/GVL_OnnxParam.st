// Fixed sizes used by the data types. Change them here if your model has more
// classes or you need more result sinks, then rebuild.
{attribute 'qualified_only'}
VAR_GLOBAL CONSTANT
    cMaxClasses     : UDINT := 16;      // Most classes a classification model may have
    cMaxSinks       : UDINT := 8;       // Most result sinks one inspection can notify
END_VAR
