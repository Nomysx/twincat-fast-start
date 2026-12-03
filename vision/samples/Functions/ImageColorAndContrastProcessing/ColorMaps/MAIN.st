PROGRAM MAIN
VAR CONSTANT
	N_COLORS			:	ULINT := 3;						//	-> # of colors in custom gradient 
END_VAR
VAR
	aColors				:	ARRAY [0..(N_COLORS-1)] OF TcVnVector3_REAL := [[255, 0, 0], [0, 255, 0], [0, 0, 255]];	//	-> colors in custom gradient
	eColorMap			:	ETcVnColorMap := TCVN_CM_JET;	//	-> predefined color gradient
	bUseCustomColors	:	BOOL;							//	-> use custom (TRUE) or predefined (FALSE) color gradients
	
	eColorMapSize		:	ETcVnColorMapSize;
	ipColors			:	ITcVnContainer;
	ipColorMap			:	ITcVnContainer;
	
	hr					:	HRESULT;
	fbCameraControl		:	FB_VN_SimpleCameraControl;
	eCameraState		:	ETcVnCameraState;
	stImageInfo			:	TcVnImageInfo;
	ipImageIn			:	ITcVnImage;
	ipImageInDisp		:	ITcVnDisplayableImage;
	ipImageRes			:	ITcVnImage;
	ipImageResDisp		:	ITcVnDisplayableImage;
END_VAR

// ---- Implementation ----


//	Sample: Use color maps
//	----------------------------------------

//	Steps to do:
//	 1. Start the PLC
//	 2. Adjust the parameters bUseCustomColorMap, eColorMapType and aColors as you like

// Standard state machine
eCameraState := fbCameraControl.GetState();
IF eCameraState = TCVN_CS_ERROR THEN
	hr := fbCameraControl.Reset();
	
ELSIF eCameraState < TCVN_CS_ACQUIRING THEN
	hr := fbCameraControl.StartAcquisition();
	
ELSIF eCameraState = TCVN_CS_ACQUIRING THEN
	hr := fbCameraControl.GetCurrentImage(ipImageIn);
	
	IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN

		// Input validation and parameter adjustments
		hr := F_VN_GetImageInfo(ipImageIn, stImageInfo, hr);
		IF stImageInfo.stPixelFormat.nChannels <> 1 THEN
			// Abort, because image is not mono
			hr := Tc2_System.E_HRESULTAdsErr.ABORTED;
		ELSIF stImageInfo.stPixelFormat.nElementSize = 8 THEN
			eColorMapSize := TCVN_CMS_256;
		ELSIF stImageInfo.stPixelFormat.nElementSize = 16 THEN
			eColorMapSize := TCVN_CMS_65536;
		ELSE
			// Abort, because image is neither 8-bit nor 16-bit
			hr := Tc2_System.E_HRESULTAdsErr.ABORTED;
		END_IF
		
		// Generate a color map either by preset or by custom-defined colors
		IF bUseCustomColors THEN
			hr := F_VN_CreateContainerFromArray(ADR(aColors), ipColors, ContainerType_Vector_TcVnVector3_REAL, N_COLORS, hr);
			hr := F_VN_GenerateCustomColorMap(
				ipColorMap		:=	ipColorMap,
				ipInitialColors	:=	ipColors,
				eColorMapSize	:=	eColorMapSize,
				hrPrev			:=	hr
			);
		ELSE
			hr := F_VN_GenerateColorMap(
				ipColorMap		:=	ipColorMap,
				eColorMap		:=	eColorMap,
				eColorMapSize	:=	eColorMapSize,
				hrPrev			:=	hr
			);
		END_IF
		
		// Apply color map to image
		hr := F_VN_ApplyColorMap(
			ipSrcImage		:=	ipImageIn,
			ipDestImage		:=	ipImageRes,
			ipColorMap		:=	ipColorMap,
			hrPrev			:=	hr
		);
		
		// Display results
		hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, hr);
		hr := F_VN_TransformIntoDisplayableImage(ipImageRes, ipImageResDisp, hr);
		
	END_IF
END_IF
