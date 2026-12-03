PROGRAM MAIN
VAR
	// Status
	hr					:	HRESULT;
	
	// Threshold for accepting matches
	fMatchThreshold		:	REAL := 0.9;
	
	// Images and state machine
	ipImageIn			:	ITcVnImage;
	ipImageInDisp		:	ITcVnDisplayableImage;
	ipImageIn2			:	ITcVnImage;
	ipImageRes			:	ITcVnImage;
	ipImageResDisp		:	ITcVnDisplayableImage;
	fbCameraControl		:	FB_VN_SimpleCameraControl;
	eCameraState		:	ETcVnCameraState;
	
	// Matching
	ipMatches			:	ITcVnContainer;
	ipIterator			:	ITcVnForwardIterator;
	ipAccess			:	ITcVnAccess_TcVnPoint2_DINT;
	aPosition			:	TcVnPoint2_DINT;
	
	// Drawing
	nWidth				:	UDINT;
	nHeight				:	UDINT;
	aGreen				:	TcVnVector4_LREAL	:=	[0, 255, 0, 255];
	
	// Template 
	ipImageTemplate		:	ITcVnImage;
	ipImageTemplateDisp	:	ITcVnDisplayableImage;
	fbCameraControl2	:	FB_VN_SimpleCameraControl;
	eCameraState2		:	ETcVnCameraState;
END_VAR

// ---- Implementation ----


//	Sample: Match Template (incl. evaluation)
//	----------------------------------------

//	Steps to do:
//	 1. Add images to search in to the FileSource1
//	 1. Add template image to the FileSource2


FileSource_TemplateImage();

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
		
		hr := F_VN_ConvertColorSpace(ipImageIn, ipImageRes, TCVN_CST_GRAY_TO_RGB, hr);
		
		hr := F_VN_MatchTemplateAndEvaluate(ipImageIn, ipImageTemplate, ipMatches, fMatchThreshold, hr);
		
		hr := F_VN_GetImageHeight(ipImageTemplate, nHeight, hr);
		hr := F_VN_GetImageWidth(ipImageTemplate, nWidth, hr);
		
		hr := F_VN_GetForwardIterator(ipMatches, ipIterator, hr);
		IF SUCCEEDED(hr) AND ipIterator <> 0 THEN
			hr := ipIterator.TcQueryInterface(IID_ITcVnAccess_TcVnPoint2_DINT, ADR(ipAccess));
			
			IF SUCCEEDED(hr) AND ipAccess <> 0 THEN
				WHILE SUCCEEDED(hr) AND ipIterator.CheckIfEnd() <> S_OK DO
					hr := ipAccess.Get(aPosition);
					hr := F_VN_DrawRectangle(
							DINT_TO_UDINT(aPosition[0]),
							DINT_TO_UDINT(aPosition[1]),
							DINT_TO_UDINT(aPosition[0]) + nWidth,
							DINT_TO_UDINT(aPosition[1]) + nHeight,
							ipImageRes,
							aGreen,
							5,
							hr);
					hr := F_VN_IncrementIterator(ipIterator, hr);
				END_WHILE
			END_IF
		END_IF
		
		hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, hr);
		hr := F_VN_TransformIntoDisplayableImage(ipImageRes, ipImageResDisp, hr);
		hr := F_VN_TransformIntoDisplayableImage(ipImageTemplate, ipImageTemplateDisp, hr);
	END_IF
END_IF


// ---- Action FileSource_TemplateImage ----

// ---- Implementation ----

eCameraState2 := fbCameraControl2.GetState();

// CameraControl is in error state, so try to reset the camera connection
IF eCameraState2 = TCVN_CS_ERROR THEN
	hr := fbCameraControl2.Reset();

// Camera not yet streaming
ELSIF eCameraState2 < TCVN_CS_ACQUIRING THEN
	hr := fbCameraControl2.StartAcquisition();

// Camera streaming
ELSIF eCameraState2 = TCVN_CS_ACQUIRING THEN
	hr := fbCameraControl2.GetCurrentImage(ipImageIn2);
	
	IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN
		
		FW_SafeRelease(ADR(ipImageTemplate));
		ipImageTemplate := ipImageIn2;
		ipImageIn2.TcAddRef();
		FW_SafeRelease(ADR(ipImageIn2));
	
	END_IF
END_IF
