module gameobject;

// Third-party libraries
import bindbc.sdl;

/// Data structure representing a sprite.
/// You can decide yourself on the semantics on if you want
/// this to be a class or struct.

import std.algorithm, std.math, std.conv, std.random, std.stdio, std.string;
import core.atomic;

// https://github.com/MikeShah/BuildingGameEngines/blob/main/dlang/06_gameobject/gameobject.d
// https://github.com/MikeShah/BuildingGameEngines/blob/main/dlang/06_gameobject/components01/main.d

enum COMPONENTS {TRANSFORM, TEXTURE, TEXTURE_ANIMATED}; 

mixin template ComponentSystem(T){
	T data;
    SDL_Texture*  mTexture;
    SDL_FRect     mRectangle;

    /// Constructor for a sprite with an image filepath
    this(SDL_Renderer* renderer, SDL_Surface* surface, double x = 50, double y = 50, double w = 40, double h = 40){
        import std.string; /// for toZString
                           /// Create a texture
        // SDL_Surface* mSurface = SDL_LoadBMP(bitmapFilePath.toStringz);
        mTexture = SDL_CreateTextureFromSurface(renderer, surface);

        /// SDL Surface is no longer needed once we have created the GPU texture
        /// SDL_DestroySurface(mSurface);

        /// Position the rectangle 
        mRectangle = SDL_FRect(x, y, w, h);
    }

    // Destroy anything 'heap' allocated.
    // Remember, SDL is a C library, thus håeap allocated resources need
    // to be destroyed

    ~this(){
        SDL_DestroyTexture(mTexture);
    }

    /// Function to render a sprite object.

    void Render(SDL_Renderer* renderer, double x = 0, double y = 0, double w = 32, double h = 32){

        // Copy a texture (or portion of a texture) to another
        // portion of video memory (i.e. a 2D grid of texels 
        // which span the width and height of the window)

        SDL_FRect selection = SDL_FRect(x, y, w, h);
        SDL_RenderTexture(renderer, mTexture, &selection, &mRectangle);
    }

    /// Function to set the position of a sprite object.

    void SetPosition(int x, int y){
        mRectangle.x = x;
        mRectangle.y = y;
    }

    /// Function to set the height and width of a sprite object.

    void SetSpriteDimensions(float w, float h){
        mRectangle.w = w;
        mRectangle.h = h;
    }

    /// Function to set the x-coordinate of a sprite object.

    void setX(int x){mRectangle.x = x;}

    /// Function to set the y-coordinate of a sprite object.

    void setY(int y){mRectangle.y = y;}

    /// Function to return the x-coordinate of a sprite object.

    float getX(){return mRectangle.x;}

    /// Function to return the y-coordinate of a sprite object.

    float getY(){return mRectangle.y;}

    /// Function to move a sprite object up in the video game.

    void goUp(double delta){mRectangle.y = max(mRectangle.y - delta, 0);}

    /// Function to move a sprite object down in the video game.

    void goDown(double delta){mRectangle.y = min(mRectangle.y + delta, 480);}

}

struct GreenNote {
	/// Reimplement component system here...
	mixin ComponentSystem!(int);
}

struct RedNote {
	/// Reimplement component system here...
	mixin ComponentSystem!(int);
}

struct YellowNote {
	/// Reimplement component system here...
	mixin ComponentSystem!(int);
}

struct BlueNote {
	/// Reimplement component system here...
	mixin ComponentSystem!(int);
}

struct OrangeNote {
	/// Reimplement component system here...
	mixin ComponentSystem!(int);
}

struct SingleStrumbar {
	/// Reimplement component system here...
	mixin ComponentSystem!(int);
}

struct DoubleStrumbar {
	/// Reimplement component system here...
	mixin ComponentSystem!(int);
}