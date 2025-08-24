#include "..\defines.hpp"

["Client initialization started"] call OWL_fnc_log;

call compileFinal preprocessFileLineNumbers "Client\functions.sqf";

waitUntil { missionNamespace getVariable ["OWL_serverInitialized", false] };
waitUntil { !isNull player };
waitUntil { isPlayer player };
waitUntil { local player };

OWL_isOfValidFaction = playerSide in OWL_playableSides;

switch (playerSide) do {
	case WEST: {
		OWL_sectorIcon = "\A3\ui_f\data\map\markers\nato\b_installation.paa";
		OWL_sectorIconMarker = "b_installation";
		OWL_baseIcon = "\A3\ui_f\data\map\markers\nato\b_hq.paa";
		OWL_baseIconMarker = "b_hq";
	};
	case EAST: {
		OWL_sectorIcon = "\A3\ui_f\data\map\markers\nato\o_installation.paa";
		OWL_sectorIconMarker = "o_installation";
		OWL_baseIcon = "\A3\ui_f\data\map\markers\nato\o_hq.paa";
		OWL_baseIconMarker = "o_hq";
	};
	default {
		OWL_sectorIcon = "\A3\ui_f\data\map\markers\nato\n_installation.paa";
		OWL_sectorIconMarker = "n_installation";
		OWL_baseIcon = "\A3\ui_f\data\map\markers\nato\n_hq.paa";
		OWL_baseIconMarker = "n_hq";
	};
};

{
	private _sectorName = _x getVariable ["OWL_sectorParam_name", ""];
	if ( _sectorName == "" || { _x getVariable ["OWL_sectorParam_useLocationName", false] } ) then {
		if (_x in OWL_mainBases) then {
			switch ([CIVILIAN, OWL_competingSides#0, OWL_competingSides#1, OWL_defendingSide] # (_x getVariable ["OWL_sectorParam_side", 0])) do {
				case WEST: { _sectorName = localize "STR_A3_WL_default_base_blufor"; };
				case EAST: { _sectorName = localize "STR_A3_WL_default_base_opfor"; };
				case RESISTANCE: { _sectorName = "INDEPENDENT Base"; };
				default { _sectorName = format ["%1 Base", _x getVariable "OWL_sectorParam_side"]; };
			};
		}
		else {
			_sectorName = _x call OWL_fnc_sectorLocationName;
		};
	}
	else {
		if (isLocalized _sectorName) then {
			_sectorName = localize _sectorName;
		};
	};
	
	_x setVariable ["OWL_sectorName", _sectorName];
	
	private _sectorArea = _x getVariable "OWL_sectorArea";
	private _sectorIsRectangle = _sectorArea # 4;
	private _markerColor = "ColorUNKNOWN";
	private _sectorMarkers = [];
	
	private _markerIcon = format ["OWL_sectorMarkerIcon_%1", _forEachIndex];
	createMarkerLocal [_markerIcon, _sectorArea#0];
	_markerIcon setMarkerTypeLocal ([OWL_sectorIconMarker, OWL_baseIconMarker] select (_x in OWL_mainBases));
	_markerIcon setMarkerSizeLocal [1, 1];
	_markerIcon setMarkerColorLocal _markerColor;
	_markerIcon setMarkerAlphaLocal 1;
	_sectorMarkers pushBack _markerIcon;
	
	private _markerBorderLine = format ["OWL_sectorMarkerBorderLine_%1", _forEachIndex];
	createMarkerLocal [_markerBorderLine, _sectorArea#0];
	_markerBorderLine setMarkerShapeLocal (["ELLIPSE", "RECTANGLE"] select _sectorIsRectangle);
	_markerBorderLine setMarkerBrushLocal "Border";
	_markerBorderLine setMarkerSizeLocal [_sectorArea#1, _sectorArea#2];
	_markerBorderLine setMarkerColorLocal _markerColor;
	_markerBorderLine setMarkerAlphaLocal 1;
	_sectorMarkers pushBack _markerBorderLine;
	
	private _borderSize = (_x getVariable "OWL_sectorParam_borderSize");
	private _halfBorderSize = _borderSize / 2;
	
	if (_sectorIsRectangle) then {
		for "_i" from 0 to 3 do {
			private ["_posX", "_posY"];
			
			if (_i % 2 == 0) then {
				_posX = (_sectorArea#0#0) + _halfBorderSize * (_i - 1);
				_posY = (_sectorArea#0#1) + ((_sectorArea#2) + _halfBorderSize) * (-_i + 1);
			}
			else {
				_posX = (_sectorArea#0#0) + ((_sectorArea#1) + _halfBorderSize) * (-_i + 2);
				_posY = (_sectorArea#0#1) + _halfBorderSize * (-_i + 2);
			};
			
			private _marker = format ["OWL_sectorMarkerOuterBorder_%1_%2", _i + 1, _forEachIndex];
			createMarkerLocal [_marker, [_posX, _posY]];
			
			_marker setMarkerSizeLocal [(_sectorArea # (_i % 2 + 1)) + _halfBorderSize, _halfBorderSize];
			_marker setMarkerDirLocal (90 * (_i % 2));
			_marker setMarkerColorLocal _markerColor;
			_marker setMarkerAlphaLocal 0.35;
			_marker setMarkerBrushLocal "Solid";
			_marker setMarkerShapeLocal "RECTANGLE";
			
			_sectorMarkers pushBack _marker;
		};
	}
	else {
		private _marker = format ["OWL_sectorMarkerOuterBorder_1_%1", _forEachIndex];
		createMarkerLocal [_marker, _sectorArea#0];
		
		_marker setMarkerSizeLocal [_sectorArea#1 + _borderSize, _sectorArea#2 + _borderSize];
		_marker setMarkerDirLocal (_sectorArea#3);
		_marker setMarkerColorLocal _markerColor;
		_marker setMarkerAlphaLocal 0.35;
		_marker setMarkerBrushLocal "Solid";
		_marker setMarkerShapeLocal "ELLIPSE";
		
		_sectorMarkers pushBack _marker;
	};
	
	_x setVariable ["OWL_sectorMarkers", _sectorMarkers];
	
} forEach OWL_allSectors;

waitUntil { !isNull (findDisplay 46) };
waitUntil { playerSide == side group player };

OWL_clientReady = false;
remoteExec ["OWL_fnc_initClientServer", 2];
waitUntil { OWL_clientReady };

if (!OWL_isOfValidFaction) exitWith {
	["Client initialization finished (non-playable faction)"] call OWL_fnc_log;
};

["Client initialization finished"] call OWL_fnc_log;
