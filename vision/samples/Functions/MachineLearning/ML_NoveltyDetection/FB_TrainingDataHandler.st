FUNCTION_BLOCK PUBLIC FB_TrainingDataHandler
VAR_INPUT
	 eNoveltyDetectorType : E_NoveltyDetectorType;
END_VAR
VAR_OUTPUT
END_VAR
VAR
	hr					: HRESULT;
	eCameraState		: ETcVnCameraState;
	fbCameraTraining	: FB_VN_SimpleCameraControl;	
	ipImageTraining		: ITcVnImage;
	ipImageTrainingDisp	: ITcVnDisplayableImage;
	bTrigger			: BOOL := TRUE;
	sLabel				: STRING(255);
	aGreen				: TcVnVector4_LREAL := [0, 255, 0];
	
	// Image Info
	nImagesTotal		: UDINT := 6;
	nImagesLoaded		: UDINT := 0;
	
	ipFeatures			: ITcVnContainer;
	ipImageFeatures		: ITcVnContainer;
	ipScales			: ITcVnContainer;
	ipScaledFeatures	: ITcVnContainer;
END_VAR

// ---- Implementation ----

// Initialize container
IF ipImageFeatures = 0 THEN
	hr := F_VN_CreateContainer(ipImageFeatures, ContainerType_Vector_Vector_LREAL, nImagesTotal, hr);
END_IF

// Get training images
eCameraState := fbCameraTraining.GetState();

IF eCameraState = TCVN_CS_ERROR THEN
	hr := fbCameraTraining.Reset();
	
// Camera trigger image
ELSIF eCameraState = TCVN_CS_TRIGGERING THEN
	hr := fbCameraTraining.TriggerImage();
	
ELSIF eCameraState < TCVN_CS_ACQUIRING THEN
	hr := fbCameraTraining.StartAcquisition();

// Camera streaming
ELSIF eCameraState = TCVN_CS_ACQUIRING THEN

	IF bTrigger THEN
		hr := fbCameraTraining.TriggerImage();
		IF SUCCEEDED(hr) THEN
			bTrigger := FALSE;
		END_IF
	ELSE
		hr := fbCameraTraining.GetCurrentImage(ipImageTraining);

		// Check if new image was received
		IF SUCCEEDED(hr) AND ipImageTraining <> 0 THEN
			
			// Get features from training image 
			hr := F_ExtractFeatures(ipImageTraining, ipFeatures, hr);
		
			// Add features to the container
			hr := F_VN_SetAt_ITcVnContainer(ipFeatures, ipImageFeatures, nImagesLoaded, hr);
			FW_SafeRelease(ADR(ipFeatures));
			
			// Display image
			sLabel := CONCAT('Image Number: ', UDINT_TO_STRING(nImagesLoaded + 1));
			hr := F_VN_PutTextExp(sLabel, ipImageTraining, 30, 60, TCVN_FT_HERSHEY_PLAIN, 4, aGreen, 2, TCVN_LT_ANTIALIASED, FALSE, hr);
			hr := F_VN_TransformIntoDisplayableImage(ipImageTraining, ipImageTrainingDisp, hr);
			
			nImagesLoaded := nImagesLoaded + 1;
			IF nImagesLoaded < nImagesTotal THEN
				// Trigger next image
				bTrigger := TRUE;
			ELSE
				// After collecting all training data, normalize the feature values
				hr := F_VN_GetFeatureScales(ipImageFeatures, ipScales, TCVN_FST1_MINMAX, hr);
				IF  eNoveltyDetectorType = E_NoveltyDetectorType.STA THEN
					hr := F_VN_FeatureScalingExp(ipImageFeatures, ipScales, ipScaledFeatures, 0.2, 0.8, hr);
				ELSE
					hr := F_VN_FeatureScaling(ipImageFeatures, ipScales, ipScaledFeatures, hr);
				END_IF
				FW_SafeRelease(ADR(ipImageFeatures));
			END_IF
		END_IF
	END_IF
END_IF


// ---- Method GetTrainingData ----
METHOD PUBLIC GetTrainingData : HRESULT
VAR_INPUT
	ipTrainingSamples	: REFERENCE TO ITcVnContainer;
	ipFeatureScaling	: REFERENCE TO ITcVnContainer;
END_VAR
VAR
	hr					: HRESULT;
END_VAR

// ---- Implementation ----

IF nImagesLoaded = nImagesTotal THEN
	hr := F_VN_CopyContainer(ipScaledFeatures, ipTrainingSamples, hr);
	GetTrainingData := F_VN_CopyContainer(ipScales, ipFeatureScaling, hr);
ELSE
	GetTrainingData := S_PENDING;
END_IF


// ---- Method Reset ----
METHOD PUBLIC Reset : HRESULT
VAR_INPUT
END_VAR

// ---- Implementation ----

nImagesLoaded := 0;
FW_SafeRelease(ADR(ipFeatures));
FW_SafeRelease(ADR(ipImageFeatures));
FW_SafeRelease(ADR(ipScales));
FW_SafeRelease(ADR(ipScaledFeatures));
bTrigger := TRUE;
