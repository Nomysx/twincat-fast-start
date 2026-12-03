{attribute 'qualified_only'}
{attribute 'strict'}
TYPE ESvmRegressorType :
(
	EPS := TO_UDINT(ETcVnSvm.TCVN_SVM_EPS_REGRESSOR),
	NU := TO_UDINT(ETcVnSvm.TCVN_SVM_NU_REGRESSOR)
) UDINT;
END_TYPE
