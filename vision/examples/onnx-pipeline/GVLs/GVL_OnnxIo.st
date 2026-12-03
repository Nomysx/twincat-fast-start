// Signals to and from the machine. After a build, these appear under the PLC
// instance in the I/O tree and can be linked to EtherCAT terminals or to
// another controller. Unlinked they simply do nothing, so the example also
// runs on a PC without any I/O.
{attribute 'qualified_only'}
VAR_GLOBAL
    // ---- Inputs ----
    bTriggerIn      AT %I* : BOOL;      // Part in position: take an image (when stHmi.bTriggerMode is TRUE)

    // ---- Outputs ----
    bReadyOut       AT %Q* : BOOL;      // Model loaded and camera delivering images
    bBusyOut        AT %Q* : BOOL;      // Triggered, result not available yet
    bOkOut          AT %Q* : BOOL;      // Result of the last image, held until the next trigger or image
    bNokOut         AT %Q* : BOOL;
    bUnsureOut      AT %Q* : BOOL;
    bNoPartOut      AT %Q* : BOOL;
    bErrorOut       AT %Q* : BOOL;
    bRejectOut      AT %Q* : BOOL;      // Timed pulse for a reject gate or pusher
    nClassOut       AT %Q* : INT;       // Winning class index, -1 for none
    nImageIdOut     AT %Q* : UDINT;     // Changes with every result, for handshakes
END_VAR
