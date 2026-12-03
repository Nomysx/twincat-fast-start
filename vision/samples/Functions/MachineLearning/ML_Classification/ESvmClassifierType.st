{attribute 'qualified_only'}
{attribute 'strict'}
TYPE ESvmClassifierType :
(
	C := TO_UDINT(ETcVnSvm.TCVN_SVM_C_CLASSIFIER),
	NU := TO_UDINT(ETcVnSvm.TCVN_SVM_NU_CLASSIFIER)
) UDINT;
END_TYPE
