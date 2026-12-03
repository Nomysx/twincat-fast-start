PROGRAM MAIN
VAR
	hr				:	HRESULT;
	ipImageIn			:	ITcVnImage;
	ipImageInDisp	:	ITcVnDisplayableImage;
	fbCameraControl	:	FB_VN_SimpleCameraControl;
	eCameraState	:	ETcVnCameraState;
	
	// Sobel
	ipImageSobel		:	ITcVnImage;
	ipImageSobelDisp	:	ITcVnDisplayableImage;
	eSobel_DestDepth	:	ETcVnElementType	:=	TCVN_ET_USINT;
	aSobel_DerivOrder	:	ARRAY [0..1] OF UDINT	:= [1, 1];
	nSobel_KernelSize	:	UDINT	:=	3;
	fSobel_Scale		:	LREAL	:=	10;
	fSobel_Delta		:	LREAL	:=	0;
	eSobel_BorderExtra	:	ETcVnBorderInterpolationMethod	:=	TCVN_BIM_DEFAULT;
	
	// Scharr
	ipImageScharr		:	ITcVnImage;
	ipImageScharrDisp	:	ITcVnDisplayableImage;
	eScharr_DestDepth	:	ETcVnElementType	:=	TCVN_ET_USINT;
	eScharr_FilterDir	:	ETcVnFilterDirection	:=	TCVN_FD_X;
	fScharr_Scale		:	LREAL	:=	1;
	fScharr_Delta		:	LREAL	:=	0;
	eScharr_BorderExtra	:	ETcVnBorderInterpolationMethod	:=	TCVN_BIM_DEFAULT;
	
	// Laplace
	ipImageLaplace		:	ITcVnImage;
	ipImageLaplaceDisp	:	ITcVnDisplayableImage;
	eLaplace_DestDepth	:	ETcVnElementType	:=	TCVN_ET_USINT;
	nLaplace_KernelSize	:	UDINT	:=	3;
	fLaplace_Scale		:	LREAL	:=	10;
	fLaplace_Delta		:	LREAL	:=	0;
	eLaplace_BorderExtra:	ETcVnBorderInterpolationMethod	:=	TCVN_BIM_DEFAULT;
END_VAR

// ---- Implementation ----


//	Sample: Edge Detection Filter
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

		// Execute the Sobel Filter 
		// -------------------------------------------------------------------------				
		hr := F_VN_SobelFilterExp(
			ipSrcImage  :=  ipImageIn,
			ipDestImage :=  ipImageSobel,
			eDestDepth  :=  eSobel_DestDepth,
			nXOrder     :=  aSobel_DerivOrder[0],
			nYOrder     :=  aSobel_DerivOrder[1],
			nKernelSize :=  nSobel_KernelSize,
			fScale      :=  fSobel_Scale,
			fDelta      :=  fSobel_Delta,
			eBorderType :=  eSobel_BorderExtra,
			hrPrev      :=  hr);
			
		hr := F_VN_TransformIntoDisplayableImage(ipImageSobel, ipImageSobelDisp, hr);
		
		// Execute the Scharr Filter 
		// -------------------------------------------------------------------------
		hr := F_VN_ScharrFilterExp(
			ipSrcImage      :=  ipImageIn,
			ipDestImage     :=  ipImageScharr,
			eDestDepth      :=  eScharr_DestDepth,
			eFilterDirection:=  eScharr_FilterDir,
			fScale          :=  fScharr_Scale,
			fDelta          :=  fScharr_Delta,
			eBorderType     :=  eScharr_BorderExtra,
			hrPrev          :=  hr);
			
		hr := F_VN_TransformIntoDisplayableImage(ipImageScharr, ipImageScharrDisp, hr);
	    
		// Execute the Laplacian Filter 
		// -------------------------------------------------------------------------
		hr := F_VN_LaplacianFilterExp(
			ipSrcImage  :=  ipImageIn,
			ipDestImage :=  ipImageLaplace,
			eDestDepth  :=  eLaplace_DestDepth,
			nKernelSize :=  nLaplace_KernelSize,
			fScale      :=  fLaplace_Scale,
			fDelta      :=  fLaplace_Delta,
			eBorderType :=  eLaplace_BorderExtra,
			hrPrev      :=  hr);
			
		hr := F_VN_TransformIntoDisplayableImage(ipImageLaplace, ipImageLaplaceDisp, hr);
		
		// Display Input Image
		hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, hr);
	END_IF
END_IF
