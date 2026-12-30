--!strict
-- HeelKawn Simulation Ledger
-- Canon: Pressure -> Decision -> PhysicalAction -> FactualEvent -> Memory -> Consequence

export type FactualEvent = {
Id: number,
Timestamp: number,
Actor: string,
Pressure: string,
Decision: string,
PhysicalAction: string,
Consequence: string,
MemoryTag: string,
}

local SimulationLedger = {}
SimulationLedger.__index = SimulationLedger

function SimulationLedger.new()
return setmetatable({ nextId = 1, events = {}, memory = {} }, SimulationLedger)
end

function SimulationLedger.Record(
self,
actor: string,
pressure: string,
decision: string,
physicalAction: string,
consequence: string,
memoryTag: string
): FactualEvent
local event: FactualEvent = {
Id = self.nextId,
Timestamp = os.clock(),
Actor = actor,
Pressure = pressure,
Decision = decision,
PhysicalAction = physicalAction,
Consequence = consequence,
MemoryTag = memoryTag,
}
self.nextId += 1
table.insert(self.events, event)

local mem = self.memory[actor]
if not mem then
mem = {}
self.memory[actor] = mem
end
table.insert(mem, memoryTag)
return event
end

function SimulationLedger.GetMemory(self, actor: string): { string }
return self.memory[actor] or {}
end

function SimulationLedger.GetEvents(self): { FactualEvent }
return self.events
end

return SimulationLedger
