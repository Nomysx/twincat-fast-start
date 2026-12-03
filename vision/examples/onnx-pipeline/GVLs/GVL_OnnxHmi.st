// The interface for TwinCAT HMI, OPC UA, ADS clients (Python, C#, ...) and
// ADS Image Watch. Bind HMI controls to these symbols. See the README.
{attribute 'qualified_only'}
VAR_GLOBAL
    {attribute 'OPC.UA.DA' := '1'}
    stHmi           : ST_OnnxHmi;
    ipResultImage   : ITcVnDisplayableImage;        // Camera image with the result drawn on it
END_VAR
