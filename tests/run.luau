--!strict
-- 실행: lune run tests/run
local passed, failed = 0, 0
local function test(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL: " .. name .. " -> " .. tostring(err))
	end
end
local function eq(a: any, b: any)
	if a ~= b then
		error(("expected %s, got %s"):format(tostring(b), tostring(a)), 2)
	end
end

local StateMachine = require("../src/StateMachine")

test("lifecycle order", function()
	local log: { string } = {}
	local sm = StateMachine.new({
		initial = "idle",
		states = {
			idle = {
				onEnter = function(from)
					table.insert(log, "enter idle " .. tostring(from))
				end,
				onExit = function(to)
					table.insert(log, "exit idle -> " .. to)
				end,
			},
			walk = {
				onEnter = function(from, speed)
					table.insert(log, ("enter walk %s %s"):format(tostring(from), tostring(speed)))
				end,
				onUpdate = function(dt)
					table.insert(log, "update walk " .. dt)
				end,
			},
		},
	})
	sm:update(1) -- start 전에는 무시
	eq(#log, 0)
	sm:start()
	sm:start() -- 중복 호출 무시
	eq((sm:transition("walk", 16)), true)
	sm:update(0.5)
	eq(table.concat(log, "|"), "enter idle nil|exit idle -> walk|enter walk idle 16|update walk 0.5")
	eq(sm:getState(), "walk")
	eq(sm:is("walk"), true)
end)

test("failure reasons", function()
	local sm = StateMachine.new({ initial = "a", states = { a = {}, b = {}, c = {} }, transitions = { a = { "b" }, b = { "a" } } })
	local ok, why = sm:transition("b")
	eq(ok, false)
	eq(why, "not_started")
	sm:start()
	local _, w2 = sm:transition("zzz")
	eq(w2, "unknown_state")
	local _, w3 = sm:transition("a")
	eq(w3, "same_state")
	local _, w4 = sm:transition("c")
	eq(w4, "invalid_transition")
	eq(sm:canTransition("c"), false)
	eq(sm:canTransition("b"), true)
	eq(sm:getState(), "a")
end)

test("transition inside onEnter is safe", function()
	local sm
	sm = StateMachine.new({
		initial = "a",
		states = {
			a = {},
			b = {
				onEnter = function()
					sm:transition("c")
				end,
			},
			c = {},
		},
	})
	sm:start()
	sm:transition("b")
	eq(sm:getState(), "c")
end)

test("config validation", function()
	eq(pcall(StateMachine.new, { initial = "x", states = { a = {} } }), false)
	eq(pcall(StateMachine.new, { initial = "a", states = { a = {} }, transitions = { a = { "nope" } } }), false)
end)

print(("%d passed, %d failed"):format(passed, failed))
if failed > 0 then
	error("tests failed")
end
