PROGRAM MAIN
VAR
	// Status
	hr				:	HRESULT;
	lastHr			:	HRESULT;
	
	// Algorithm parameters
	bThreshold		:	BOOL							:=	TRUE;
	fThreshold		:	LREAL							:=	70;
	eSEShape		:	ETcVnStructuringElementShape	:=	TCVN_SES_RECTANGLE;
	aSESize			:	ARRAY [0..1] OF UDINT			:=	[29, 29];
	eOperator		:	ETcVnMorphologicalOperator		:=	TCVN_MO_OPENING;
	
	// Images and state machine
	ipImageIn		:	ITcVnImage;
	ipImageInDisp	:	ITcVnDisplayableImage;
	ipImageRes		:	ITcVnImage;
	ipImageResDisp	:	ITcVnDisplayableImage;
	fbCameraControl	:	FB_VN_SimpleCameraControl;
	eCameraState	:	ETcVnCameraState;
	
	// Miscellaneous
	ipElement		:	ITcVnImage;
END_VAR

// ---- Implementation ----


//	Sample: Morphological Operators
//	----------------------------------------

//	Steps to do:
//	 1. Add images to the FileSource1
//	 1. Change the variables of the algorithm parameters and observe the different results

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
		
		IF bThreshold THEN
			hr := F_VN_Threshold(
				ipSrcImage		:=	ipImageIn,
				ipDestImage		:=	ipImageIn,
				fThreshold		:=	fThreshold,
				fMaxValue		:=	255,
				eThresholdType	:=	TCVN_TT_BINARY,
				hrPrev			:=	hr);
		END_IF
		
		hr := F_VN_CreateStructuringElement(
			ipStructuringElement	:=	ipElement,
			eShape					:=	eSEShape,
			nWidth					:=	aSESize[0],
			nHeight					:=	aSESize[1],
			hrPrev					:=	hr);
		
		hr := F_VN_MorphologicalOperator(
			ipSrcImage  			:=  ipImageIn,
			ipDestImage 			:=  ipImageRes,
			eOperator   			:=  eOperator,
			ipStructuringElement	:=  ipElement,
			hrPrev      			:=  hr);
		
		// Display Input and Result Image
		hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, hr);
		hr := F_VN_TransformIntoDisplayableImage(ipImageRes, ipImageResDisp, hr);
		
		lastHr := hr;
		
	END_IF
END_IF
