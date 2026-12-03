PROGRAM MAIN
VAR
	// Standard TcVision State Machine Variables
	hr						:	HRESULT;
	
	fbCamera				:	FB_VN_SimpleCameraControl;
	eState					:	ETcVnCameraState;
	
	ipImageIn				:	ITcVnImage;
	ipImageInDisp			:	ITcVnDisplayableImage;
	
	// Sample Specific Variables
	fbWriteImage			:	FB_VN_WriteImage := (nTimeout := T#500MS);
	sFilePath 				:	STRING(255) := '';
	bWriteImageTrigger		:	BOOL;
	bWriteImageWaitResult	:	BOOL;
	bWriteImageDone			:	BOOL;
	nReturnCode				:   UDINT;
END_VAR

// ---- Implementation ----


//	Sample: Write Image to File
//	----------------------------------------

// Steps To Do
// --------------
// 1. Add the sample images to the FileSource1 Control
// 2. Activate the Configuration -> Start TwinCAT System to run -> Login PLC -> Start PLC
// 3. Set the variable value of bWriteImageTrigger to TRUE, to save the next camera image

// Alternative for 1.:
// --------------
// a. Add a camera to the solution
// b. Initialize fbCamera with the image provider of the camera

eState := fbCamera.GetState();

CASE eState OF
		
TCVN_CS_INITIAL, TCVN_CS_INITIALIZING, TCVN_CS_INITIALIZED, TCVN_CS_OPENING, TCVN_CS_OPENED, TCVN_CS_STARTACQUISITION:
	fbCamera.StartAcquisition();

TCVN_CS_ACQUIRING:

	hr := fbCamera.GetCurrentImage(ipImageIn);

	IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN

		IF NOT fbWriteImage.bBusy AND bWriteImageTrigger THEN
			bWriteImageTrigger := FALSE;
			bWriteImageDone := FALSE;
			bWriteImageWaitResult := TRUE;
			
			// With setting sFilePath:= '' to an empty string the images are saved under the default path
			// The default path can be set at the service configuration tab of the Vision Node
			// If sFilePath is set, it must contain either the full path, the image name and type 
			// or a relative path with the image name and type or just the image name and type
			// for example: sFilePath := 'C:\WriteImage\ImageName.bmp' or '..\ImageName.bmp' or 'ImageName.bmp'
			// All file paths refer to the selected target system
			fbWriteImage(ipImage := ipImageIn, sFilePath := sFilePath, bWrite := TRUE);
		END_IF
		
		hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, hr);
	END_IF

	fbWriteImage(sFilepath:= '', bWrite := FALSE);

	IF bWriteImageWaitResult AND NOT fbWriteImage.bBusy THEN
		bWriteImageWaitResult := FALSE;
		// Check if fbWriteImage was finished successfully or implement error handling
		IF fbWriteImage.bError THEN
			nReturnCode := fbWriteImage.nErrorId AND 16#FFF;
		ELSE
			bWriteImageDone := TRUE;
			nReturnCode := 0;
		END_IF
	END_IF	
	
TCVN_CS_ERROR:
	fbCamera.Reset();

END_CASE
