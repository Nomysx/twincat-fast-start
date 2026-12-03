// Returns color based on ISO/IEC code quality grade (0-4 scale)
// Grade A (4.0) / B (3.0-3.9) = Green (Pass)
// Grade C (2.0-2.9) = Light Blue (Marginal)
// Grade D (1.0-1.9) = Orange (Deficient)
// Grade F (0.0-0.9) = Red (Fail)
FUNCTION F_GetGradeColor : TcVnArray4_LREAL
VAR_INPUT
	fGrade : REAL; // Grade value (0.0-4.0 per ISO/IEC 15415/15416)
END_VAR
VAR CONSTANT
	aColorGreen		: TcVnArray4_LREAL := [0, 255, 0];		// Pass quality
	aColorLightBlue	: TcVnArray4_LREAL := [0, 165, 255];	// Marginal quality
	aColorOrange	: TcVnArray4_LREAL := [255, 165, 0];	// Deficient quality
	aColorRed		: TcVnArray4_LREAL := [255, 0, 0];		// Fail quality
END_VAR

// ---- Implementation ----

// Handle out-of-range values
IF fGrade < 0.0 THEN
	F_GetGradeColor := aColorRed; // Invalid values treated as fail
	RETURN;
ELSIF fGrade > 4.0 THEN
	F_GetGradeColor := aColorGreen; // Values > 4 treated as excellent
	RETURN;
END_IF

// Map grade to color based on ISO/IEC quality levels
IF fGrade >= 3.0 THEN		// Grade A (4.0) or B (3.0-3.9)
	F_GetGradeColor := aColorGreen;
ELSIF fGrade >= 2.0 THEN	// Grade C (2.0-2.9)
	F_GetGradeColor := aColorLightBlue;
ELSIF fGrade >= 1.0 THEN	// Grade D (1.0-1.9)
	F_GetGradeColor := aColorOrange;
ELSE						// Grade F (0.0-0.9)
	F_GetGradeColor := aColorRed;
END_IF
