# NAME

What it adds to a game made with [bloodbit](https://github.com/anything-that-has-blood/bloodbit).

    tools/bit package add ADDRESS REVISION

Then name it in `package.blood` of the game (`Dep { name: "NAME", allow_ffi: true }`), give the game a field `piece: NAME.Piece`, and call it in `fn parts`:
`call.part(mut me.piece, mut app)`.

Put a file `LICENSE` beside this one: without it `tools/bit package add` does not take the package.
