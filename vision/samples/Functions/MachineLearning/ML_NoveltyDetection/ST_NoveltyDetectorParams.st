TYPE ST_NoveltyDetectorParams :
STRUCT
	nKmppK					:	UDINT 				:=	2;
	bKmppDoublePrecision	:	BOOL 				:=	FALSE;		// optional Exp parameter
	nKmppMaxIterations		:	UDINT				:=	10;			// optional Exp parameter
	fKmppEpsilon			:	LREAL				:=	0.001;		// optional Exp parameter
	nKnnK					:	UDINT 				:=	1;
	nLbgMaxClusters			:	UDINT				:=	5;
	fLbgMaxClusterRadius	:	LREAL				:=	1.0;
	bLbgSingleSplitSteps	:	BOOL				:=	TRUE;
	bLbgDoublePrecision		:	BOOL				:=	FALSE;		// optional Exp parameter
	nLbgMaxIterations		:	UDINT				:=	10;			// optional Exp parameter
	fLbgEpsilon				:	LREAL				:=	0.001;		// optional Exp parameter
	fStaRho	                :	LREAL				:=	0.73;
	nStaNu	                :	UDINT				:=	5;			// optional Exp parameter
	bStaDoublePrecision		:	BOOL				:=	TRUE;		// optional Exp parameter
	fStaBetaSbm				:	LREAL				:=	0.0;		// optional Exp parameter
	nStaPhi					:	UDINT				:=	1;			// optional Exp parameter
	nStaTau					:	UDINT				:=	100;		// optional Exp parameter	
	fSvmNu					:	LREAL				:=	0.4;		// 0.4 Apple or 0.5 Banane
	eSvmKernelType			:	ETcVnSvmKernelType	:=	ETcVnSvmKernelType.TCVN_SKT_RBF;
	fSvmGamma				:	LREAL				:=	0.000001;
	fSvmCoef0				:	LREAL				:=	0;
	fSvmDegree				:	LREAL				:=	0;
	nSvmMaxIterations		:	UDINT				:=	100000;		// optional Exp parameter
	fSvmEpsilon				:	LREAL				:=	0.0001;		// optional Exp parameter
END_STRUCT
END_TYPE
