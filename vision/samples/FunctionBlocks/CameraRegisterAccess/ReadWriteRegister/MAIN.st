PROGRAM MAIN
VAR
	hr					:	HRESULT;
	fbCameraControl		:	FB_VN_SimpleCameraControl;
	eCameraState		:	ETcVnCameraState;
	ipImageIn			:	ITcVnImage;
	ipImageInDisp		:	ITcVnDisplayableImage;

	// Sample specific Variables
	bTriggerReadValue	:	BOOL;
	nReadValue			:	UDINT;
	fbReadValue			:	FB_VN_ReadRegister_UDINT;
	nReturnCodeRead		:	UDINT;
	
	bTriggerWriteValue	:	BOOL;
	nWriteValue			:	UDINT := 5000;
	fbWriteValue		:	FB_VN_WriteRegister_UDINT;
	nReturnCodeWrite	:	UDINT;
END_VAR

// ---- Implementation ----


// SAMPLE - READ / WRITE CAMERA REGISTER
// =====================================
 
// Steps To Do
// --------------
// 1. Add a camera to the solution
// 2. Initialize fbCamera, fbReadValue and fbWriteValue
// 3. Add the Adress of the Camera Parameter to the Function Blocks
// 4. Add the Endianess of the Camera Parameter to the Function Blocks
// 5. Check the Register Value Property of the Camera Parmater for the right Input Format of nWriteValue

// Get camera state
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
		hr := F_VN_TransformIntoDisplayableImage(ipSrcImage:= ipImageIn, ipDestImage:= ipImageInDisp, hrPrev:= hr);
	END_IF
END_IF

// Read a Camera Parameter 
// -------------------------------------------------------------------------------------------
IF eCameraState >= TCVN_CS_OPENED THEN
	fbReadValue(
		nAddress	:=	16#20004BFC, 		// Check the Address of the Camera Parameter
		nEndian		:=	1,					// 0 = Big, 1 = Little
		bRead		:=	bTriggerReadValue, 
		nTimeout	:=	T#5S, 
		nValue		=>	nReadValue);
		
	IF bTriggerReadValue AND NOT fbReadValue.bBusy THEN
		// Check if fbWriteImage was finished successfully or implement error handling
		IF fbReadValue.bError THEN
			nReturnCodeRead := fbReadValue.nErrorId AND 16#FFF;
		ELSE
			nReturnCodeRead := 0;
		END_IF
		bTriggerReadValue := FALSE;
	END_IF
END_IF

// Write a Camera Parameter
// -------------------------------------------------------------------------------------------
IF eCameraState >= TCVN_CS_OPENED THEN
	fbWriteValue(
		nAddress	:=	16#20004BFC, 		// Check the Address of the Camera Parameter
		nValue		:=	nWriteValue, 		// Check the right Input Format 
		nEndian		:=	1,					// 0 = Big, 1 = Little
		bWrite		:=	bTriggerWriteValue, 
		nTimeout	:=	T#5S);
	
	IF bTriggerWriteValue AND NOT fbWriteValue.bBusy THEN
		// Check if fbWriteImage was finished successfully or implement error handling
		IF fbWriteValue.bError THEN
			nReturnCodeWrite := fbWriteValue.nErrorId AND 16#FFF;
		ELSE
			nReturnCodeWrite := 0;
		END_IF
		bTriggerWriteValue := FALSE;
	END_IF
END_IF
