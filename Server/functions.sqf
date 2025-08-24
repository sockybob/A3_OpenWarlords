#include "..\defines.hpp"

OWL_fnc_changeSectorSide = {
	params ["_sectorID", "_newSide"];
	
	private _sector = OWL_allSectors # _sectorID;
	_sector setVariable ["OWL_sectorSide", _newSide];
	[_sectorID, _newSide] remoteExec ["OWL_fnc_updateSectorSide", 0];
};

OWL_fnc_initNewPlayer = {
	params ["_owner", "_uid", "_player"];
	
	private _newPlayerInitialized = false;
	private _side = side group _player;
	
	if ( !(_side in OWL_playableSides) ) exitWith {
		[format ["Could not initialize new player (%1) because their side (%2) is not in playable sides", name _player, _side]] call OWL_fnc_log;
		false
	};
	
	// Forcing the code to run in unscheduled to avoid race condition errors
	isNil {
		// Exit if player data already exists for the given owner
		if (_owner in OWL_ownerToDataIndexMap) exitWith { [format ["Data already exists for the given owner ID (%1)", _owner]] call OWL_fnc_log; };
		
		// Creating new player data
		private _newData = [];
		SET_WARLORD_OWNER_ID(_newData, _owner);
		SET_WARLORD_PLAYER(_newData, _player);
		SET_WARLORD_SIDE(_newData, _side);
		private _takenFunds = OWL_startingFunds;
		
		// Loading up persistent data save
		if (OWL_saveWarlordFunds) then {
			private _persistentWarlordData = OWL_persistentWarlordsData get _uid;
			if (!isNil "_persistentWarlordData") then {
				_persistentWarlordData params ["_disconnectionTime", "_previousSide", "_savedFunds"];
				if (_side == _previousSide) then {
					_takenFunds = _savedFunds;
					[format ["Loaded saved player data of %1", name _player]] call OWL_fnc_log;
				}
				else {
					[format ["Deleted previous saved player data of %1", name _player]] call OWL_fnc_log;
				};
				OWL_persistentWarlordsData deleteAt _uid;
			};
		};
		
		SET_WARLORD_FUNDS(_newData, _takenFunds);
		
		private _index = OWL_allWarlordsData pushBack _newData;
		OWL_ownerToDataIndexMap set [_owner, _index];
		_newPlayerInitialized = true;
	};
	_newPlayerInitialized
};


OWL_fnc_handlePlayerDisconnect = {
	// Params:
	// 0: ownerID - number
	// 1: UID - string (optional, add it only if you want to create a persistent save for data of the deinitialized warlord) 
	params ["_owner", ["_uid", "", [""]]];
	
	// Forcing the code to run in unscheduled to avoid edge cases
	isNil {
		private _dataArrIndex = OWL_ownerToDataIndexMap get _owner;
		
		if (!isNil "_dataArrIndex") then {
			OWL_ownerToDataIndexMap deleteAt _owner;
			
			if (OWL_saveWarlordFunds && {_uid != ""}) then {
				private _warlordData = OWL_allWarlordsData # _dataArrIndex;
				[format ["Saving warlord data of %1", name GET_WARLORD_PLAYER(_warlordData)]] call OWL_fnc_log;
				private _funds = GET_WARLORD_FUNDS(_warlordData);
				if (_funds > 0) then {
					// Create persistent warlord data
					private _persistentWarlordData = [time, GET_WARLORD_SIDE(_warlordData), _funds];
					// Save it to hashmap
					OWL_persistentWarlordsData set [_uid, _persistentWarlordData];
				};
			};

			private _newArray = +OWL_allWarlordsData;
			_newArray deleteAt _dataArrIndex;
			OWL_allWarlordsData = _newArray;
			
			// Update indexes of affected array elements in hashmap
			for "_i" from _dataArrIndex to (count OWL_allWarlordsData - 1) do {
				OWL_ownerToDataIndexMap set [OWL_allWarlordsData # _i # 0, _i];
			};
		};
	};
};

OWL_fnc_getWarlordDataByOwnerId = {
	params ["_ownerID"];
	
	private _return = [];
	// Forcing the code to run in unscheduled to avoid race condition errors
	isNil {
		private _dataArrIndex = OWL_ownerToDataIndexMap get _ownerID;
		if (!isNil "_dataArrIndex") then {
			_return = OWL_allWarlordsData # _dataArrIndex;
		};
	};
	_return
};

OWL_fnc_ownerIsValidPlayer = {
	params ["_ownerID"];

	_ownerID in OWL_ownerToDataIndexMap
};

OWL_fnc_kickPlayer = {
	params ["_uid", ["_reason", "", [""]]];
	
	private _kicked = false;
	private _name = "";
	
	private _playerUserInfo = [];
	{
		private _userInfo = getUserInfo _x;
		if (_userInfo#2 isEqualTo _uid) then {
			_playerUserInfo = _userInfo;
			break;
		};
	} forEach allUsers;
	
	if (count _playerUserInfo > 0) then {
		_name = _playerUserInfo # 3;
	};
	
	if (_name == "") then { _name = format ["(UID: %1)", _uid]; };
	if (_reason == "") then { _reason = "no reason provided"; };
	
	[format ["Kicking out %1 (%2)", _name, _reason]] call OWL_fnc_log;
	
	if (isMultiplayer) then {
		_kicked = serverCommand format ["#kick ""%1""", _uid];
	};
	_kicked
};

OWL_fnc_initClientServer = {
	private _owner = remoteExecutedOwner;
	
	private _clientUserInfo = [];
	{
		private _userInfo = getUserInfo _x;
		if (_userInfo#1 == _owner) then {
			_clientUserInfo = _userInfo;
			break;
		};
	} forEach allUsers;
	
	if (count _clientUserInfo == 0) exitWith {
		[format ["Failed to retrieve client's info [Owner ID: %1]", _owner]] call OWL_fnc_log;
		[false] remoteExecCall ["OWL_fnc_warlordInitCallback", _owner];
	};
	
	private _uid = _clientUserInfo # 2;
	private _player = _clientUserInfo # 10;
	
	if (isNull _player) exitWith {
		[format ["Player entity of client is null. UserInfo: %1", _clientUserInfo]] call OWL_fnc_log;
		[false] remoteExecCall ["OWL_fnc_warlordInitCallback", _owner];
	};
	
	private _side = side group _player;
	
	if (isNull group _player || {_side == sideUnknown}) exitWith {
		[format ["Could not determine the player side. UserInfo: %1", _clientUserInfo]] call OWL_fnc_log;
		[false] remoteExecCall ["OWL_fnc_warlordInitCallback", _owner];
	};
	
	private _handshakeIsValid = false;
	private _initializedAsWarlord = false;
	
	if (_side in OWL_playableSides) then {
		_initializedAsWarlord = [_owner, _uid, _player] call OWL_fnc_initNewPlayer;
		_handshakeIsValid = _initializedAsWarlord;
		if (!_initializedAsWarlord) then {
			[format ["Could not initialize new warlord. UserInfo: %1", _clientUserInfo]] call OWL_fnc_log;
			if (_owner >= 3) then { [_uid, "Failed handshake"] call OWL_fnc_kickPlayer; };
		};
	}
	else {
		_handshakeIsValid = true;
	};
	
	if (!_handshakeIsValid) exitWith { [false] remoteExecCall ["OWL_fnc_warlordInitCallback", _owner]; };
	
	isNil {
		private _jipData = [];
		
		// Gathering data about sectors
		private _sectorsData = [];
		{
			_sectorsData pushBack [
				_x getVariable "OWL_sectorSide"
			];
		} forEach OWL_allSectors;
		_jipData pushBack _sectorsData;
		
		// Gathering data about sides (targeted sector)
		private _publicSidesData = [];
		{
			private _sideInfo = OWL_competingSidesInfo get _side;
			_publicSidesData pushBack [
				_sideInfo get "OWL_targetedSector"
			];
		} forEach OWL_competingSides;
		_jipData pushBack _publicSidesData;
		
		if (_initializedAsWarlord) then {
			// Gathering side specific data
			private _sideSpecificData = [];
			
			private _sideInfo = OWL_competingSidesInfo get _side;
			
			private _scanStartTime = _sideInfo get "OWL_scanStartTime";
			if (_scanStartTime != -1) then {
				_sideSpecificData pushBack [_scanStartTime, _sideInfo get "OWL_scanDuration"];
			}
			else {
				_sideSpecificData pushBack [_scanStartTime];
			};
			
			private _votingStartTime = _sideInfo get "OWL_votingStartTime";
			if (_votingStartTime != -1) then {
				_sideSpecificData pushBack [_votingStartTime, _sideInfo get "OWL_sectorVotes"];
			}
			else {
				_sideSpecificData pushBack [_votingStartTime];
			};
			
			_jipData pushBack _sideSpecificData;
			
			// Gathering player specific data
			private _warlordInfo = [_owner] call OWL_fnc_getWarlordDataByOwnerId;
			_jipData pushBack [GET_WARLORD_FUNDS(_warlordInfo)];
		};
		
		// We ended up with
		// _jipData = [ [sectors data], [public data about each side], [side specific data: [scan start, scan duration], [voting start, [votes for each sector]]], [player specific data] ]
		[_handshakeIsValid, _jipData] remoteExecCall ["OWL_fnc_warlordInitCallback", _owner];
	};
};
