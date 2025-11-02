package main

import "core:math/rand"
import "core:math/linalg"
import "core:math"
import "core:c"

import rl "vendor:raylib"

SCREEN_WIDTH :: 900
SCREEN_HEIGHT :: 650
GAME_FPS :: 30

PADDLE_WIDTH :: 100
PADDLE_HEIGHT :: 20
PADDLE_SPEED :: 800
BALL_RADIUS :: 12
BALL_SPEED :: 400
MAX_ANGLE :: 60

PADDLE_POS_Y :: SCREEN_HEIGHT * 0.86

MAX_BRICKS_X :: 14
MAX_BRICKS_Y :: 8
BRICK_PADDING_X :: 10
BRICK_PADDING_Y :: 20
BRICK_SIZE_Y :: 30
BRICK_SIZE_X :: (SCREEN_WIDTH - (2*BRICK_PADDING_X))/MAX_BRICKS_X

Brick :: struct {
    active: bool,
    color: rl.Color
}

colors : [4]rl.Color = {
    { 255,  25,  25, 255 }, // RED
    {  25, 255,  25, 255 }, // GREEN
    { 125,  25, 255, 255 }, // PURPLE
    // {  25, 255, 255, 255 }, // CYAN
    { 255, 212,  25, 255 }, // ORANGE
}

run: bool

started: bool
paddle_pos_x : f32
ball_pos: rl.Vector2
ball_dir: rl.Vector2

bricks: [MAX_BRICKS_Y][MAX_BRICKS_X]Brick

init :: proc () {
    run = true

    rl.SetConfigFlags({.WINDOW_RESIZABLE})
    rl.InitWindow(SCREEN_WIDTH, SCREEN_HEIGHT, "Breakout")

    rl.SetTargetFPS(GAME_FPS)

    restart()
}

restart :: proc () {
    started = false
    paddle_pos_x = (SCREEN_WIDTH - PADDLE_WIDTH)/2
    ball_pos = rl.Vector2{
        (SCREEN_WIDTH - BALL_RADIUS)/2,
        (SCREEN_HEIGHT - BALL_RADIUS)/2,
    }
    
    for y := 0; y < MAX_BRICKS_Y; y += 1 {
        for x := 0; x < MAX_BRICKS_X; x += 1 {
            color := rand.choice(colors[:])
            bricks[y][x] = { true, color }
        }
    }
}

nreflect :: proc (dir, normal: rl.Vector2) -> rl.Vector2 {
    new_dir := linalg.reflect(dir, linalg.normalize(normal))
    return linalg.normalize(new_dir)
}

brick_rect :: proc (x, y: int) -> rl.Rectangle {
    return rl.Rectangle {
        BRICK_PADDING_X + f32(x) * BRICK_SIZE_X, 
        BRICK_PADDING_Y + f32(y) * BRICK_SIZE_Y,
        BRICK_SIZE_X, BRICK_SIZE_Y
    }
}


update :: proc () {
    dt: f32 = 0

    // Start to play
    if !started {
        ball_pos = {
            SCREEN_WIDTH/2 + f32(math.cos(rl.GetTime())) * SCREEN_WIDTH * 0.3,
            SCREEN_HEIGHT * 0.6
        }
        if rl.IsKeyPressed(.SPACE) {
            started = true
            paddle_middle := rl.Vector2{paddle_pos_x + PADDLE_WIDTH/2, PADDLE_POS_Y}
            ball_dir = linalg.normalize0(paddle_middle - ball_pos)
        }
    } else {
        dt = rl.GetFrameTime()
    }

    // Paddle Movement
    paddle_vel: f32

    if rl.IsKeyDown(.RIGHT) {
        paddle_vel += PADDLE_SPEED
    } else if rl.IsKeyDown(.LEFT) {
        paddle_vel -= PADDLE_SPEED
    }
    paddle_pos_x += paddle_vel * dt
    paddle_pos_x = clamp(paddle_pos_x, 0, SCREEN_WIDTH - PADDLE_WIDTH)

    // Ball Movement
    previous_ball_pos := ball_pos
    ball_pos += ball_dir * BALL_SPEED * dt

    if ball_pos.x + BALL_RADIUS > SCREEN_WIDTH {
        ball_pos.x = SCREEN_WIDTH - BALL_RADIUS
        ball_dir = nreflect(ball_dir, {-1, 0})
    } else if ball_pos.x < BALL_RADIUS {
        ball_pos.x = BALL_RADIUS
        ball_dir = nreflect(ball_dir, {1, 0})
    } else if ball_pos.y < BALL_RADIUS {
        ball_pos.y = BALL_RADIUS
        ball_dir = nreflect(ball_dir, {0, -1})
    }


    paddle_rect := rl.Rectangle{
        paddle_pos_x, PADDLE_POS_Y,
        PADDLE_WIDTH, PADDLE_HEIGHT
    }
    
    // Collision Ball - Paddle
    if rl.CheckCollisionCircleRec(ball_pos, BALL_RADIUS, paddle_rect) {
        col_normal : rl.Vector2

        if previous_ball_pos.y < paddle_rect.y + paddle_rect.y {
            col_normal += {0, -1}
            ball_pos.y = paddle_rect.y - BALL_RADIUS
        }

        // In case the ball hits the paddle from the bottom.
        if previous_ball_pos.y > paddle_rect.y + paddle_rect.height {
            col_normal += {0, 1}
            ball_pos.y = paddle_rect.y + paddle_rect.height + BALL_RADIUS
        }

        if previous_ball_pos.x < paddle_rect.x {
            col_normal += {-1, 0}
        }
        
        if previous_ball_pos.x > paddle_rect.x + paddle_rect.width {
            col_normal += {1,0}
        }

        if col_normal != 0 {
            ball_dir = nreflect(ball_dir, col_normal)
        }
    }

    // Collision Ball - Brick
    cleared_bricks := true
    brick_loop: for y := 0; y < MAX_BRICKS_Y; y += 1 {
        for x := 0; x < MAX_BRICKS_X; x += 1 {
            if !bricks[y][x].active {
                continue
            }
            cleared_bricks = false

            rect := brick_rect(x, y)

            if rl.CheckCollisionCircleRec(ball_pos, BALL_RADIUS, rect) {
                col_normal: rl.Vector2

                if previous_ball_pos.y < rect.y {
                    col_normal += {0, -1}
                }
                
                if previous_ball_pos.y > rect.y + rect.height {
                    col_normal += {0, 1}
                }

                if previous_ball_pos.x < rect.x {
                    col_normal += {-1, 0}
                }
                
                if previous_ball_pos.x > rect.x + rect.width {
                    col_normal += {1, 0}
                }

                if col_normal != 0 {
                    ball_dir = nreflect(ball_dir, col_normal)
                }
                bricks[y][x].active = false
                break brick_loop
            }
        }
    }

    if cleared_bricks {
        restart()
    }

    // Game Over
    if ball_pos.y > SCREEN_HEIGHT + 3*BALL_RADIUS {
        restart()
    }

    rl.BeginDrawing()

    rl.ClearBackground(rl.DARKGRAY)

    // Draw ball
    rl.DrawCircleV(ball_pos, BALL_RADIUS, rl.WHITE)

    // Draw Paddle
    rl.DrawRectangleRec(paddle_rect, rl.BLUE)

    // Draw bricks
    for y := 0; y < MAX_BRICKS_Y; y += 1 {
        for x := 0; x < MAX_BRICKS_X; x += 1 {
            b := bricks[y][x]

            if b.active {
                rect := brick_rect(x, y)

                top_left := rl.Vector2{ rect.x, rect.y }
                top_right := rl.Vector2{ rect.x + rect.width, rect.y }
                bot_left := rl.Vector2{ rect.x, rect.y + rect.height }
                bot_right := rl.Vector2{ rect.x + rect.width, rect.y + rect.height }

                rl.DrawRectangleRec(rect, b.color)
                rl.DrawLineEx(top_left, top_right, 1, {255, 255, 150, 100})
                rl.DrawLineEx(top_left, bot_left, 1, {255, 255, 150, 100})
                rl.DrawLineEx(top_right, bot_right, 1, {0, 0, 50, 100})
                rl.DrawLineEx(bot_left, bot_right, 1, {0, 0, 50, 100})
            }
        }
    }

    rl.EndDrawing()

    free_all(context.temp_allocator)
}

resize :: proc(w, h: int) {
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
