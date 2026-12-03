PROGRAM MAIN
VAR
	hr					:	HRESULT;
	sBasePath			:	STRING(255) := 'C:\TF7xxx_Samples\Images\FunctionBlocks\FileAccess\TF7xxx_RepeatedImageLoading\load\image';
	sPath				:	STRING(255);
	nIndex				:	INT := 0;
	fbReadImage			:	FB_VN_ReadImage;
	ipImageIn			:	ITcVnImage;
	ipImageRef			:	ITcVnImage;
	ipImageRefDisp		:	ITcVnDisplayableImage;
	nReturnCode			:   UDINT;
END_VAR

// ---- Implementation ----


//	Sample: Repeated Image Loading
//	----------------------------------------

// Steps To Do
// --------------
// 1. Adjust the absolute path of the load folder in the sBasePath variable. Note that this paths refer to the selected target system
// 2. Activate the Configuration -> Start TwinCAT System to run -> Login PLC -> Start PLC
// 3. Move the images in order (starting from index=0) to the load folder and watch the result in the ADS Image Watch

hr := S_OK;

sPath := CONCAT(CONCAT(sBasePath, TO_STRING(nIndex)), '.png');

fbReadImage(
	sFilePath:= sPath, 
	ipDestImage:= ipImageIn, 
	bRead:= TRUE, 
	nTimeout:= T#1S);

IF NOT fbReadImage.bBusy THEN
	IF NOT fbReadImage.bError THEN
		nReturnCode := 0;
		nIndex := nIndex + 1;
		
		IF ipImageIn <> 0 THEN
			FW_SafeRelease(ADR(ipImageRef));
			ipImageRef := ipImageIn;
			ipImageIn.TcAddRef();
			FW_SafeRelease(ADR(ipImageIn));
		END_IF
	ELSE
		nReturnCode := fbReadImage.nErrorId AND 16#FFF;
	END_IF
	fbReadImage(sFilePath:='', bRead:=FALSE);
END_IF

hr := F_VN_TransformIntoDisplayableImage(ipImageRef, ipImageRefDisp, hr);
