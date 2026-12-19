module sound;

import std.stdio, std.string, std.math;
import sdl_abstraction;
import bindbc.sdl;

/// Note: In your resource manager you may consider
///       storing a 'id' or otherwise using the 'filepath'
///       as the key

struct Sound {

  string  mFilepath;

  /// Properties of the Wave File that is loaded.
  SDL_AudioStream* mStream;
  SDL_AudioSpec mAudioSpec;
  ubyte*        mWaveData;
  uint          mWaveDataLength;

  /// Constructor
  this(string filepath){
    mFilepath = filepath;   
    if(!SDL_LoadWAV(filepath.toStringz, &mAudioSpec, &mWaveData, &mWaveDataLength)){
      // writeln("sound loading error: ", SDL_GetError());
    } else {
      // writeln("Sound file loaded: ", filepath);
      // Convert .wav to whatever hardware wants
      mStream = SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, &mAudioSpec, null, null);
    }
  }

  void ResumeSound(){
    // Sound needs to be 'resumed'. By default, sounds are
    // otherwise not 'playing'
    SDL_ResumeAudioStreamDevice(mStream);
  }

  /// PlaySound
  void PlaySound(bool loop){
    // Queue the audio (so we play when available,
    //                  as oppososed to a callback function)

    if(!loop){
      if(SDL_GetAudioStreamQueued(mStream) < cast(int)mWaveDataLength){
        SDL_PutAudioStreamData(mStream, mWaveData, mWaveDataLength);	
        writeln(SDL_GetAudioStreamQueued(mStream));
      }
    }
    if(loop){
      // Requeue the sound so that it 'loops'
      if(SDL_GetAudioStreamQueued(mStream) < cast(int)(mWaveDataLength/2)){
        SDL_PutAudioStreamData(mStream, mWaveData, mWaveDataLength);	
        // writeln("currently queued:", SDL_GetAudioStreamQueued(mStream), " < ", cast(int)mWaveDataLength);
      }
    }
  }

  /**
  * This function returns the string filepath of the Sound struct.
  */

  string getFilepath(){
    return mFilepath;
  }

  /**
  * This function returns the Audiospec in SDL_AudioSpec of the Sound struct.
  */

  SDL_AudioSpec getAudioSpec(){
    return mAudioSpec;
  } 

  /**
  * This function returns the wavedata in ubyte* of the Sound struct.
  */

  ubyte* getWaveData(){
    return mWaveData;
  }

  /**
  * This function returns the wave data length in uint of the Sound struct.
  */

  uint getWaveDataLength(){
    return mWaveDataLength;
  }
}