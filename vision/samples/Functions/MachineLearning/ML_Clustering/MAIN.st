PROGRAM MAIN
VAR
	eClusteringType		:	E_ClusteringType;		// Clustering type
	stParams			:	ST_ClusteringParams;	// Clustering parameters
	bResetModel			:	BOOL;					// Reset model to start a new training with a changed model or parameters
	bResetTrainingData	:	BOOL;					// Reset the trained features to get new ones and train model
	eTrainedModelType	: 	E_ClusteringType;
	
	hrTrain				:	HRESULT;
	hrTest				:	HRESULT;
	
	ipImageTest			:	ITcVnImage;
	ipImageResDisp		:	ITcVnDisplayableImage;
	
	eCameraState		:	ETcVnCameraState;	
	fbCameraTest		:	FB_VN_SimpleCameraControl;
	
	fbTrainingDataHandler:	FB_TrainingDataHandler;
	
	ipClustererModel	:	ITcVnMlModel;
	ipSamplesTraining	:	ITcVnContainer;
	ipFeatureScaling	:	ITcVnContainer;
	ipSampleTest		:	ITcVnContainer;
	nCluster			:	DINT;
	fNovelty			:	REAL;
	
	// Result
	sLabel				:	STRING(255);
	aGreen				:	TcVnVector4_LREAL := [0, 255, 0];
END_VAR

// ---- Implementation ----


// SAMPLE - Machine Learning Clustering
//	-------------------------------------------------------

// Steps To Do:
// ------------
// 1. Add the training images to the TrainingImages control
// 2. Add the test images to the TestingImages control
// 3. Activate the configuration -> Start TwinCAT system and PLC to run -> watch the results in the ADS Image Watch
// 4. Change eClusteringType and stParams to change the model or settings
// 5. Set bResetModel to start create a new model and start training
//    Note: If you change to eClassifierType = STA or from this type to another, a bResetTrainingData is automatically performed due to the different scaling of the training data.
// 6. Set bResetTrainingData to get new training data if images or feature extraction changed

// Reset the trained features to get new ones and train model
IF bResetTrainingData
	OR (eTrainedModelType <> E_ClusteringType.STA AND eClusteringType = E_ClusteringType.STA)
	OR (eTrainedModelType = E_ClusteringType.STA AND eClusteringType <> E_ClusteringType.STA) THEN
	
	bResetTrainingData := FALSE;
	fbTrainingDataHandler.Reset();
	FW_SafeRelease(ADR(ipSamplesTraining));
	FW_SafeRelease(ADR(ipFeatureScaling));
	FW_SafeRelease(ADR(ipClustererModel));
	eTrainedModelType := eClusteringType;
	// Reset return value
	hrTrain := S_OK;
END_IF

// Get sample data for training
fbTrainingDataHandler(eClusteringType := eClusteringType);
IF ipSamplesTraining = 0 AND ipFeatureScaling = 0 THEN
	hrTrain := fbTrainingDataHandler.GetTrainingData(ipSamplesTraining, ipFeatureScaling);
END_IF

// Retrain with changed model or parameters
IF bResetModel THEN
	bResetModel := FALSE;
	FW_SafeRelease(ADR(ipClustererModel));
	eTrainedModelType := eClusteringType;
	// Reset return value
	hrTrain := S_OK;
END_IF

IF SUCCEEDED(hrTrain) AND ipSamplesTraining <> 0 AND ipClustererModel = 0 THEN
	
	// Create the model
	CASE eClusteringType OF
		
		E_ClusteringType.KMPP:
			hrTrain := F_VN_CreateKmppModelExp(
							ipMlModel			:=	ipClustererModel,
							eKmppType			:=	TCVN_PC_CLUSTERER,
							nK					:=	stParams.nKmppK,
							bDoublePrecision	:=	stParams.bKmppDoublePrecision,
							nMaxIterations		:=	stParams.nKmppMaxiterations,
							fEpsilon			:=	stParams.fKmppEpsilon,
							hrPrev				:=	hrTrain);

		E_ClusteringType.LBG:
			hrTrain := F_VN_CreateLbgModelExp(
							ipMlModel			:=	ipClustererModel,
							eLbgType			:=	TCVN_PC_CLUSTERER,
							nMaxClusters		:=	stParams.nLbgMaxClusters,
							fMaxClusterRadius	:=	stParams.fLbgMaxClusterRadius,
							bSingleSplitSteps	:=	stParams.bLbgSingleSplitSteps,
							bDoublePrecision	:=	stParams.bLbgDoublePrecision,
							nMaxiterations		:=	stParams.nLbgMaxIterations,
							fEpsilon			:=	stParams.fLbgEpsilon,
							hrPrev				:=	hrTrain);

		E_ClusteringType.STA:
			hrTrain := F_VN_CreateStaModelExp2(
							ipMlModel           :=	ipClustererModel,
							eStaType            :=	TCVN_STA_CLUSTERER,
							fRho                :=	stParams.fStaRho,
							nNu                 :=	stParams.nStaNu,
							bDoublePrecision    :=	stParams.bStaDoublePrecision,
							fBetaSbm			:=	stParams.fStaBetaSbm, 
							nPhi				:=	stParams.nStaPhi, 
							nTau				:=	stParams.nStaTau, 
							hrPrev				:=	hrTrain); 
							
	END_CASE
	
	// Train model
	hrTrain := F_VN_TrainBatchClusters(
							ipClusterer	:=  ipClustererModel,
							ipSamples	:=  ipSamplesTraining,
							ipClusters	:=  0,
							hrPrev		:=  hrTrain);

END_IF

// Get test images
eCameraState := fbCameraTest.GetState();

IF eCameraState = TCVN_CS_ERROR THEN
	hrTest := fbCameraTest.Reset();

ELSIF eCameraState < TCVN_CS_ACQUIRING THEN
	hrTest := fbCameraTest.StartAcquisition();

// Camera streaming
ELSIF eCameraState = TCVN_CS_ACQUIRING THEN
	hrTest := fbCameraTest.GetCurrentImage(ipImageTest);

	// Check if new image was received
	IF SUCCEEDED(hrTest) AND ipImageTest <> 0 THEN

        IF ipClustererModel <> 0 AND ipFeatureScaling <> 0 THEN
			// Get features from sample image and scale 
			hrTest := F_ExtractFeatures(ipImageTest, ipSampleTest, hrTest);
			IF eClusteringType = E_ClusteringType.STA THEN
				hrTest := F_VN_FeatureScalingExp(ipSampleTest, ipFeatureScaling, ipSampleTest, 0.1, 0.9, hrTest);
			ELSE
				hrTest := F_VN_FeatureScaling(ipSampleTest, ipFeatureScaling, ipSampleTest, hrTest);
			END_IF
			
			// Get cluster result
			hrTest := F_VN_GetSampleClusterExp(ipClustererModel, ipSampleTest, nCluster, fNovelty, hrTest);
			
			// Check the degree of novelty and write result
			IF fNovelty <= 0.3 THEN
				sLabel := CONCAT('Cluster: ',DINT_TO_STRING(nCluster));
			ELSE
				sLabel := 'Cluster: Unknown';
			END_IF			
			hrTest := F_VN_PutTextExp(sLabel, ipImageTest, 30, 60, TCVN_FT_HERSHEY_PLAIN, 4, aGreen, 2, TCVN_LT_ANTIALIASED, FALSE, hrTest);
		END_IF
		
		// Display Image
		hrTest := F_VN_TransformIntoDisplayableImage(ipImageTest, ipImageResDisp, S_OK);
	END_IF
END_IF
