--!strict
-- Leases exist only in this server; plot IDs never enter saved player data.
local PlotAllocator = {}
PlotAllocator.__index = PlotAllocator

function PlotAllocator.new(plotIds: { string })
	assert(#plotIds > 0, "at least one plot is required")
	local ids, seen = {}, {}
	for _, id in plotIds do
		assert(type(id) == "string" and id ~= "" and not seen[id], "plot IDs must be unique strings")
		seen[id] = true
		table.insert(ids, id)
	end
	return setmetatable({ ids = ids, owners = {}, assignments = {} }, PlotAllocator)
end

function PlotAllocator:claim(ownerUserId: number): string?
	assert(type(ownerUserId) == "number" and ownerUserId ~= 0 and ownerUserId % 1 == 0
		and math.abs(ownerUserId) <= 9007199254740991, "invalid owner user ID")
	if self.assignments[ownerUserId] then
		return self.assignments[ownerUserId]
	end
	for _, id in self.ids do
		if not self.owners[id] then
			self.owners[id] = ownerUserId
			self.assignments[ownerUserId] = id
			return id
		end
	end
	return nil
end

function PlotAllocator:release(ownerUserId: number): string?
	local id = self.assignments[ownerUserId]
	if id then
		self.assignments[ownerUserId] = nil
		self.owners[id] = nil
	end
	return id
end

return PlotAllocator
