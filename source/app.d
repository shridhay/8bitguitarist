/// Run with: 'dub'
/// You can run the Game Engine with dub -- "./assets/game.json"

import std.stdio;
import core.stdc.stdlib;
import sdl_abstraction, gameapplication;

/// Entry point to program
void main(string[] args){
	
	/**
	*	The reason I designed it this way is so a game player could hypothetically have more than one game instance 
	*	(more than one game.json file) and be able to run each game instance separately instead of having one that is 
	*	“hard-coded” into the game instead.
	*/

	if(args.length != 2){
		writeln("usage: dub -- \"./assets/game.json\"");
		exit(1);
	} else {
		writeln("Starting with args:\n", args);
	}

	/**
	Declare a new instance of the game application, and then call the "LoadGame" function on the "./assets/game.json" file.
	*/

	GameApplication app = GameApplication("D SDL Application", args);
	app.LoadGame(args[1]);
} 