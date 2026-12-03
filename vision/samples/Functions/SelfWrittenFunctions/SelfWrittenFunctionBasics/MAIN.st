PROGRAM MAIN
VAR
	hr				:	HRESULT;
	fbCameraControl	:	FB_VN_SimpleCameraControl;
	eCameraState	:	ETcVnCameraState;
	
	ipImageIn		:	ITcVnImage;
	ipImageInDisp	:	ITcVnDisplayableImage;
	ipImageRes		:	ITcVnImage;
	ipImageResDisp	:	ITcVnDisplayableImage;
	
	aColorGreen		:	TcVnVector4_LREAL := [0, 255, 0, 0];
	nNumber			:	ULINT;
	sText           :	STRING(255);
END_VAR

// ---- Implementation ----


//	Sample: Self Written Functions
//	----------------------------------------

//	Steps to do:
//	 1. Add images to the FileSource1

eCameraState := fbCameraControl.GetState();

// CameraControl is in error state, so try to reset the camera connection
IF eCameraState = TCVN_CS_ERROR THEN
	hr := fbCameraControl.Reset();

// Camera not yet streaming
ELSIF eCameraState < TCVN_CS_ACQUIRING THEN
	hr := fbCameraControl.StartAcquisition();

// Camera streaming
ELSIF eCameraState = TCVN_CS_ACQUIRING THEN
	hr := fbCameraControl.GetCurrentImage(ipImageIn);
	
	IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN
		// Do stuff…
		hr := F_CountAndDrawObjects(ipImageIn, ipImageRes, aColorGreen, nNumber, hr);
		
		// Write Number Result
		sText := CONCAT('Number ', ULINT_TO_STRING(nNumber));
		hr := F_VN_PutTextExp(sText, ipImageRes, 25, 50, TCVN_FT_HERSHEY_SIMPLEX, 1.3, aColorGreen, 2, TCVN_LT_8_CONNECTED, FALSE,hr);
		
		// Display Images
		hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, hr);
		hr := F_VN_TransformIntoDisplayableImage(ipImageRes, ipImageResDisp, hr);
	END_IF
END_IF
