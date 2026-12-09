--!strict
--[[
	StateMachine — NPC AI, 게임 흐름 등에 쓰는 유한 상태 머신.

	local sm = StateMachine.new({
		initial = "idle",
		states = {
			idle = { onEnter = function(from) end, onUpdate = function(dt) end },
			walk = { onExit = function(to) end },
		},
		transitions = { idle = { "walk" }, walk = { "idle" } }, -- 생략하면 모든 전환 허용
	})
	sm:start()
	sm:transition("walk")
]]

export type State = {
	onEnter: ((from: string?, ...any) -> ())?,
	onExit: ((to: string) -> ())?,
	onUpdate: ((dt: number) -> ())?,
}

export type Config = {
	initial: string,
	states: { [string]: State },
	transitions: { [string]: { string } }?,
}

local StateMachine = {}
StateMachine.__index = StateMachine

export type StateMachine = typeof(setmetatable(
	{} :: {
		_states: { [string]: State },
		_allowed: { [string]: { [string]: boolean } }?,
		_current: string,
		_started: boolean,
	},
	StateMachine
))

function StateMachine.new(config: Config): StateMachine
	assert(config.states[config.initial] ~= nil, "initial state must exist in states")
	local allowed: { [string]: { [string]: boolean } }? = nil
	if config.transitions then
		local built = {}
		for from, targets in config.transitions do
			assert(config.states[from] ~= nil, "unknown state in transitions: " .. from)
			built[from] = {}
			for _, to in targets do
				assert(config.states[to] ~= nil, "unknown state in transitions: " .. to)
				built[from][to] = true
			end
		end
		allowed = built
	end
	return setmetatable({
		_states = config.states,
		_allowed = allowed,
		_current = config.initial,
		_started = false,
	}, StateMachine)
end

--- 초기 상태의 onEnter(nil)를 호출. 한 번만 동작
function StateMachine.start(self: StateMachine)
	if self._started then
		return
	end
	self._started = true
	local onEnter = self._states[self._current].onEnter
	if onEnter then
		onEnter(nil)
	end
end

function StateMachine.getState(self: StateMachine): string
	return self._current
end

function StateMachine.is(self: StateMachine, name: string): boolean
	return self._current == name
end

function StateMachine.canTransition(self: StateMachine, to: string): boolean
	if self._states[to] == nil or to == self._current then
		return false
	end
	if self._allowed then
		local row = self._allowed[self._current]
		return row ~= nil and row[to] == true
	end
	return true
end

--- 상태 전환. 성공 시 true, 실패 시 false와 사유
--- (not_started / unknown_state / same_state / invalid_transition)
function StateMachine.transition(self: StateMachine, to: string, ...: any): (boolean, string?)
	if not self._started then
		return false, "not_started"
	end
	if self._states[to] == nil then
		return false, "unknown_state"
	end
	if to == self._current then
		return false, "same_state"
	end
	if not self:canTransition(to) then
		return false, "invalid_transition"
	end
	local from = self._current
	local onExit = self._states[from].onExit
	if onExit then
		onExit(to)
	end
	self._current = to -- onEnter 안에서 다시 전환해도 안전하도록 먼저 갱신
	local onEnter = self._states[to].onEnter
	if onEnter then
		onEnter(from, ...)
	end
	return true, nil
end

function StateMachine.update(self: StateMachine, dt: number)
	if not self._started then
		return
	end
	local onUpdate = self._states[self._current].onUpdate
	if onUpdate then
		onUpdate(dt)
	end
end

return StateMachine
