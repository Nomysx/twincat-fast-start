PROGRAM MAIN
VAR
	// Sample parameters
	fThreshold			:	LREAL	:=	127;	//	adjust this according to input image!
	bInvert				:	BOOL	:=	FALSE;	//	adjust this according to input image!
	eDistanceType		:	ETcVnDistanceType	:=	TCVN_DT_L2;
	eMaskSize			:	ETcVnDistanceTransformationMask	:=	TCVN_DTM_5;
	
	hr					:	HRESULT;
	ipImageIn			:	ITcVnImage;
	ipImageInDisp		:	ITcVnDisplayableImage;
	ipImageRes			:	ITcVnImage;
	ipImageResDisp		:	ITcVnDisplayableImage;
	fbCameraControl		:	FB_VN_SimpleCameraControl;
	eCameraState		:	ETcVnCameraState;
	ipImageWork			:	ITcVnImage;
	ipImageDist			:	ITcVnImage;
	ipImageDistDisp		:	ITcVnDisplayableImage;
	aMax				:	TcVnVector4_LREAL;
	aPos				:	TcVnPoint2_DINT;
	eThresholdType		:	ETcVnThresholdType;
	stImageInfo			:	TcVnImageInfo;
	fRadius				:	LREAL;
	aCenter				:	TcVnPoint2_DINT;
	aRed				:	TcVnVector4_LREAL	:=	[255, 0, 0, 255];
END_VAR

// ---- Implementation ----


//	Sample: Finding center point via distance transformation
//	----------------------------------------

//	Steps to do:
//	 1. Add images to the FileSource1
//	 2. Set the format of these images to "8-bit Monochrome"
//	 3. If need be, adjust the parameters fThreshold and bInvert according to your images

eCameraState := fbCameraControl.GetState();
IF eCameraState = TCVN_CS_ERROR THEN
	hr := fbCameraControl.Reset();
	
ELSIF eCameraState < TCVN_CS_ACQUIRING THEN
	hr := fbCameraControl.StartAcquisition();
	
ELSIF eCameraState = TCVN_CS_ACQUIRING THEN
	hr := fbCameraControl.GetCurrentImage(ipImageIn);
	
	IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN
		
		// Assert image format to be Mono8
		hr := F_VN_GetImageInfo(ipImageIn, stImageInfo, hr);
		IF stImageInfo.stPixelFormat.nChannels <> 1 OR stImageInfo.stPixelFormat.nElementSize <> 8 THEN
			hr := Tc2_System.E_HRESULTAdsErr.INCOMPATIBLE;
		END_IF
		
		// Create RGB result image
		hr := F_VN_ConvertColorSpace(ipImageIn, ipImageRes, TCVN_CST_GRAY_TO_RGB, hr);
		
		// Apply threshold to image
		IF bInvert THEN
			eThresholdType := TCVN_TT_BINARY_INV;
		ELSE
			eThresholdType := TCVN_TT_BINARY;
		END_IF
		hr := F_VN_Threshold(ipImageIn, ipImageWork, fThreshold, 255, eThresholdType, hr);
		
		// Do Distance transformation and extract center and radius
		hr := F_VN_DistanceTransformation(
			ipSrcImage		:=	ipImageWork,
			ipDestImage		:=	ipImageWork,
			eDistanceType	:=	eDistanceType,
			eMaskSize		:=	eMaskSize,
			hrPrev			:=	hr
		);
		hr := F_VN_MaxPixelValue(ipImageWork, aMax, aPos, hr);
		fRadius := aMax[0];
		aCenter := aPos;

		// Draw circle into result image
		hr := F_VN_DrawCircle(
			nCenterX	:=	TO_UDINT(aCenter[0]), 
			nCenterY	:=	TO_UDINT(aCenter[1]), 
			nRadius		:=	TO_UDINT(fRadius), 
			ipDestImage	:=	ipImageRes, 
			aColor		:=	aRed, 
			nThickness	:=	2, 
			hrPrev		:=	hr	
		);
		hr := F_VN_DrawPointExp(TO_UDINT(aCenter[0]), TO_UDINT(aCenter[1]), ipImageRes, TCVN_DS_X, aRed, 10, 2, TCVN_LT_ANTIALIASED, hr);
				
		// Convert element type to make distance image visible
		hr := F_VN_ConvertElementType(ipImageWork, ipImageDist, TCVN_ET_USINT, hr);
		hr := F_VN_TransformIntoDisplayableImage(ipImageDist, ipImageDistDisp, hr);
		
		// Display result images
		hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, hr);
		hr := F_VN_TransformIntoDisplayableImage(ipImageRes, ipImageResDisp, hr);
		
	END_IF
END_IF
