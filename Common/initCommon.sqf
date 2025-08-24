#include "..\defines.hpp"

OWL_fnc_log = {
	private _msg = "[OWL] " + _this#0;
	if (OWL_devMode && hasInterface) then {
		systemChat _msg;
	};
	diag_log _msg;
};

if (isMultiplayer) then {
	OWL_fnc_syncedTime = compileFinal { serverTime };
}
else {
	OWL_fnc_syncedTime = compileFinal { time };
};

OWL_competingSides = [[WEST, EAST], [WEST, RESISTANCE], [EAST, RESISTANCE]] # (["Combatants"] call BIS_fnc_getParamValue);
OWL_defendingSide = [RESISTANCE, EAST, WEST, RESISTANCE] # (["Combatants"] call BIS_fnc_getParamValue);
OWL_defendingSidePlayable = (["defendingSidePlayable"] call BIS_fnc_getParamValue) == 1;

OWL_playableSides = +OWL_competingSides;
if (OWL_defendingSidePlayable) then { OWL_playableSides pushBack OWL_defendingSide; };
