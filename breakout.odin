package main

import "core:c"
import rl "vendor:raylib"

SCREEN_WIDTH :: 800
SCREEN_HEIGHT :: 450
GAME_FPS :: 24

run: bool

init :: proc () {
    run = true

    rl.SetConfigFlags({.WINDOW_RESIZABLE})
    rl.InitWindow(SCREEN_WIDTH, SCREEN_HEIGHT, "Breakout")

    rl.SetTargetFPS(GAME_FPS)
}

// In a web build, this is called when browser changes size. Remove the
// `rl.SetWindowSize` call if you don't want a resizable game.
parent_window_size_changed :: proc(w, h: int) {
	rl.SetWindowSize(c.int(w), c.int(h))
}

shutdown :: proc() {
	rl.CloseWindow()
}

should_run :: proc() -> bool {
	when ODIN_OS != .JS {
		// Never run this proc in browser. It contains a 16 ms sleep on web!
		if rl.WindowShouldClose() {
			run = false
		}
	}

	return run
}

update :: proc () {

    rl.BeginDrawing()

    rl.ClearBackground(rl.RAYWHITE)

    text : cstring = "Breakout !"
    twidth := rl.MeasureText(text, 30)
    rl.DrawText(text, (SCREEN_WIDTH-twidth)/2, (SCREEN_HEIGHT-20)/2, 30, rl.GRAY)

    rl.EndDrawing()

    free_all(context.temp_allocator)
}
