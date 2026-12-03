FUNCTION F_ExtractFeatures : HRESULT
VAR_INPUT
	ipImage		:	ITcVnImage;
	ipFeatures	:	REFERENCE TO ITcVnContainer;
	hrPrev		:	HRESULT;
END_VAR
VAR
	hr			:	HRESULT;
	aAverage	:	TcVnVector4_LREAL;
	aFeatures	:	ARRAY [0..2] OF LREAL;
END_VAR

// ---- Implementation ----

IF FAILED(hrPrev) THEN
	F_ExtractFeatures := hrPrev;
	RETURN;
END_IF

IF ipImage = 0 THEN
	F_ExtractFeatures := Tc2_System.E_HRESULTAdsErr.INVALIDPARM;
	RETURN;
END_IF

// Simple feature extraction example 
hr := F_VN_ImageAverage(ipImage, aAverage, hr);

aFeatures[0] := aAverage[0];
aFeatures[1] := aAverage[1];
aFeatures[2] := aAverage[2];

// Create a container with all features as a vector
hr := F_VN_CreateContainerFromArray(ADR(aFeatures), ipFeatures, ContainerType_Vector_LREAL, 3, hr);

F_ExtractFeatures := hr;
