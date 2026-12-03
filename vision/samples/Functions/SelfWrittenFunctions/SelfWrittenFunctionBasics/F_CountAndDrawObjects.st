FUNCTION F_CountAndDrawObjects : HRESULT
VAR_INPUT
	ipSrcImage			:	ITcVnImage;
	ipDestImage			:	REFERENCE TO ITcVnImage;
	aColor				:	TcVnVector4_LREAL;
	nNumberOfObjects	:	REFERENCE TO ULINT;
	hrPrev				:	HRESULT;
END_VAR
VAR
	hr					:	HRESULT;
	ipContours			:	ITcVnContainer;
	stParams			:	TcVnParamsBlobDetection;
END_VAR

// ---- Implementation ----

// Check previous HRESULT
// Skip this function, if previous functions failed
IF FAILED(hrPrev) THEN
	F_CountAndDrawObjects := hrPrev;
	RETURN;
END_IF

// Check if all the interface pointer and references in VAR_INPUT are valid
// Otherwise return INVALIDPARM and skip function
IF ipSrcImage = 0 OR NOT __ISVALIDREF(ipDestImage) OR NOT __ISVALIDREF(nNumberOfObjects) THEN
	F_CountAndDrawObjects := Tc2_System.E_HRESULTAdsErr.INVALIDPARM;
	RETURN;
END_IF

// Examplary vision functionality
hr := F_VN_ConvertColorSpace(ipSrcImage, ipDestImage, TCVN_CST_GRAY_TO_RGB, hr);
stParams.bFilterByArea := TRUE;
stParams.fMinArea := 10_000;
stParams.fMaxArea := 100_000;
hr := F_VN_DetectBlobs(ipSrcImage, ipContours, stParams, hr);
hr := F_VN_GetNumberOfElements(ipContours, nNumberOfObjects, hr);
hr := F_VN_DrawContours(ipContours, -1, ipDestImage, aColor, 5, hr);

// Release all interface pointers declared in this function
FW_SafeRelease(ADR(ipContours));

// Return the HRESULT
F_CountAndDrawObjects := hr;
