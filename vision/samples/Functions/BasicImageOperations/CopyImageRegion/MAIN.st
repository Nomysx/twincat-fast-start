PROGRAM MAIN
VAR
	hr					:	HRESULT;
	
	ipImageMerge		:	ITcVnImage;
	ipImageRed			:	ITcVnImage;
	ipImageBlue			:	ITcVnImage;
	ipImageMergeDisp	:	ITcVnDisplayableImage;
	
	aBlack				:	TcVnVector4_LREAL := [0, 0, 0];
	aRed				:	TcVnVector4_LREAL := [255, 0, 0];
	aBlue				:	TcVnVector4_LREAL := [0, 0, 255];
	
	aPositionRed		:	TcVnPoint := [20, 20];
	aPositionBlue		:	TcVnPoint := [480, 480];
	bCopyBlue			:	BOOL := FALSE;
END_VAR

// ---- Implementation ----


//	Sample: Copy Image Region
//	----------------------------------------

// create images & set colors
hr := F_VN_CreateImageAndSetPixels(ipImageMerge, 1000, 1000, TCVN_ET_USINT, 3, aBlack, hr);
hr := F_VN_CreateImageAndSetPixels(ipImageRed, 500, 500, TCVN_ET_USINT, 3, aRed, hr);
hr := F_VN_CreateImageAndSetPixels(ipImageBlue, 500, 500, TCVN_ET_USINT, 3, aBlue, hr);

// Copy red image to selected region in merge-image
hr := F_VN_CopyImageRegionToRegion(
	ipSrcImage	:= ipImageRed, 
	nXSrc		:= 0,		nYSrc	:=	0, 
	nWidth		:= 500,		nHeight	:= 500, 
	ipDestImage	:= ipImageMerge, 
	nXDest		:= TO_UDINT(aPositionRed[0]), 
	nYDest		:= TO_UDINT(aPositionRed[1]), 
	hrPrev		:= hr
);

// Copy or mix blue image to selected region in merge-image
hr := F_VN_SetRoi(TO_UDINT(aPositionBlue[0]), TO_UDINT(aPositionBlue[1]), 500, 500, ipImageMerge, hr);
IF bCopyBlue THEN
	hr := F_VN_CopyImage(ipImageBlue, ipImageMerge, hr);
ELSE
	hr := F_VN_AddImages(ipImageBlue, ipImageMerge, ipImageMerge, hr);
END_IF
hr := F_VN_ResetRoi(ipImageMerge, hr);

hr := F_VN_TransformIntoDisplayableImage(ipImageMerge, ipImageMergeDisp, hr);
