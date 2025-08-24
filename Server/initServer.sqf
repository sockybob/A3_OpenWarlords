#include "..\defines.hpp"

["Server initialization started"] call OWL_fnc_log;

call compileFinal preprocessFileLineNumbers "Server\initFunctionsServer.sqf";
call compileFinal preprocessFileLineNumbers "Server\initSectorsServer.sqf";

// Removing playable units in SP game
if (!isMultiplayer) then {
	waitUntil { !isNull player };
	{
		if (player != _x) then { deleteVehicle _x; };
	} forEach switchableUnits;
};

OWL_startingFunds = (["StartingFunds"] call BIS_fnc_getParamValue);
OWL_useVanillaIncomeCalculation = (["IncomeCalculation"] call BIS_fnc_getParamValue) == 1;
OWL_saveWarlordFunds = (["SaveFunds"] call BIS_fnc_getParamValue) == 1;

// [ [owner ID, player entity, side, funds], ... ]
OWL_allWarlordsData = [];

OWL_ownerToDataIndexMap = createHashMap;

// [ UID: [disconnectionTime, side, funds], ... ]
OWL_persistentWarlordsData = createHashMap;

// See https://feedback.bistudio.com/T123355 to understand why we use call instead of directly assigning code to the event handlers
OWL_EH_onPlayerConnected = {
	params ["_dpId", "_uid", "_name", "_jip", "_owner", "_dpIdStr"];
	["PlayerConnected EH: " + str _this] call OWL_fnc_log;
	
	// See https://community.bistudio.com/wiki/Arma_3:_Mission_Event_Handlers#PlayerConnected
	// Without isDedicated check it will also trigger for host in player hosted game
	if (_owner == 2 && {isDedicated}) exitWith {
		["PlayerConnected EH fired against dedicated server, ignoring. Params: " + str _this] call OWL_fnc_log;
	};
};

OWL_EH_onPlayerDisconnected = {
	params ["_dpId", "_uid", "_name", "_jip", "_owner", "_dpIdStr"];
	["PlayerDisconnected EH: " + str _this] call OWL_fnc_log;

	[_owner, _uid] call OWL_fnc_handlePlayerDisconnect;
};

OWL_EH_onEntityRespawned = {
	params ["_newEntity", "_oldEntity"];
	["EntityRespawned EH: " + str _this] call OWL_fnc_log;
	
	if (!isPlayer _newEntity) exitWith { ["Respawned entity is not a player"] call OWL_fnc_log; };
	
	private _owner = owner _newEntity;
	private _warlordInfo = [_owner] call OWL_fnc_getWarlordDataByOwnerId;
	if (!WARLORD_DATA_IS_NULL(_warlordInfo)) then {
		SET_WARLORD_PLAYER(_warlordInfo, _newEntity);
	};
};

addMissionEventHandler ["EntityRespawned", { _this call OWL_EH_onEntityRespawned; }];
if (isMultiplayer) then {
	addMissionEventHandler ["PlayerDisconnected", { _this call OWL_EH_onPlayerDisconnected; }];
	addMissionEventHandler ["PlayerConnected", { _this call OWL_EH_onPlayerConnected; }];
};

missionNamespace setVariable ["OWL_serverInitialized", true, true];
["Server initialization finished"] call OWL_fnc_log;
