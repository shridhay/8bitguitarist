module resourcemanager;

import std.stdio, std.math, std.conv, std.string, std.typecons;
import bindbc.sdl;

struct ResourceManager {

    /**
    * This function saves an image (sprite) resource to the resource manager.
    */

    bool SaveImageResource(string filename){
        if (filename in mImageResourceMap){
            return false;
        } else {
            mImageResourceMap[filename] = SDL_LoadBMP(filename.toStringz);
            return true;
        }
    }

    /**
    * This function loads an image (sprite) resource from the resource manager.
    */

    SDL_Surface* LoadImageResource(string filename){
        if (filename in mImageResourceMap){
            return mImageResourceMap[filename];
        } else {
            return null;
        }
    }

    /**
    * This function saves an audio (wavfile) resource to the resource manager.
    */

    bool SaveAudioResource(string filename, SDL_AudioSpec audioSpec, ubyte* waveData, uint waveDataLength){
        if (filename in mAudioResourceMap){
            return false;
        } else {
            writeln("Sound file loaded: ", filename);
            // Convert .wav to whatever hardware wants
            mAudioResourceMap[filename] = tuple(SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, &audioSpec, null, null), waveData, waveDataLength);
            return true;
        }
    }

    /**
    * This function loads an audio (wavfile) resource from the resource manager.
    */

    Tuple!(SDL_AudioStream*, ubyte*, uint) LoadAudioResource(string filename){
        if (filename in mAudioResourceMap){
            return mAudioResourceMap[filename];
        } else {
            writeln("filename not found in map!");
            return tuple(cast(SDL_AudioStream*)null, cast(ubyte*)null, cast(uint)null);
        }
    }

    private:
    
    /**
    * The two private member variables are the image associative array and the audio associative array, respectively.
    */
        SDL_Surface*[string] mImageResourceMap;
        Tuple!(SDL_AudioStream*, ubyte*, uint)[string] mAudioResourceMap;
}