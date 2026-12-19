/// @file:gameapplication.d
module gameapplication;
// Import D standard libraries
import std.stdio : File, toFile, readf, readfln, readln, writeln, writefln;
import std.string, std.ascii, std.random, std.conv, std.algorithm, std.json, std.file, std.math, std.array, std.zip, core.atomic, core.time;
import std.datetime;
import std.datetime.stopwatch : StopWatch, AutoStart;
// Third-party libraries
import bindbc.sdl;
import audioformats;
// Import our SDL Abstraction
import sdl_abstraction;   
import gameobject, resourcemanager, sound;

shared bool playback = false;
shared bool beatmaker = false;
shared bool freeplay = false;
shared bool looping = false;
shared bool singleplayer = false;
shared bool multiplayer = false;
shared ulong setlistIndex = 0;
shared ulong playeronescore = 0;
shared ulong playertwoscore = 0;

/// AppState struct contains the ResourceManager.
struct AppState {
    ResourceManager* mManager = new ResourceManager;
}

struct GameApplication {
    string[] mArgs;	
    string[] setlist;
    SDL_Window* mWindow = null;
    SDL_Renderer* mRenderer = null;
    SDL_Surface* mSurface = null;
    SDL_Texture* mTexture = null;
    SDL_FRect mRectangle;
    bool mGameIsRunning = true;
    AudioStream inputwav;
    Sound song;
    StopWatch stopwatch;
    ulong songlength, songstart;
    string songsfilepath, filepath, wavfilepath, jsonfilepath, songname, wavsongname;
    GreenNote*[] PlayerOneGreenNotes, PlayerTwoGreenNotes;
    RedNote*[] PlayerOneRedNotes, PlayerTwoRedNotes;
    YellowNote*[] PlayerOneYellowNotes, PlayerTwoYellowNotes;
    BlueNote*[] PlayerOneBlueNotes, PlayerTwoBlueNotes;
    OrangeNote*[] PlayerOneOrangeNotes, PlayerTwoOrangeNotes;
    // SingleStrumbar* singlestrumbar;
    // DoubleStrumbar* doublestrumbar;
    ulong[] greenchannel, redchannel, yellowchannel, bluechannel, orangechannel;
    ulong[] PlayerOneGreenNoteList, PlayerOneRedNoteList, PlayerOneYellowNoteList, PlayerOneBlueNoteList, PlayerOneOrangeNoteList;
    ulong[] PlayerTwoGreenNoteList, PlayerTwoRedNoteList, PlayerTwoYellowNoteList, PlayerTwoBlueNoteList, PlayerTwoOrangeNoteList;
    bool[] PlayerOneGreenNotesAlive, PlayerOneRedNotesAlive, PlayerOneYellowNotesAlive, PlayerOneBlueNotesAlive, PlayerOneOrangeNotesAlive;
    bool[] PlayerTwoGreenNotesAlive, PlayerTwoRedNotesAlive, PlayerTwoYellowNotesAlive, PlayerTwoBlueNotesAlive, PlayerTwoOrangeNotesAlive;
    string greenopennote, redopennote, yellowopennote, blueopennote, orangeopennote;
    string greenclosednote, redclosednote, yellowclosednote, blueclosednote, orangeclosednote;
    string singleStrumbar, doubleStrumbar;

    AppState mAppState;
    ResourceManager* mManager;

    const int SCREEN_FPS = 60;
	const int SCREEN_TICK_PER_FRAME = 1000 / SCREEN_FPS;

    // Constructor
    // https://github.com/MikeShah/BuildingGameEngines/blob/559313b1ecca98209ebbd01303f27c31530bf4c3/dlang/04_sdl/sdl3/dub_examples/graphics_examples/10_sdl_water/source/app.d#L46

    this(string title, string[] args){
        mArgs = args;
        // Create an SDL window
        mWindow = SDL_CreateWindow(title.toStringz, 640, 480, SDL_WINDOW_ALWAYS_ON_TOP);

        // Create a hardware accelerated mRenderer
        mRenderer = SDL_CreateRenderer(mWindow, null);
        mManager = new ResourceManager;
    }

    // Destructor
    // https://github.com/MikeShah/BuildingGameEngines/blob/559313b1ecca98209ebbd01303f27c31530bf4c3/dlang/04_sdl/sdl3/dub_examples/graphics_examples/10_sdl_water/source/app.d#L46

    ~this(){
        
        // Destroy our renderer
        SDL_DestroyRenderer(mRenderer);
        // Destroy our window
        SDL_DestroyWindow(mWindow);

        SDL_DestroyTexture(mTexture);
    }

    ulong input(ulong low, ulong high, string[] strs){
        ulong n;
        bool success = false;
        ulong[char] map = ['a' : 0, 's' : 1, 'd' : 2, 'f' : 3, 'g' : 4, 'h' : 1, 'j' : 2, 'k' : 3, 'l' : 4, 'z' : 0, 'x' : 1, 'c' : 2, 'v' : 3, 'b' : 4, 'n' : 1, 'm' : 2, ',' : 3, '.' : 4];
        writeln("Please Enter Your Selection: ");
        while(true){
            string line = readln().strip();
            success = false;    
            if((line.length > 0) && (line[0] in map)){
                success = true;
                foreach(char c ; line){
                    if (c !in map){
                        success = false;
                    } 
                }
                if (success){
                    n = 0;
                    ulong offset = 1;
                    foreach_reverse(char c ; line){
                        n = n + (offset * map[c]);
                        offset = offset * 5;
                    }
                    if ((n >= low) && (n < high)){
                        return n;
                    }
                }
            } else if ((line.length > 0) && (isDigit(line[0]))){
                success = true;
                foreach(char c ; line){
                    if (!isDigit(c)){
                        success = false;
                    } 
                }
                if (success){
                    n = to!ulong(line);
                    if ((n >= low) && (n < high)){
                        return n;
                    }
                }
            }     
            writeln("Invalid Selection, Please Enter a Valid Selection: ");
            foreach(num, elem ; strs){
                writeln(to!string(num + 1) ~ ") " ~ elem);
            }   
        }
    }

    void LoadGame(string filename){

        // Read in a file from arguments
        File myFile = File(filename, "r");
        
        // Grab all of the json data
        // Effectively we are concatentating everything togtether
        auto jsonFileContents = myFile.byLine.joiner("\n");

        // Parse our full result
        JSONValue json = parseJSON(jsonFileContents);

        // Key step here, is to convert the game data into an 'array'.
        // This can be much easier to parse.

        JSONValue[] songlist = json["setlist"].array;

        foreach(song ; songlist){
            setlist ~= song.str;
        }

        JSONValue[] data = json["gameData"].array;

        string[][] mStringCollection;
        foreach(row ; data){
            string[] stringz;
            foreach(idx, entry; row.array){
                    stringz ~= entry.to!string[1 .. $-1];
            }
            mStringCollection ~= stringz;
        }

        int idx = 0;
        ulong n;
        while (idx < mStringCollection.length){
            switch(idx){
                case 0:
                    foreach(num, elem ; mStringCollection[idx]){
                        writeln(to!string(num + 1) ~ ") " ~ elem);
                    }
                    n = input(1, 3, mStringCollection[idx]);  
                    switch(n){
                        case 1:
                            writeln("You Selected Single Player.");
                            singleplayer = true;
                            break;
                        case 2:
                            writeln("You Selected Multiplayer.");
                            multiplayer = true;
                            break;
                        default:
                            break;
                    }
                    break;
                case 1:
                    foreach(num, elem ; mStringCollection[idx]){
                        writeln(to!string(num + 1) ~ ") " ~ elem);
                    }
                    n = input(1, 5, mStringCollection[idx]);
                    switch(n){
                        case 1:
                            writeln("You Selected Playback.");
                            playback = true;
                            break;
                        case 2:
                            writeln("You Selected Beatmaker.");
                            beatmaker = true;
                            break;
                        case 3:
                            writeln("You Selected Freeplay.");
                            freeplay = true;
                            break;
                        case 4:
                            writeln("You Selected Looping.");
                            looping = true;
                            break;
                        default:
                            break;
                    }
                    break;
                case 2:
                    foreach(num, elem ; mStringCollection[idx]){
                        writeln(to!string(num + 1) ~ ") " ~ elem);
                    }
                    n = input(1, setlist.length + 1, mStringCollection[idx]);    
                    setlistIndex = n - 1;
                    writeln("You Selected: " ~ setlist[setlistIndex] ~ ".");
                    break;
                default:
                    break;
            }   
            idx++;
        }

        // if (multiplayer){
        //     doublestrumbar = new DoubleStrumbar(mRenderer, mManager.LoadImageResource(doubleStrumbar), 32, 400, 400, 36);
        // } else {
        //     singlestrumbar = new SingleStrumbar(mRenderer, mManager.LoadImageResource(singleStrumbar), 32, 400, 180, 36);
        // }
        
        songsfilepath = json["songsfilepath"].str;
        songname = setlist[setlistIndex];
        filepath = songsfilepath ~ songname ~ "/" ~ songname;
        jsonfilepath = filepath ~ ".json";
        wavfilepath = filepath ~ ".wav";
        wavsongname = songname ~ ".wav";
        
        song = Sound(wavfilepath);
        inputwav.openFromFile(wavfilepath);
        float sampleRate = inputwav.getSamplerate();
        ulong lengthFrames = inputwav.getLengthInFrames();
        songlength = to!ulong(ceil(lengthFrames / (cast(double)sampleRate)) * 1000);

        blueclosednote = json["blueclosednote"].str;
        blueopennote = json["blueopennote"].str;
        greenclosednote = json["greenclosednote"].str;
        greenopennote = json["greenopennote"].str;
        orangeclosednote = json["orangeclosednote"].str;
        orangeopennote = json["orangeopennote"].str;
        redclosednote = json["redclosednote"].str;
        redopennote = json["redopennote"].str;
        yellowclosednote = json["yellowclosednote"].str;
        yellowopennote = json["yellowopennote"].str;
        singleStrumbar = json["singlestrumbar"].str;
        doubleStrumbar = json["doublestrumbar"].str;

        mManager.SaveImageResource(blueclosednote);
        mManager.SaveImageResource(blueopennote);
        mManager.SaveImageResource(greenclosednote);
        mManager.SaveImageResource(greenopennote);
        mManager.SaveImageResource(orangeclosednote);
        mManager.SaveImageResource(orangeopennote);
        mManager.SaveImageResource(redclosednote);
        mManager.SaveImageResource(redopennote);
        mManager.SaveImageResource(yellowclosednote);
        mManager.SaveImageResource(yellowopennote);
        mManager.SaveImageResource(singleStrumbar);
        mManager.SaveImageResource(doubleStrumbar);
        mManager.SaveAudioResource(songname, song.getAudioSpec(), song.getWaveData(), song.getWaveDataLength());

        // Read in a file from arguments
        File mySecondFile = File(jsonfilepath, "r");
        
        // Grab all of the json data
        // Effectively we are concatentating everything togtether
        auto jFileContents = mySecondFile.byLine.joiner("\n");

        // Parse our full result
        JSONValue j = parseJSON(jFileContents);

        mySecondFile.close();

        if (playback){
        
            foreach_reverse(JSONValue val ; j["green"].array){
                PlayerOneGreenNoteList ~= val.integer;
            }

            foreach_reverse(JSONValue val ; j["red"].array){
                PlayerOneRedNoteList ~= val.integer;
            }

            foreach_reverse(JSONValue val ; j["yellow"].array){
                PlayerOneYellowNoteList ~= val.integer;
            }

            foreach_reverse(JSONValue val ; j["blue"].array){
                PlayerOneBlueNoteList ~= val.integer;
            }

            foreach_reverse(JSONValue val ; j["orange"].array){
                PlayerOneOrangeNoteList ~= val.integer;
            }

            if(multiplayer){
                            
                foreach_reverse(JSONValue val ; j["green"].array){
                    PlayerTwoGreenNoteList ~= val.integer;
                }

                foreach_reverse(JSONValue val ; j["red"].array){
                    PlayerTwoRedNoteList ~= val.integer;
                }

                foreach_reverse(JSONValue val ; j["yellow"].array){
                    PlayerTwoYellowNoteList ~= val.integer;
                }

                foreach_reverse(JSONValue val ; j["blue"].array){
                    PlayerTwoBlueNoteList ~= val.integer;
                }

                foreach_reverse(JSONValue val ; j["orange"].array){
                    PlayerTwoOrangeNoteList ~= val.integer;
                }
            }

        } else if (beatmaker){

        } else if (freeplay) {

        } else if (looping){

        }

        song.ResumeSound();
        song.PlaySound(looping);
        stopwatch = StopWatch(AutoStart.no);
        stopwatch.start();
        songstart = SDL_GetTicks();
        RunLoop();
    }

    void writetodisk(){

        if (!beatmaker){
            return;
        }

        File myFile = File(jsonfilepath, "r");

        // Grab all of the json data
        // Effectively we are concatentating everything togtether
        auto jsonFileContents = myFile.byLine.joiner("\n");

        // Parse our full result
        JSONValue json = parseJSON(jsonFileContents);
        json["name"] = JSONValue(songname);
        json["filepath"] = JSONValue(jsonfilepath);
        json["length"] = JSONValue(songlength);
        json["green"] = JSONValue(greenchannel);
        json["red"] = JSONValue(redchannel);
        json["yellow"] = JSONValue(yellowchannel);
        json["blue"] = JSONValue(bluechannel);
        json["orange"] = JSONValue(orangechannel);
        write(jsonfilepath, toJSON(json, true));
        myFile.close();
    }

    // Handle input
    void Input(){
        SDL_Event event;
        // Start our event loop
        while(SDL_PollEvent(&event)){
            // Handle each specific event
            if(event.type == SDL_EVENT_QUIT){
                writeln("Exit event triggered (probably clicked 'x' at top of the window)");
                mGameIsRunning = false;
            } else if (event.type == SDL_EVENT_KEY_DOWN){
				switch(event.key.key){
					case SDLK_ESCAPE: 
                        writeln("Pressed escape key: Escape Button...");
						writeln("Exit event triggered (probably clicked 'x' at top of the window)");  
						mGameIsRunning = false; 
						break;
                    case SDLK_ENTER:
                        writeln("Player 1 Pressed enter key: Start Button...");
                        break;
					case SDLK_A: 
						writeln("Player 1 Pressed key A: Green..."); 
                        if (playback){
                            for(size_t i = 0; i < PlayerOneGreenNotes.length; ++i){
                                if (PlayerOneGreenNotesAlive[i]){
                                    if(abs(PlayerOneGreenNotes[i].getY() - 460) <= 10){
                                        PlayerOneGreenNotesAlive[i] = false;
                                        core.atomic.atomicOp!"+="(playeronescore, 10);
                                    }
                                } 
                            }
                        } else if (beatmaker){
                            ulong timestamp = stopwatch.peek.total!"msecs";
                            greenchannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                            PlayerOneGreenNotes ~= new GreenNote(mRenderer, mManager.LoadImageResource(greenclosednote), 16, 460, 32, 32);
                            PlayerOneGreenNotesAlive ~= true;
                        } else {
                            PlayerOneGreenNotes ~= new GreenNote(mRenderer, mManager.LoadImageResource(greenclosednote), 16, 460, 32, 32);
                            PlayerOneGreenNotesAlive ~= true;
                        }
						break;
					case SDLK_S: 
						writeln("Player 1 Pressed key S: Red..."); 
                        if(playback){
                            for(size_t i = 0; i < PlayerOneRedNotes.length; ++i){
                                if (PlayerOneRedNotesAlive[i]){
                                    if(abs(PlayerOneRedNotes[i].getY() - 460) <= 10){
                                        PlayerOneRedNotesAlive[i] = false;
                                        core.atomic.atomicOp!"+="(playeronescore, 10);
                                    }
                                } 
                            }
                        } else if (beatmaker){
                            ulong timestamp = stopwatch.peek.total!"msecs";
                            redchannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                            PlayerOneRedNotes ~= new RedNote(mRenderer, mManager.LoadImageResource(redclosednote), 64, 460, 32, 32);
                            PlayerOneRedNotesAlive ~= true;
                        } else {
                            PlayerOneRedNotes ~= new RedNote(mRenderer, mManager.LoadImageResource(redclosednote), 64, 460, 32, 32);
                            PlayerOneRedNotesAlive ~= true;
                        }
						break;
                    case SDLK_D: 
						writeln("Player 1 Pressed key D: Yellow...");
                        if(playback){
                            for(size_t i = 0; i < PlayerOneYellowNotes.length; ++i){
                                if (PlayerOneYellowNotesAlive[i]){
                                    if(abs(PlayerOneYellowNotes[i].getY() - 460) <= 10){
                                        PlayerOneYellowNotesAlive[i] = false;
                                        core.atomic.atomicOp!"+="(playeronescore, 10);
                                    }
                                } 
                            }
                        } else if (beatmaker){
                            ulong timestamp = stopwatch.peek.total!"msecs";
                            yellowchannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                            PlayerOneYellowNotes ~= new YellowNote(mRenderer, mManager.LoadImageResource(yellowclosednote), 112, 460, 32, 32);
                            PlayerOneYellowNotesAlive ~= true;
                        } else {
                            PlayerOneYellowNotes ~= new YellowNote(mRenderer, mManager.LoadImageResource(yellowclosednote), 112, 460, 32, 32);
                            PlayerOneYellowNotesAlive ~= true;
                        }
						break;
					case SDLK_F: 
						writeln("Player 1 Pressed key F: Blue..."); 
                        if(playback){
                            for(size_t i = 0; i < PlayerOneBlueNotes.length; ++i){
                                if (PlayerOneBlueNotesAlive[i]){
                                    if(abs(PlayerOneBlueNotes[i].getY() - 460) <= 10){
                                        PlayerOneBlueNotesAlive[i] = false;
                                        core.atomic.atomicOp!"+="(playeronescore, 10);
                                    }
                                } 
                            }
                        } else if (beatmaker){
                            ulong timestamp = stopwatch.peek.total!"msecs";
                            bluechannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                            PlayerOneBlueNotes ~= new BlueNote(mRenderer, mManager.LoadImageResource(blueclosednote), 160, 460, 32, 32);
                            PlayerOneBlueNotesAlive ~= true;
                        } else {
                            PlayerOneBlueNotes ~= new BlueNote(mRenderer, mManager.LoadImageResource(blueclosednote), 160, 460, 32, 32);
                            PlayerOneBlueNotesAlive ~= true;
                        }
						break;
                    case SDLK_G:
                        writeln("Player 1 Pressed key G: Orange...");
                        if(playback){
                            for(size_t i = 0; i < PlayerOneOrangeNotes.length; ++i){
                                if (PlayerOneOrangeNotesAlive[i]){
                                    if(abs(PlayerOneOrangeNotes[i].getY() - 460) <= 10){
                                        PlayerOneOrangeNotesAlive[i] = false;
                                        core.atomic.atomicOp!"+="(playeronescore, 10);
                                    }
                                } 
                            }
                        } else if (beatmaker){
                            ulong timestamp = stopwatch.peek.total!"msecs";
                            orangechannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                            PlayerOneOrangeNotes ~= new OrangeNote(mRenderer, mManager.LoadImageResource(orangeclosednote), 208, 460, 32, 32);
                            PlayerOneOrangeNotesAlive ~= true;
                        } else {
                            PlayerOneOrangeNotes ~= new OrangeNote(mRenderer, mManager.LoadImageResource(orangeclosednote), 208, 460, 32, 32);
                            PlayerOneOrangeNotesAlive ~= true;
                        }
                        break;
                    case SDLK_H:
                    	writeln("Player 1 Pressed key H: Red..."); 
                        if(playback){
                            for(size_t i = 0; i < PlayerOneRedNotes.length; ++i){
                                if (PlayerOneRedNotesAlive[i]){
                                    if(abs(PlayerOneRedNotes[i].getY() - 460) <= 10){
                                        PlayerOneRedNotesAlive[i] = false;
                                        core.atomic.atomicOp!"+="(playeronescore, 10);
                                    }
                                } 
                            }
                        } else if (beatmaker){
                            ulong timestamp = stopwatch.peek.total!"msecs";
                            redchannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                            PlayerOneRedNotes ~= new RedNote(mRenderer, mManager.LoadImageResource(redclosednote), 64, 460, 32, 32);
                            PlayerOneRedNotesAlive ~= true;
                        } else {
                            PlayerOneRedNotes ~= new RedNote(mRenderer, mManager.LoadImageResource(redclosednote), 64, 460, 32, 32);
                            PlayerOneRedNotesAlive ~= true;
                        }
						break;
					case SDLK_J: 
						writeln("Player 1 Pressed key J: Yellow...");
                        if(playback){
                            for(size_t i = 0; i < PlayerOneYellowNotes.length; ++i){
                                if (PlayerOneYellowNotesAlive[i]){
                                    if(abs(PlayerOneYellowNotes[i].getY() - 460) <= 10){
                                        PlayerOneYellowNotesAlive[i] = false;
                                        core.atomic.atomicOp!"+="(playeronescore, 10);
                                    }
                                } 
                            }
                        } else if (beatmaker){
                            ulong timestamp = stopwatch.peek.total!"msecs";
                            yellowchannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                            PlayerOneYellowNotes ~= new YellowNote(mRenderer, mManager.LoadImageResource(yellowclosednote), 112, 460, 32, 32);
                            PlayerOneYellowNotesAlive ~= true;
                        } else {
                            PlayerOneYellowNotes ~= new YellowNote(mRenderer, mManager.LoadImageResource(yellowclosednote), 112, 460, 32, 32);
                            PlayerOneYellowNotesAlive ~= true;
                        }
						break;
					case SDLK_K: 
						writeln("Player 1 Pressed key K: Blue..."); 
                        if(playback){
                            for(size_t i = 0; i < PlayerOneBlueNotes.length; ++i){
                                if (PlayerOneBlueNotesAlive[i]){
                                    if(abs(PlayerOneBlueNotes[i].getY() - 460) <= 10){
                                        PlayerOneBlueNotesAlive[i] = false;
                                        core.atomic.atomicOp!"+="(playeronescore, 10);
                                    }
                                } 
                            }
                        } else if (beatmaker){
                            ulong timestamp = stopwatch.peek.total!"msecs";
                            bluechannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                            PlayerOneBlueNotes ~= new BlueNote(mRenderer, mManager.LoadImageResource(blueclosednote), 160, 460, 32, 32);
                            PlayerOneBlueNotesAlive ~= true;
                        } else {
                            PlayerOneBlueNotes ~= new BlueNote(mRenderer, mManager.LoadImageResource(blueclosednote), 160, 460, 32, 32);
                            PlayerOneBlueNotesAlive ~= true;
                        }
						break;
                    case SDLK_L:
                        writeln("Player 1 Pressed key L: Orange...");
                        if(playback){
                            for(size_t i = 0; i < PlayerOneOrangeNotes.length; ++i){
                                if (PlayerOneOrangeNotesAlive[i]){
                                    if(abs(PlayerOneOrangeNotes[i].getY() - 460) <= 10){
                                        PlayerOneOrangeNotesAlive[i] = false;
                                        core.atomic.atomicOp!"+="(playeronescore, 10);
                                    }
                                } 
                            }
                        } else if (beatmaker){
                            ulong timestamp = stopwatch.peek.total!"msecs";
                            orangechannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                            PlayerOneOrangeNotes ~= new OrangeNote(mRenderer, mManager.LoadImageResource(orangeclosednote), 208, 460, 32, 32);
                            PlayerOneOrangeNotesAlive ~= true;
                        } else {
                            PlayerOneOrangeNotes ~= new OrangeNote(mRenderer, mManager.LoadImageResource(orangeclosednote), 208, 460, 32, 32);
                            PlayerOneOrangeNotesAlive ~= true;
                        }
                        break;
                    case SDLK_UP: 
						writeln("Player 1 or Player 2 Pressed up key: Strum Up...");
						break;
					case SDLK_DOWN:  
						writeln("Player 1 or Player 2 Pressed down key: Strum Down..."); 
						break;
                    case SDLK_SPACE: 
						writeln("Player 1 Pressed space key: Tilt..."); 
						break; 
                    case SDLK_Z: 
                        if (multiplayer){
                            writeln("Player 2 Pressed key Z: Green..."); 
                            if (playback){
                                for(size_t i = 0; i < PlayerTwoGreenNotes.length; ++i){
                                    if (PlayerTwoGreenNotesAlive[i]){
                                        if(abs(PlayerTwoGreenNotes[i].getY() - 460) <= 10){
                                            PlayerTwoGreenNotesAlive[i] = false;
                                            core.atomic.atomicOp!"+="(playertwoscore, 10);
                                        }
                                    } 
                                }
                            } else if (beatmaker){
                                ulong timestamp = stopwatch.peek.total!"msecs";
                                greenchannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                                greenchannel ~= stopwatch.peek.total!"msecs" - 7000;
                                PlayerTwoGreenNotes ~= new GreenNote(mRenderer, mManager.LoadImageResource(greenclosednote), 336, 460, 32, 32);
                                PlayerTwoGreenNotesAlive ~= true;
                            } else {
                                PlayerTwoGreenNotes ~= new GreenNote(mRenderer, mManager.LoadImageResource(greenclosednote), 336, 460, 32, 32);
                                PlayerTwoGreenNotesAlive ~= true;
                            }
                        } else {
                            writeln("In Singleplayer Mode. To Access This Key, Switch to Multiplayer.");
                        }
						break;
					case SDLK_X: 
                        if (multiplayer){
                            writeln("Player 2 Pressed key X: Red..."); 
                            if (playback){
                                for(size_t i = 0; i < PlayerTwoRedNotes.length; ++i){
                                    if (PlayerTwoRedNotesAlive[i]){
                                        if(abs(PlayerTwoRedNotes[i].getY() - 460) <= 10){
                                            PlayerTwoRedNotesAlive[i] = false;
                                            core.atomic.atomicOp!"+="(playertwoscore, 10);
                                        }
                                    } 
                                }
                            } else if (beatmaker){
                                ulong timestamp = stopwatch.peek.total!"msecs";
                                redchannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                                PlayerTwoRedNotes ~= new RedNote(mRenderer, mManager.LoadImageResource(redclosednote), 384, 460, 32, 32);
                                PlayerTwoRedNotesAlive ~= true;
                            } else {
                                PlayerTwoRedNotes ~= new RedNote(mRenderer, mManager.LoadImageResource(redclosednote), 384, 460, 32, 32);
                                PlayerTwoRedNotesAlive ~= true;
                            }
                        } else {
                            writeln("In Singleplayer Mode. To Access This Key, Switch to Multiplayer.");
                        }
						break;
					case SDLK_C: 
                        if (multiplayer){
                            writeln("Player 2 Pressed key C: Yellow...");
                            if (playback){
                                for(size_t i = 0; i < PlayerTwoYellowNotes.length; ++i){
                                    if (PlayerTwoYellowNotesAlive[i]){
                                        if(abs(PlayerTwoYellowNotes[i].getY() - 460) <= 10){
                                            PlayerTwoYellowNotesAlive[i] = false;
                                            core.atomic.atomicOp!"+="(playertwoscore, 10);
                                        }
                                    } 
                                }
                            } else if (beatmaker){
                                ulong timestamp = stopwatch.peek.total!"msecs";
                                yellowchannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                                PlayerTwoYellowNotes ~= new YellowNote(mRenderer, mManager.LoadImageResource(yellowclosednote), 432, 460, 32, 32);
                                PlayerTwoYellowNotesAlive ~= true;
                            } else {
                                PlayerTwoYellowNotes ~= new YellowNote(mRenderer, mManager.LoadImageResource(yellowclosednote), 432, 460, 32, 32);
                                PlayerTwoYellowNotesAlive ~= true;
                            }
                        } else {
                            writeln("In Singleplayer Mode. To Access This Key, Switch to Multiplayer.");
                        }
						break;
					case SDLK_V: 
                        if(multiplayer){
                            writeln("Player 2 Pressed key V: Blue..."); 
                            if(playback){
                                for(size_t i = 0; i < PlayerTwoBlueNotes.length; ++i){
                                    if (PlayerTwoBlueNotesAlive[i]){
                                        if(abs(PlayerTwoBlueNotes[i].getY() - 460) <= 10){
                                            PlayerTwoBlueNotesAlive[i] = false;
                                            core.atomic.atomicOp!"+="(playertwoscore, 10);
                                        }
                                    } 
                                }
                            } else if (beatmaker){
                                ulong timestamp = stopwatch.peek.total!"msecs";
                                bluechannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                                PlayerTwoBlueNotes ~= new BlueNote(mRenderer, mManager.LoadImageResource(blueclosednote), 480, 460, 32, 32);
                                PlayerTwoBlueNotesAlive ~= true;
                            } else {
                                PlayerTwoBlueNotes ~= new BlueNote(mRenderer, mManager.LoadImageResource(blueclosednote), 480, 460, 32, 32);
                                PlayerTwoBlueNotesAlive ~= true;
                            }
                        } else {
                            writeln("In Singleplayer Mode. To Access This Key, Switch to Multiplayer.");
                        }
						break;
                    case SDLK_B:
                        if(multiplayer){
                            writeln("Player 2 Pressed key B: Orange...");
                            if(playback){
                                for(size_t i = 0; i < PlayerTwoOrangeNotes.length; ++i){
                                    if (PlayerTwoOrangeNotesAlive[i]){
                                        if(abs(PlayerTwoOrangeNotes[i].getY() - 460) <= 10){
                                            PlayerTwoOrangeNotesAlive[i] = false;
                                            core.atomic.atomicOp!"+="(playertwoscore, 10);
                                        }
                                    } 
                                }
                            } else if (beatmaker){
                                ulong timestamp = stopwatch.peek.total!"msecs";
                                orangechannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                                PlayerTwoOrangeNotes ~= new OrangeNote(mRenderer, mManager.LoadImageResource(orangeclosednote), 528, 460, 32, 32);
                                PlayerTwoOrangeNotesAlive ~= true;
                            } else {
                                PlayerTwoOrangeNotes ~= new OrangeNote(mRenderer, mManager.LoadImageResource(orangeclosednote), 528, 460, 32, 32);
                                PlayerTwoOrangeNotesAlive ~= true;
                            }
                        } else {
                            writeln("In Singleplayer Mode. To Access This Key, Switch to Multiplayer.");
                        }
                        break;
                    case SDLK_N:
                        if (multiplayer){
                            writeln("Player 2 Pressed key N: Red..."); 
                            if (playback){
                                for(size_t i = 0; i < PlayerTwoRedNotes.length; ++i){
                                    if (PlayerTwoRedNotesAlive[i]){
                                        if(abs(PlayerTwoRedNotes[i].getY() - 460) <= 10){
                                            PlayerTwoRedNotesAlive[i] = false;
                                            core.atomic.atomicOp!"+="(playertwoscore, 10);
                                        }
                                    } 
                                }
                            } else if (beatmaker){
                                ulong timestamp = stopwatch.peek.total!"msecs";
                                redchannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                                PlayerTwoRedNotes ~= new RedNote(mRenderer, mManager.LoadImageResource(redclosednote), 384, 460, 32, 32);
                                PlayerTwoRedNotesAlive ~= true;
                            } else {
                                PlayerTwoRedNotes ~= new RedNote(mRenderer, mManager.LoadImageResource(redclosednote), 384, 460, 32, 32);
                                PlayerTwoRedNotesAlive ~= true;
                            }
                        } else {
                            writeln("In Singleplayer Mode. To Access This Key, Switch to Multiplayer.");
                        }
                        break;
                    case SDLK_M:
                        if(multiplayer){
                            writeln("Player 2 Pressed key M: Yellow...");
                            if (playback){
                                for(size_t i = 0; i < PlayerTwoYellowNotes.length; ++i){
                                    if (PlayerTwoYellowNotesAlive[i]){
                                        if(abs(PlayerTwoYellowNotes[i].getY() - 460) <= 10){
                                            PlayerTwoYellowNotesAlive[i] = false;
                                            core.atomic.atomicOp!"+="(playertwoscore, 10);
                                        }
                                    } 
                                }
                            } else if (beatmaker){
                                ulong timestamp = stopwatch.peek.total!"msecs";
                                yellowchannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                                PlayerTwoYellowNotes ~= new YellowNote(mRenderer, mManager.LoadImageResource(yellowclosednote), 432, 460, 32, 32);
                                PlayerTwoYellowNotesAlive ~= true;
                            } else {
                                PlayerTwoYellowNotes ~= new YellowNote(mRenderer, mManager.LoadImageResource(yellowclosednote), 432, 460, 32, 32);
                                PlayerTwoYellowNotesAlive ~= true;
                            }
                        } else {
                            writeln("In Singleplayer Mode. To Access This Key, Switch to Multiplayer.");
                        }
                        break;
                    case SDLK_COMMA:
                        if(multiplayer){
                            writeln("Player 2 Pressed comma key: Blue..."); 
                            if(playback){
                                for(size_t i = 0; i < PlayerTwoBlueNotes.length; ++i){
                                    if (PlayerTwoBlueNotesAlive[i]){
                                        if(abs(PlayerTwoBlueNotes[i].getY() - 460) <= 10){
                                            PlayerTwoBlueNotesAlive[i] = false;
                                            core.atomic.atomicOp!"+="(playeronescore, 10);
                                        }
                                    } 
                                }
                            } else if (beatmaker){
                                ulong timestamp = stopwatch.peek.total!"msecs";
                                bluechannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                                PlayerTwoBlueNotes ~= new BlueNote(mRenderer, mManager.LoadImageResource(blueclosednote), 480, 460, 32, 32);
                                PlayerTwoBlueNotesAlive ~= true;
                            } else {
                                PlayerTwoBlueNotes ~= new BlueNote(mRenderer, mManager.LoadImageResource(blueclosednote), 480, 460, 32, 32);
                                PlayerTwoBlueNotesAlive ~= true;
                            }
                        } else {
                            writeln("In Singleplayer Mode. To Access This Key, Switch to Multiplayer.");
                        }
                        break;
                    case SDLK_PERIOD:
                        if(multiplayer){
                            writeln("Player 2 Pressed comma key: Orange..."); 
                            if(playback){
                                for(size_t i = 0; i < PlayerTwoOrangeNotes.length; ++i){
                                    if (PlayerTwoOrangeNotesAlive[i]){
                                        if(abs(PlayerTwoOrangeNotes[i].getY() - 460) <= 10){
                                            PlayerTwoOrangeNotesAlive[i] = false;
                                            core.atomic.atomicOp!"+="(playeronescore, 10);
                                        }
                                    } 
                                }
                            } else if (beatmaker){
                                ulong timestamp = stopwatch.peek.total!"msecs";
                                orangechannel ~= (timestamp < 7000) ? 0 : stopwatch.peek.total!"msecs" - 7000;
                                PlayerTwoOrangeNotes ~= new OrangeNote(mRenderer, mManager.LoadImageResource(orangeclosednote), 528, 460, 32, 32);
                                PlayerTwoOrangeNotesAlive ~= true;
                            } else {
                                PlayerTwoOrangeNotes ~= new OrangeNote(mRenderer, mManager.LoadImageResource(orangeclosednote), 528, 460, 32, 32);
                                PlayerTwoOrangeNotesAlive ~= true;
                            }
                        } else {
                            writeln("In Singleplayer Mode. To Access This Key, Switch to Multiplayer.");
                        }
                        break;
                    case SDLK_LSHIFT:
                        if(multiplayer){
                            writeln("Player 2 Pressed left shift key: Tilt..."); 
                        } else {
                            writeln("In Singleplayer Mode. To Access This Key, Switch to Multiplayer.");
                        }
                        break;
                    case SDLK_RSHIFT:
                        if (multiplayer){
                            writeln("Player 2 Pressed right shift key: Tilt..."); 
                        } else {
                            writeln("In Singleplayer Mode. To Access This Key, Switch to Multiplayer.");
                        }
                        break;
					default: 
                        if (multiplayer){
						    writeln("Either Player Pressed an unmapped key..."); 
                        } else {
                            writeln("Player 1 Pressed an unmapped key..."); 
                        } 
						break; 
				}
            } 
        }
    }

    void Update(){

        ulong timestamp = stopwatch.peek.total!"msecs";

        if (playback){

            if ((PlayerOneGreenNoteList.length > 0) && (timestamp >= PlayerOneGreenNoteList.back())){
                PlayerOneGreenNotes ~= new GreenNote(mRenderer, mManager.LoadImageResource(greenclosednote), 16, 0, 32, 32);
                PlayerOneGreenNotesAlive ~= true;
                PlayerOneGreenNoteList.length = PlayerOneGreenNoteList.length - 1;
            }

            if ((PlayerOneRedNoteList.length > 0) && (timestamp >= PlayerOneRedNoteList.back())){
                PlayerOneRedNotes ~= new RedNote(mRenderer, mManager.LoadImageResource(redclosednote), 64, 0, 32, 32);
                PlayerOneRedNotesAlive ~= true;
                PlayerOneRedNoteList.length = PlayerOneRedNoteList.length - 1;
            }

            if ((PlayerOneYellowNoteList.length > 0) && (timestamp >= PlayerOneYellowNoteList.back())){
                PlayerOneYellowNotes ~= new YellowNote(mRenderer, mManager.LoadImageResource(yellowclosednote), 112, 0, 32, 32);
                PlayerOneYellowNotesAlive ~= true;
                PlayerOneYellowNoteList.length = PlayerOneYellowNoteList.length - 1;
            }

            if ((PlayerOneBlueNoteList.length > 0) && (timestamp >= PlayerOneBlueNoteList.back())){
                PlayerOneBlueNotes ~= new BlueNote(mRenderer, mManager.LoadImageResource(blueclosednote), 160, 0, 32, 32);
                PlayerOneBlueNotesAlive ~= true;
                PlayerOneBlueNoteList.length = PlayerOneBlueNoteList.length - 1;
            }

            if ((PlayerOneOrangeNoteList.length > 0) && (timestamp >= PlayerOneOrangeNoteList.back())){
                PlayerOneOrangeNotes ~= new OrangeNote(mRenderer, mManager.LoadImageResource(orangeclosednote), 208, 0, 32, 32);
                PlayerOneOrangeNotesAlive ~= true;
                PlayerOneOrangeNoteList.length = PlayerOneOrangeNoteList.length - 1;
            }

            if (multiplayer){
            
                if ((PlayerTwoGreenNoteList.length > 0) && (timestamp >= PlayerTwoGreenNoteList.back())){
                    PlayerTwoGreenNotes ~= new GreenNote(mRenderer, mManager.LoadImageResource(greenclosednote), 336, 0, 32, 32);
                    PlayerTwoGreenNotesAlive ~= true;
                    PlayerTwoGreenNoteList.length = PlayerTwoGreenNoteList.length - 1;
                }

                if ((PlayerTwoRedNoteList.length > 0) && (timestamp >= PlayerTwoRedNoteList.back())){
                    PlayerTwoRedNotes ~= new RedNote(mRenderer, mManager.LoadImageResource(redclosednote), 384, 0, 32, 32);
                    PlayerTwoRedNotesAlive ~= true;
                    PlayerTwoRedNoteList.length = PlayerTwoRedNoteList.length - 1;
                }

                if ((PlayerTwoYellowNoteList.length > 0) && (timestamp >= PlayerTwoYellowNoteList.back())){
                    PlayerTwoYellowNotes ~= new YellowNote(mRenderer, mManager.LoadImageResource(yellowclosednote), 432, 0, 32, 32);
                    PlayerTwoYellowNotesAlive ~= true;
                    PlayerTwoYellowNoteList.length = PlayerTwoYellowNoteList.length - 1;
                }

                if ((PlayerTwoBlueNoteList.length > 0) && (timestamp >= PlayerTwoBlueNoteList.back())){
                    PlayerTwoBlueNotes ~= new BlueNote(mRenderer, mManager.LoadImageResource(blueclosednote), 480, 0, 32, 32);
                    PlayerTwoBlueNotesAlive ~= true;
                    PlayerTwoBlueNoteList.length = PlayerTwoBlueNoteList.length - 1;
                }

                if ((PlayerTwoOrangeNoteList.length > 0) && (timestamp >= PlayerTwoOrangeNoteList.back())){
                    PlayerTwoOrangeNotes ~= new OrangeNote(mRenderer, mManager.LoadImageResource(orangeclosednote), 528, 0, 32, 32);
                    PlayerTwoOrangeNotesAlive ~= true;
                    PlayerTwoOrangeNoteList.length = PlayerTwoOrangeNoteList.length - 1;
                }
            }
        }

        for(size_t i = 0; i < PlayerOneGreenNotes.length; ++i){
            if (PlayerOneGreenNotesAlive[i]){
                if (playback){
                    PlayerOneGreenNotes[i].goDown(1);
                    if (PlayerOneGreenNotes[i].getY() >= 460){
                        PlayerOneGreenNotesAlive[i] = false;
                    }
                } else {
                    PlayerOneGreenNotes[i].goUp(1);
                    if (PlayerOneGreenNotes[i].getY() <= 0){
                        PlayerOneGreenNotesAlive[i] = false;
                    }
                }
            } 
        }

        for(size_t i = 0; i < PlayerOneRedNotes.length; ++i){
            if (PlayerOneRedNotesAlive[i]){
                if (playback){
                    PlayerOneRedNotes[i].goDown(1);
                    if (PlayerOneRedNotes[i].getY() >= 460){
                        PlayerOneRedNotesAlive[i] = false;
                    }
                } else {
                    PlayerOneRedNotes[i].goUp(1);
                    if (PlayerOneRedNotes[i].getY() <= 0){
                        PlayerOneRedNotesAlive[i] = false;
                    }
                }
            } 
        }

        for(size_t i = 0; i < PlayerOneYellowNotes.length; ++i){
            if (PlayerOneYellowNotesAlive[i]){
                if(playback){
                    PlayerOneYellowNotes[i].goDown(1);
                    if (PlayerOneYellowNotes[i].getY() >= 460){
                        PlayerOneYellowNotesAlive[i] = false;
                    }
                } else {
                    PlayerOneYellowNotes[i].goUp(1);
                    if (PlayerOneYellowNotes[i].getY() <= 0){
                        PlayerOneYellowNotesAlive[i] = false;
                    }
                }
            } 
        }

        for(size_t i = 0; i < PlayerOneBlueNotes.length; ++i){
            if (PlayerOneBlueNotesAlive[i]){
                if(playback){
                    PlayerOneBlueNotes[i].goDown(1);
                    if (PlayerOneBlueNotes[i].getY() >= 460){
                        PlayerOneBlueNotesAlive[i] = false;
                    }
                } else {
                    PlayerOneBlueNotes[i].goUp(1);
                    if (PlayerOneBlueNotes[i].getY() <= 0){
                        PlayerOneBlueNotesAlive[i] = false;
                    }
                }
            } 
        }

        for(size_t i = 0; i < PlayerOneOrangeNotes.length; ++i){
            if (PlayerOneOrangeNotesAlive[i]){
                if(playback){
                    PlayerOneOrangeNotes[i].goDown(1);
                    if (PlayerOneOrangeNotes[i].getY() >= 460){
                        PlayerOneOrangeNotesAlive[i] = false;
                    }
                } else {
                    PlayerOneOrangeNotes[i].goUp(1);
                    if (PlayerOneOrangeNotes[i].getY() <= 0){
                        PlayerOneOrangeNotesAlive[i] = false;
                    }
                }
            } 
        }

        if (multiplayer){

            for(size_t i = 0; i < PlayerTwoGreenNotes.length; ++i){
                if (PlayerTwoGreenNotesAlive[i]){
                    if(playback){
                        PlayerTwoGreenNotes[i].goDown(1);
                        if (PlayerTwoGreenNotes[i].getY() >= 460){
                            PlayerTwoGreenNotesAlive[i] = false;
                        }
                    } else {
                        PlayerTwoGreenNotes[i].goUp(1);
                        if (PlayerTwoGreenNotes[i].getY() <= 0){
                            PlayerTwoGreenNotesAlive[i] = false;
                        }
                    }
                } 
            }

            for(size_t i = 0; i < PlayerTwoRedNotes.length; ++i){
                if (PlayerTwoRedNotesAlive[i]){
                    if(playback){
                        PlayerTwoRedNotes[i].goDown(1);
                        if (PlayerTwoRedNotes[i].getY() >= 460){
                            PlayerTwoRedNotesAlive[i] = false;
                        }
                    } else {
                        PlayerTwoRedNotes[i].goUp(1);
                        if (PlayerTwoRedNotes[i].getY() <= 0){
                            PlayerTwoRedNotesAlive[i] = false;
                        }
                    }
                } 
            }

            for(size_t i = 0; i < PlayerTwoYellowNotes.length; ++i){
                if (PlayerTwoYellowNotesAlive[i]){
                    if(playback){
                        PlayerTwoYellowNotes[i].goDown(1);
                        if (PlayerTwoYellowNotes[i].getY() >= 460){
                            PlayerTwoYellowNotesAlive[i] = false;
                        }
                    } else {
                        PlayerTwoYellowNotes[i].goUp(1);
                        if (PlayerTwoYellowNotes[i].getY() <= 0){
                            PlayerTwoYellowNotesAlive[i] = false;
                        }
                    }
                } 
            }

            for(size_t i = 0; i < PlayerTwoBlueNotes.length; ++i){
                if (PlayerTwoBlueNotesAlive[i]){
                    if(playback){
                        PlayerTwoBlueNotes[i].goDown(1);
                        if (PlayerTwoBlueNotes[i].getY() >= 460){
                            PlayerTwoBlueNotesAlive[i] = false;
                        }
                    } else {
                        PlayerTwoBlueNotes[i].goUp(1);
                        if (PlayerTwoBlueNotes[i].getY() <= 0){
                            PlayerTwoBlueNotesAlive[i] = false;
                        }
                    }
                } 
            }

            for(size_t i = 0; i < PlayerTwoOrangeNotes.length; ++i){
                if (PlayerTwoOrangeNotesAlive[i]){
                    if(playback){
                        PlayerTwoOrangeNotes[i].goDown(1);
                        if (PlayerTwoOrangeNotes[i].getY() >= 460){
                            PlayerTwoOrangeNotesAlive[i] = false;
                        }
                    } else {
                        PlayerTwoOrangeNotes[i].goUp(1);
                        if (PlayerTwoOrangeNotes[i].getY() <= 0){
                            PlayerTwoOrangeNotesAlive[i] = false;
                        }
                    }
                } 
            }
        }
    }

    // https://github.com/MikeShah/BuildingGameEngines/blob/559313b1ecca98209ebbd01303f27c31530bf4c3/dlang/04_sdl/sdl3/dub_examples/graphics_examples/10_sdl_water/source/app.d#L46

    void Render(){
        // Set the render draw color 
        SDL_SetRenderDrawColor(mRenderer, 0, 0, 0, SDL_ALPHA_OPAQUE);

        // Clear the renderer each time we render
        SDL_RenderClear(mRenderer);

        if (playback){

            SDL_SetRenderDrawColor(mRenderer, 255, 255, 255, 255);

            SDL_RenderDebugTextFormat(mRenderer, 5.0, 10.0, "Player One: %d", playeronescore);

            if (multiplayer){
                SDL_RenderDebugTextFormat(mRenderer, 500.0, 10.0, "Player Two: %d", playertwoscore);
            }

        }

        // if (multiplayer){
        //     doublestrumbar.Render(mRenderer);
        // } else {
        //     singlestrumbar.Render(mRenderer);
        // }

        for(size_t i = 0; i < PlayerOneGreenNotes.length; ++i){
            if (PlayerOneGreenNotesAlive[i]){
                PlayerOneGreenNotes[i].Render(mRenderer);
            } 
        }

        for(size_t i = 0; i < PlayerOneRedNotes.length; ++i){
            if (PlayerOneRedNotesAlive[i]){
                PlayerOneRedNotes[i].Render(mRenderer);
            } 
        }

        for(size_t i = 0; i < PlayerOneYellowNotes.length; ++i){
            if (PlayerOneYellowNotesAlive[i]){
                PlayerOneYellowNotes[i].Render(mRenderer);
            } 
        }

        for(size_t i = 0; i < PlayerOneBlueNotes.length; ++i){
            if (PlayerOneBlueNotesAlive[i]){
                PlayerOneBlueNotes[i].Render(mRenderer);
            } 
        }

        for(size_t i = 0; i < PlayerOneOrangeNotes.length; ++i){
            if (PlayerOneOrangeNotesAlive[i]){
                PlayerOneOrangeNotes[i].Render(mRenderer);
            } 
        }

        if (multiplayer){

            for(size_t i = 0; i < PlayerTwoGreenNotes.length; ++i){
                if (PlayerTwoGreenNotesAlive[i]){
                    PlayerTwoGreenNotes[i].Render(mRenderer);
                } 
            }

            for(size_t i = 0; i < PlayerTwoRedNotes.length; ++i){
                if (PlayerTwoRedNotesAlive[i]){
                    PlayerTwoRedNotes[i].Render(mRenderer);
                } 
            }

            for(size_t i = 0; i < PlayerTwoYellowNotes.length; ++i){
                if (PlayerTwoYellowNotesAlive[i]){
                    PlayerTwoYellowNotes[i].Render(mRenderer);
                } 
            }

            for(size_t i = 0; i < PlayerTwoBlueNotes.length; ++i){
                if (PlayerTwoBlueNotesAlive[i]){
                    PlayerTwoBlueNotes[i].Render(mRenderer);
                } 
            }

            for(size_t i = 0; i < PlayerTwoOrangeNotes.length; ++i){
                if (PlayerTwoOrangeNotesAlive[i]){
                    PlayerTwoOrangeNotes[i].Render(mRenderer);
                } 
            }
        }

        // Final step is to present what we have copied into
        // video memory
        SDL_RenderPresent(mRenderer);
    }

    // Advance world one frame at a time
    void AdvanceFrame(){
        Input();
        Update();
        Render();
    }

    // https://lazyfoo.net/tutorials/SDL/25_capping_frame_rate/index.php
	// https://github.com/MikeShah/BuildingGameEngines/blob/main/dlang/04_sdl/sdl2/08_sdl_game_loop_framerate/source/gameapplication.d
	// https://lazyfoo.net/tutorials/SDL/24_calculating_frame_rate/24_calculating_frame_rate.zip
    // https://github.com/MikeShah/BuildingGameEngines/blob/559313b1ecca98209ebbd01303f27c31530bf4c3/dlang/04_sdl/sdl3/sdl_manual_binding/d_sdl_binding_example/sdl_dlang.d#L38

    /// Run our main game loop
    void RunLoop(){

		// Code from https://github.com/MikeShah/BuildingGameEngines/blob/main/dlang/04_sdl/sdl2/08_sdl_game_loop_framerate/source/gameapplication.d
		// and https://lazyfoo.net/tutorials/SDL/24_calculating_frame_rate/24_calculating_frame_rate.zip

        ulong previous = SDL_GetTicks();
		ulong accumulatedTime = 0;
		ulong framesCompleted = 0;

        // Main application loop
        while(mGameIsRunning){
            ulong current = SDL_GetTicks();	
            if ((!looping) && (current >= songstart + songlength + 1000)){
                break;
            }
			ulong elapsed = SDL_GetTicks() - previous; 
            AdvanceFrame();	
            previous = current;		
			accumulatedTime += elapsed;
			if(accumulatedTime > 1000){
				string framerate = "The Framerate is " ~ to!string(framesCompleted) ~ " FPS";	
				SDL_SetWindowTitle(mWindow,framerate.toStringz);
				accumulatedTime = 0;
				framesCompleted = 0;
			}

			framesCompleted++; 
 
			// Code from https://lazyfoo.net/tutorials/SDL/25_capping_frame_rate/index.php

			int frameTicks = to!int(SDL_GetTicks() - previous);
			if(frameTicks < SCREEN_TICK_PER_FRAME){
				SDL_Delay(SCREEN_TICK_PER_FRAME - frameTicks);
			}
        }

        stopwatch.stop();
        stopwatch.reset();

        if (beatmaker){
            writetodisk();
        } else {
            if (multiplayer){
                if(playback){
                    if (playeronescore == playertwoscore){
                        writeln("Player One Score: " ~ to!string(playeronescore) ~ ".");
                        writeln("Player Two Score: " ~ to!string(playertwoscore) ~ ".");
                        writeln("Player One and Player Two Tied!");
                    } else if (playeronescore > playertwoscore){
                        writeln("Player One Score: " ~ to!string(playeronescore) ~ ".");
                        writeln("Player Two Score: " ~ to!string(playertwoscore) ~ ".");
                        writeln("Player One Wins!");
                    } else if (playertwoscore > playeronescore){
                        writeln("Player One Score: " ~ to!string(playeronescore) ~ ".");
                        writeln("Player Two Score: " ~ to!string(playertwoscore) ~ ".");
                        writeln("Player Two Wins!");
                    }
                }
            } else {
                writeln("Player One Score: " ~ to!string(playeronescore) ~ ".");
                writeln("You Rock!");
            }
        }
        bool playback = false;
        bool beatmaker = false;
        bool freeplay = false;
        bool looping = false;
        bool singleplayer = false;
        bool multiplayer = false;
        ulong playeronescore = 0;
        ulong playertwoscore = 0;
        ulong setlistIndex = 0;
        PlayerOneGreenNotes.length = 0;
        PlayerTwoGreenNotes.length = 0;
        PlayerOneRedNotes.length = 0;
        PlayerTwoRedNotes.length = 0;
        PlayerOneYellowNotes.length = 0;
        PlayerTwoYellowNotes.length = 0;
        PlayerOneBlueNotes.length = 0;
        PlayerTwoBlueNotes.length = 0;
        PlayerOneOrangeNotes.length = 0;
        PlayerTwoOrangeNotes.length = 0;
        PlayerOneGreenNotesAlive.length = 0;
        PlayerOneRedNotesAlive.length = 0;
        PlayerOneYellowNotesAlive.length = 0;
        PlayerOneBlueNotesAlive.length = 0;
        PlayerOneOrangeNotesAlive.length = 0;
        PlayerTwoGreenNotesAlive.length = 0;
        PlayerTwoRedNotesAlive.length = 0;
        PlayerTwoYellowNotesAlive.length = 0;
        PlayerTwoBlueNotesAlive.length = 0;
        PlayerTwoOrangeNotesAlive.length = 0;
        PlayerOneGreenNoteList.length = 0;
        PlayerOneRedNoteList.length = 0;
        PlayerOneYellowNoteList.length = 0;
        PlayerOneBlueNoteList.length = 0;
        PlayerOneOrangeNoteList.length = 0;
        PlayerTwoGreenNoteList.length = 0;
        PlayerTwoRedNoteList.length = 0;
        PlayerTwoYellowNoteList.length = 0;
        PlayerTwoBlueNoteList.length = 0;
        PlayerTwoOrangeNoteList.length = 0;
        songname = "";
        filepath = "";
        jsonfilepath = "";
        wavfilepath = "";
        wavsongname = "";
        if (!(looping) && mGameIsRunning){
            LoadGame(mArgs[1]);
        }
    }
}