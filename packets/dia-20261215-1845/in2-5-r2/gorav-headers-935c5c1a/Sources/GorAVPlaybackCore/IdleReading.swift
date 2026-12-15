// G4 (arch-195l, dispatch L6) follow-up: `idle-active` names the state it reports.
//
// The flag says whether the player is idle - nothing loaded. Its false side therefore means
// "something is loaded", which is a fact, not an absence, and NOT the same claim as "playing":
// a paused file is loaded and not playing. A case named `playing` here would assert something
// the flag never said. Pure Swift, Linux-tested.

