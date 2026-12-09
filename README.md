# luau-state-machine

NPC AI와 게임 흐름에 쓰는 **유한 상태 머신**입니다. 순수 Luau, 의존성 없음.
Small finite state machine for Roblox. Pure Luau.

```lua
local StateMachine = require(ReplicatedStorage.StateMachine)

local sm = StateMachine.new({
	initial = "idle",
	states = {
		idle = {
			onEnter = function(from) print("idle 시작, 이전:", from) end,
			onUpdate = function(dt) end,
		},
		walk = {
			onEnter = function(from, speed) print("걷기", speed) end,
			onExit = function(to) end,
		},
	},
	-- 생략하면 모든 전환 허용
	transitions = { idle = { "walk" }, walk = { "idle" } },
})

sm:start()
sm:transition("walk", 16)

RunService.Heartbeat:Connect(function(dt)
	sm:update(dt)
end)
```

| 메서드 | 설명 |
|---|---|
| `start()` | 초기 상태의 `onEnter(nil)` 호출. 한 번만 동작 |
| `transition(to, ...)` | 전환. `(성공 여부, 사유?)` 반환. 사유: `not_started`, `unknown_state`, `same_state`, `invalid_transition` |
| `canTransition(to)` | 전환 가능 여부 |
| `update(dt)` | 현재 상태의 `onUpdate` 호출 |
| `getState()` / `is(name)` | 현재 상태 조회 |

전환 순서는 이전 상태 `onExit` → 상태 변경 → 새 상태 `onEnter`입니다. `onEnter` 안에서 다시 `transition`을 호출해도 안전합니다.

## 테스트
`lune run tests/run`

## 라이선스
MIT
