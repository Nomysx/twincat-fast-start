PROGRAM MAIN
VAR
	// Parameter to change manually
	aCenterOffset	:	TcVnPoint			:=	[0, 0]; // Try me!
	nCircleShrink	:	UDINT				:=	150;	// Try me!
	
	// Image acquisition
	hr				:	HRESULT;
	ipImageIn		:	ITcVnImage;
	ipImageInDisp	:	ITcVnDisplayableImage;
	fbCameraControl	:	FB_VN_SimpleCameraControl;
	eCameraState	:	ETcVnCameraState;
	ipImageWork		:	ITcVnImage;
	
	// Mask creatoin
	ipImageMask		:	ITcVnImage;
	ipImageMaskDisp	:	ITcVnDisplayableImage;
	nWidth			:	UDINT;
	nHeight			:	UDINT;
	aCenter			:	TcVnPoint;
	nRadius			:	UDINT;
	aColorBlack		:	TcVnVector4_LREAL	:=	[0, 0, 0, 255];
	aColorWhite		:	TcVnVector4_LREAL	:=	[255, 255, 255, 255];
	
	// Average calculation
	fAverageInMask	:	LREAL;
	aAverage		:	TcVnVector4_LREAL;
	
	// Result drawing
	aColorGreen		:	TcVnVector4_LREAL	:=	[0, 255, 0, 255];
	aColorBlue		:	TcVnVector4_LREAL	:=	[0, 0, 255, 255];
	ipImageRes		:	ITcVnImage;
	ipImageResDisp	:	ITcVnDisplayableImage;
	sText			:	STRING;
END_VAR

// ---- Implementation ----


//	Sample: Image Statistics in Shape
//	----------------------------------------

//	Steps to do:
//	 1. Add images to the FileSource1
//	 2. Change aCenterOffset and nCircleShrink to test the differnt results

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
		hr := F_VNx_EnsureGray(ipImageIn, ipImageWork, hr);
		
		// Get image information
		hr := F_VN_GetImageWidth(ipImageWork, nWidth, hr);
		hr := F_VN_GetImageHeight(ipImageWork, nHeight, hr);
		
		// Calculate mask position and size
		aCenter[0] := TO_DINT(nWidth / 2) + aCenterOffset[0];
		aCenter[1] := TO_DINT(nHeight / 2) + aCenterOffset[1];
		nRadius := (MIN(nWidth, nHeight) / 2) - nCircleShrink;
		
		// Create mask with correct size and circle in center position
		hr := F_VN_CreateImageAndSetPixels(ipImageMask, nWidth, nHeight, TCVN_ET_USINT, 1, aColorBlack, hr);
		hr := F_VN_DrawCircle(
			nCenterX	:=	TO_UDINT(aCenter[0]),
			nCenterY	:=	TO_UDINT(aCenter[1]),
			nRadius		:=	nRadius,
			ipDestImage	:=	ipImageMask,
			aColor		:=	aColorWhite,
			nThickness	:=	-1,
			hrPrev		:=	hr
		);
		
		// Calculate image average for circle region
		hr := F_VN_ImageAverageExp(
			ipSrcImage	:=	ipImageWork,
			aAverage	:=	aAverage,
			ipMask		:=	ipImageMask,
			hrPrev		:=	hr
		);
		fAverageInMask := aAverage[0];
		
		// Draw results
		hr := F_VN_ConvertColorSpace(ipImageWork, ipImageRes, TCVN_CST_GRAY_TO_RGB, hr);
		hr := F_VN_DrawCircle(TO_UDINT(aCenter[0]), TO_UDINT(aCenter[1]), nRadius, ipImageRes, aColorGreen, 5, hr);
		sText := CONCAT('Average: ', LREAL_TO_FMTSTR(fAverageInMask, 2, TRUE));
		hr := F_VN_PutTextExp(sText, ipImageRes, 40, 60, TCVN_FT_HERSHEY_SIMPLEX, 2, aColorBlue, 3, TCVN_LT_ANTIALIASED, FALSE, hr);
		
		// Displace images
		hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, hr);
		hr := F_VN_TransformIntoDisplayableImage(ipImageMask, ipImageMaskDisp, hr);
		hr := F_VN_TransformIntoDisplayableImage(ipImageRes, ipImageResDisp, hr);
	END_IF
END_IF
