#include "..\defines.hpp"

OWL_fnc_sectorLocationName = compileFinal preprocessFileLineNumbers "Client\sectorLocationName.sqf";

OWL_fnc_sideToMarkerColor = {
	switch (_this) do {
		case WEST:			{ "ColorWEST" };
		case EAST:			{ "ColorEAST" };
		case RESISTANCE:	{ "ColorGUER" };
		case CIVILIAN:		{ "ColorCIV" };
		case sideUnknown:	{ "ColorUNKNOWN" };
		default				{ "ColorBlack" };
	};
};

OWL_fnc_updateSectorSide = {
	if (isMultiplayer && {remoteExecutedOwner != 2}) exitWith {};
	params ["_sectorID", "_newSide"];
	
	private _sector = OWL_allSectors # _sectorID;
	_sector setVariable ["OWL_syncd_sectorSide", _newSide];
	
	private _markerColor = _newSide call OWL_fnc_sideToMarkerColor;
	{
		_x setMarkerColorLocal _markerColor;
	} forEach (_sector getVariable "OWL_sectorMarkers");
	
	titleText [format ["%1 captured the %2", _newSide, _sector getVariable "OWL_sectorName"], "PLAIN DOWN"];
};

OWL_fnc_warlordInitCallback = {
	if (isMultiplayer && {remoteExecutedOwner != 2}) exitWith {};
	if (OWL_clientReady) exitWith { ["OWL_fnc_warlordInitCallback was called twice?"] call OWL_fnc_log; };
	
	private _handshakeAccepted = _this#0;
	
	if (!_handshakeAccepted) exitWith {
		["Initialization of the player failed server side"] call OWL_fnc_log;
		endMission "[OWL] Initialization of the player failed server side";
		forceEnd;
	};
	
	isNil {
		private _jipData = _this#1;
		
		private _sectorsData = _jipData#0;
		
		{
			private _side = _sectorsData # _forEachIndex # 0;
			private _markerColor = _side call OWL_fnc_sideToMarkerColor;
			_x setVariable ["OWL_syncd_sectorSide", _side];
			
			{
				_x setMarkerColorLocal _markerColor;
			} forEach (_x getVariable "OWL_sectorMarkers");
		} forEach OWL_allSectors;
		
		OWL_myFunds = _jipData#3#0;
		
		OWL_clientReady = true;
		OWL_listenToREUpdates = true;
	};
};
